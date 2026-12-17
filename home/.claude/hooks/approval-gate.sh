#!/usr/bin/env bash
# PreToolUse gate: anything that leaves the machine (git push, github/slack/jira/notion writes...) asks first; local work never does
input="$(cat)"
tool="$(jq -r '.tool_name // ""' <<<"$input")"
reason=""

if [[ $tool == Bash ]]; then
  cmd="$(jq -r '.tool_input.command // ""' <<<"$input")"
  # local git (commit, reset, branch -d...) runs freely; only push leaves the box (save.sh in a repo pushes too)
  if save="$(grep -oE '[^ ;&|]*/save\.sh' <<<"$cmd" | head -1)" && [[ -n $save ]]; then
    dir="$(dirname "${save/#\~/$HOME}")"
    repo="$(git -C "$dir" remote get-url origin 2>/dev/null | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')"
    reason="⇡ push · ${repo:-$(basename "$dir") (no remote yet)} · $(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  elif grep -qE '(^|[;&|(` ]|\$\()git( -C [^ ]+)?( -c [^ ]+)* +push\b' <<<"$cmd"; then
    dir="$(grep -oE 'git -C [^ ;&|]+' <<<"$cmd" | tail -1 | cut -d' ' -f3)"
    [[ -z $dir ]] && dir="$(grep -oE '(^|[;&|( ])cd +[^ ;&|]+' <<<"$cmd" | tail -1 | sed -E 's/.*cd +//')"
    dir="${dir/#\~/$HOME}"
    [[ -z $dir || $dir != /* ]] && dir="$(jq -r '.cwd // ""' <<<"$input")${dir:+/$dir}"
    repo="$(git -C "$dir" remote get-url origin 2>/dev/null | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')"
    branch="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
    verb="push"; grep -qE 'push.*(--force|-f\b)' <<<"$cmd" && verb="force push ⚠"
    reason="⇡ $verb · ${repo:-$(basename "$dir")}${branch:+ · $branch}"
  elif grep -qE '(^|[;&|(` ]|\$\()gh +(pr +(create|comment|review|merge|close|edit|ready|reopen|lock|unlock)|issue +(create|comment|edit|close|reopen|delete|transfer|lock)|release +(create|edit|delete|upload)|workflow +(run|enable|disable)|run +(rerun|cancel)|repo +(create|delete|edit|fork|rename|archive)|label +(create|edit|delete)|secret|variable|gist +(create|edit|delete))\b' <<<"$cmd"; then
    reason="✎ github · $(grep -oE 'gh +[a-z]+ +[a-z-]+' <<<"$cmd" | head -1 | sed -E 's/gh +//')"
  elif grep -qE '(^|[;&|(` ]|\$\()gh +api +graphql\b' <<<"$cmd"; then
    grep -qiE '\bmutation\b' <<<"$cmd" && reason="✎ github · graphql mutation"
  elif grep -qE '(^|[;&|(` ]|\$\()gh +api\b' <<<"$cmd" && grep -qE '(-X|--method) *(POST|PUT|PATCH|DELETE)|(^| )(-f|-F|--field|--raw-field|--input)( |=)' <<<"$cmd"; then
    reason="✎ github · api $(grep -oE 'gh +api +[^ ]+' <<<"$cmd" | head -1 | sed -E 's/gh +api +//')"
  elif grep -qiE 'curl\b.*(slack\.com|atlassian\.net|api\.github\.com)' <<<"$cmd" && grep -qE '(-X|--request) *(POST|PUT|PATCH|DELETE)|(^| )(-d|--data[a-z-]*|-F|--form)( |=)' <<<"$cmd"; then
    reason="✎ $(grep -oiE 'slack|atlassian|github' <<<"$cmd" | head -1 | tr A-Z a-z) · api write"
  fi
elif [[ $tool == mcp__* ]]; then
  name="${tool##*__}"
  # mcp servers listed in ~/.config/approval-gate-skip (one per line) are read-only for us: never ask
  # an allow rule from "yes, and don't ask again" (user settings, or .claude/ in the cwd or any parent) skips the gate
  allowed=""
  d="$(jq -r '.cwd // ""' <<<"$input")"
  files=(~/.claude/settings.json ~/.claude/settings.local.json)
  while [[ -n $d && $d != / ]]; do files+=("$d/.claude/settings.json" "$d/.claude/settings.local.json"); d="$(dirname "$d")"; done
  for f in "${files[@]}"; do
    [[ -r $f ]] && jq -e --arg t "$tool" --arg s "${tool%__*}" '.permissions.allow // [] | any(. == $t or . == $s or . == ($s + "__*"))' "$f" >/dev/null 2>&1 && allowed=1 && break
  done
  if [[ -n $allowed ]]; then
    :
  elif [[ -r ~/.config/approval-gate-skip ]] && grep -qxF "$(sed -E 's/^mcp__([^_]+(_[^_]+)*)__.*/\1/' <<<"$tool")" ~/.config/approval-gate-skip; then
    :
  elif grep -qiE '^(slack_)?(send|post|schedule|create|update|edit|delete|add|addOrEdit|merge|push|fork|transition|execute(Write|Destructive)|reply|forward|share|trash|move|respond|resolve|set|label|unlabel|mark|unmark|untrash|restore|request|sub_issue_write|issue_write|pull_request_review_write|copy|apply|upload|certify|uncertify|unshare|manage|notion-(create|update|delete|move|duplicate|restore|resolve|set|send|spawn|stop|upload|link|convert))' <<<"$name"; then
    server="${tool#mcp__}"; server="${server%%__*}"; server="${server#claude_ai_}"
    name="${name#slack_}"; reason="✎ ${server,,} · ${name//_/ }"
  fi
fi

[[ -z $reason ]] && exit 0
reason+="$(python3 "$(dirname "$0")/as-me-preview.py" <<<"$input" 2>/dev/null)"
jq -n --arg r "$reason" \
  '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $r}}'
