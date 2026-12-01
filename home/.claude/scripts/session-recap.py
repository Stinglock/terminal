#!/usr/bin/env python3
"""Print a recap of a finished Claude Code session from its transcript, plus an optional haiku summary."""
import json, os, re, shlex, subprocess, sys
from datetime import datetime

TEAL, RED, DIM, RESET = "\033[48;2;4;131;140m\033[38;2;255;255;255m", "\033[38;2;237;83;22m", "\033[38;2;102;153;158m", "\033[0m"
HOME = os.path.expanduser("~")
SUMMARY_DIR = os.path.join(HOME, ".cache", "claude-summary")


def short(p):
    return p.replace(HOME, "~", 1) if p.startswith(HOME) else p


def texts(content):
    if isinstance(content, str):
        return [content]
    return [c.get("text", "") for c in content or [] if isinstance(c, dict) and c.get("type") == "text"]


def main(transcript, session_id, want_ai):
    if not os.path.isfile(transcript):  # the session ended before its first message: nothing to recap
        return
    rows = []
    with open(transcript) as fh:
        for line in fh:
            try:
                rows.append(json.loads(line))
            except ValueError:
                pass

    stamps, edited, commits, prs, jiras, prompts, replies = [], [], [], set(), set(), [], []
    pushes = 0
    name = ""  # last /rename (or --name) of the session
    for r in rows:
        if r.get("type") == "custom-title" and r.get("customTitle"):
            name = r["customTitle"]
        if r.get("timestamp"):
            stamps.append(r["timestamp"])
        msg = r.get("message") or {}
        if r.get("type") == "user" and not r.get("isMeta"):
            for t in texts(msg.get("content")):
                t = t.strip()
                if t and not t.startswith("<"):
                    prompts.append(t)
        if r.get("type") != "assistant":
            continue
        for c in msg.get("content") or []:
            if not isinstance(c, dict):
                continue
            blob = json.dumps(c)
            prs.update(f"#{n}" for _, n in re.findall(r"github\.com/[\w.-]+/([\w.-]+)/pull/(\d+)", blob))
            jiras.update(re.findall(r"[a-z0-9-]+\.atlassian\.net/browse/([A-Z]+-\d+)", blob))
            if c.get("type") == "text" and c.get("text", "").strip():
                replies.append(c["text"].strip())
            if c.get("type") != "tool_use":
                continue
            inp = c.get("input") or {}
            if c.get("name") in ("Edit", "Write", "NotebookEdit") and inp.get("file_path"):
                p = os.path.basename(inp["file_path"])
                if p not in edited and "/scratchpad/" not in inp["file_path"]:
                    edited.append(p)
            cmd = inp.get("command", "") if c.get("name") == "Bash" else ""
            if "git commit" in cmd:
                m = re.search(r"-\w*m\s+[\"']([^\"']+)", cmd)
                commits.append(m.group(1) if m else "(commit)")
            if re.search(r"\bgit push\b", cmd):
                pushes += 1

    def line(label, value):
        print(f"  {DIM}{label:<8}{RESET} {value}")

    dur = ""
    if len(stamps) > 1:
        try:
            a, b = (datetime.fromisoformat(s.replace("Z", "+00:00")) for s in (stamps[0], stamps[-1]))
            mins = int((b - a).total_seconds() // 60)
            dur = f" · {mins // 60}h {mins % 60}m" if mins >= 60 else f" · {mins}m"
        except ValueError:
            pass
    print(f"{TEAL} ✻ {name or 'session ' + session_id[:8]}{dur} {RESET}")
    if edited:
        more = f" +{len(edited) - 6}" if len(edited) > 6 else ""
        line("edited", ", ".join(edited[:6]) + more)
    if commits:
        line("commits", "; ".join(commits[-5:]) + (f" +{len(commits) - 5}" if len(commits) > 5 else ""))
    if pushes:
        line("pushes", str(pushes))
    if prs:
        line("prs", " ".join(sorted(prs, key=lambda x: int(x[1:]))))
    if jiras:
        line("jiras", " ".join(sorted(jiras)))
    line("resume", f"claude --resume {shlex.quote(name) if name else session_id}")

    if not want_ai or not prompts:
        return
    # the summary is made in the background during the session (Stop hook -> summary-bg.sh), so exit is instant
    f = os.path.join(SUMMARY_DIR, session_id)
    if not os.path.exists(f):  # no Stop-hook summary on this machine: make one now (one small haiku call)
        print(f"  {DIM}summarising…{RESET}", end="\r", flush=True)
        summarise(transcript, session_id)
        print(" " * 20, end="\r")
    s = open(f).read().strip() if os.path.exists(f) else ""
    if s:
        line("summary", s)
    else:
        line("last ask", prompts[-1].splitlines()[0][:90])


def summarise(transcript, session_id):
    """Background mode: one-line haiku summary of the session's requests -> SUMMARY_DIR/<session id>."""
    prompts = []
    with open(transcript) as fh:
        for raw in fh:
            try:
                r = json.loads(raw)
            except ValueError:
                continue
            if r.get("type") == "user" and not r.get("isMeta"):
                prompts += [t.strip() for t in texts((r.get("message") or {}).get("content")) if t.strip() and not t.strip().startswith("<")]
    if not prompts:
        return
    convo = "\n".join(f"- {p[:100]}" for p in prompts[-10:])[-1200:]  # small input: cheap + fast
    cmd = ["claude", "-p", "--model", "haiku", "--tools", "", "--strict-mcp-config", "--disable-slash-commands",
           "--no-session-persistence", "--setting-sources", "", "--system-prompt", "you write one-line summaries.",
           "in max 15 lowercase words, what did i work on in these requests? no preamble.\n" + convo]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=30, cwd="/tmp", stdin=subprocess.DEVNULL,
                             env={**os.environ, "CLAUDE_RECAP": "1"}).stdout.strip().splitlines()
    except (subprocess.SubprocessError, OSError):
        return
    if out and out[0].strip():
        os.makedirs(SUMMARY_DIR, exist_ok=True)
        tmp = os.path.join(SUMMARY_DIR, f".{session_id}.tmp")
        with open(tmp, "w") as fh:
            fh.write(out[0].strip() + "\n")
        os.replace(tmp, os.path.join(SUMMARY_DIR, session_id))


if __name__ == "__main__":
    if sys.argv[1] == "--bg-summary":
        summarise(sys.argv[2], sys.argv[3])
    else:
        main(sys.argv[1], sys.argv[2], "--no-ai" not in sys.argv)
