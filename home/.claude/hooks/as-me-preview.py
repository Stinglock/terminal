#!/usr/bin/env python3
"""Prints a coloured "as you" block (where it's going, what it replies to, what it says) for approval-gate.sh."""
import json, re, shlex, subprocess, sys, textwrap

BAR, LABEL, MUTED, FG = "#ed5316", "#a5d6a7", "#c8d6d8", "#ffffff"
BODY_KEYS = ("body", "commentBody", "comment", "message", "text", "markdown_text", "content")


def c(hex_, s, bold=False):
    r, g, b = (int(hex_[i:i + 2], 16) for i in (1, 3, 5))
    return f"\033[{'1;' if bold else ''}38;2;{r};{g};{b}m{s}\033[0m"


def run(*args):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=5, stdin=subprocess.DEVNULL)
        return r.stdout.strip() if r.returncode == 0 else ""
    except Exception:
        return ""


def short(s, n=160):
    s = " ".join(str(s).split())
    return s if len(s) <= n else s[: n - 1] + "…"


def parent_comment(repo, cid, kind="pulls"):
    out = run("gh", "api", f"repos/{repo}/{kind}/comments/{cid}", "--jq", '"\\(.user.login): \\(.body)"')
    return short(out) if out else None


def title(repo, num):
    t = run("gh", "api", f"repos/{repo}/issues/{num}", "--jq", ".title")
    return f"{repo}#{num}" + (f" · {short(t, 70)}" if t else "")


def heredoc(tok):
    m = re.search(r"<<-?\s*['\"]?(\w+)['\"]?\n(.*?)\n\s*\1\b", tok, re.S)
    return m.group(2) if m else tok


def from_bash(cmd, cwd):
    to = reply = body = None
    try:
        toks = shlex.split(cmd, posix=True)
    except ValueError:
        toks = cmd.split()
    if "gh" not in toks:
        return None
    t = toks[toks.index("gh"):]
    repo = None
    for i, x in enumerate(t):
        if x in ("-R", "--repo") and i + 1 < len(t):
            repo = t[i + 1]
        if x in ("--body", "-b") and i + 1 < len(t):
            body = heredoc(t[i + 1])
        if x == "--body-file" and i + 1 < len(t):
            try:
                body = open(t[i + 1]).read()
            except OSError:
                pass
        if x in ("-f", "-F", "--field", "--raw-field") and i + 1 < len(t) and t[i + 1].startswith("body="):
            body = heredoc(t[i + 1][5:])
    if len(t) > 2 and t[1] in ("pr", "issue") and t[2] in ("comment", "review"):
        num = next((x for x in t[3:] if re.fullmatch(r"\d+|https://\S+/\d+", x)), None)
        if num and num.startswith("http"):
            m = re.search(r"github\.com/([^/]+/[^/]+)/(?:pull|issues)/(\d+)", num)
            repo, num = (m.group(1), m.group(2)) if m else (repo, num)
        if not repo:
            repo = run("gh", "repo", "view", "--json", "nameWithOwner", "--jq", ".nameWithOwner") if not cwd else \
                run("git", "-C", cwd, "remote", "get-url", "origin")
            repo = re.sub(r"^(git@github\.com:|https://github\.com/)|\.git$", "", repo)
        to = title(repo, num) if num and repo else f"{t[1]} {t[2]}"
    elif len(t) > 2 and t[1] == "api":
        path = next((x for x in t[2:] if x.startswith("repos/") or x.startswith("/repos/")), "").lstrip("/")
        m = re.match(r"repos/([^/]+/[^/]+)/(pulls|issues)/(\d+)/(comments|reviews)", path)
        r = re.match(r"repos/([^/]+/[^/]+)/pulls/\d+/comments/(\d+)/replies", path)
        e = re.match(r"repos/([^/]+/[^/]+)/(pulls|issues)/comments/(\d+)$", path)
        if r:
            to, reply = title(r.group(1), path.split("/")[4]), parent_comment(r.group(1), r.group(2))
        elif m:
            to = title(m.group(1), m.group(3))
        elif e:
            to, reply = f"{e.group(1)} · editing comment {e.group(3)}", parent_comment(e.group(1), e.group(3), e.group(2))
        else:
            return None
    else:
        return None
    return to, reply, body


def from_mcp(tool, ti):
    name = tool.split("__")[-1]
    body = next((ti[k] for k in BODY_KEYS if isinstance(ti.get(k), str) and ti[k].strip()), None)
    if body is None:
        return None
    to = reply = None
    owner, repo = ti.get("owner"), ti.get("repo")
    num = ti.get("pullNumber") or ti.get("issue_number") or ti.get("issueNumber")
    if owner and repo:
        full = f"{owner}/{repo}"
        to = title(full, num) if num else full
        if ti.get("commentId"):
            reply = parent_comment(full, ti["commentId"])
        if ti.get("path"):
            to += f" · {ti['path']}:{ti.get('line', '')}"
    elif ti.get("issueIdOrKey"):
        to = str(ti["issueIdOrKey"]) + (" · editing comment" if ti.get("commentId") else "")
    elif ti.get("channel_id") or ti.get("channel"):
        to = f"slack {ti.get('channel_id') or ti.get('channel')}" + (" · thread" if ti.get("thread_ts") else "")
    elif ti.get("to") or ti.get("threadId") or ti.get("messageId"):
        to = f"email {ti.get('to') or ti.get('threadId') or ti.get('messageId')}"
    return to or name.replace("_", " "), reply, body


def main():
    data = json.load(sys.stdin)
    tool, ti = data.get("tool_name", ""), data.get("tool_input", {}) or {}
    got = from_bash(ti.get("command", ""), data.get("cwd")) if tool == "Bash" else from_mcp(tool, ti)
    if not got or not got[2]:
        return
    to, reply, body = got
    lines = body.replace("\\`", "`").strip().splitlines()
    quoted = [l.lstrip("> ").rstrip() for l in lines if l.startswith(">")]
    said = "\n".join(l for l in lines if not l.startswith(">")).strip()
    if not reply and quoted:
        reply = short(" ".join(quoted))
    bar = c(BAR, "▌")
    out = ["", f"{bar} {c(BAR, 'AS YOU', True)}"]
    out.append(f"{bar} {c(LABEL, 'to       ', True)}{c(MUTED, to)}")
    if reply:
        out.append(f"{bar} {c(LABEL, 'replying ', True)}{c(MUTED, reply)}")
    out.append(f"{bar} {c(LABEL, 'saying', True)}")
    for para in said.splitlines() or [""]:
        for l in textwrap.wrap(para, 90) or [""]:
            out.append(f"{bar}   {c(FG, l, True)}")
    print("\n".join(out))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
