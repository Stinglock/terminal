#!/usr/bin/env bash
# Stop hook: refresh this session's one-line haiku summary in the background (at most every 2 min),
# so the recap the claude() wrapper prints on exit is instant. session-recap.py --bg-summary does the work.
[ -n "$CLAUDE_RECAP" ] && exit 0
in="$(cat)"
sid=$(jq -r '.session_id // empty' <<<"$in"); tp=$(jq -r '.transcript_path // empty' <<<"$in")
[ -n "$sid" ] && [ -f "$tp" ] || exit 0
stamp="$HOME/.cache/claude-summary/.$sid.ran"
mkdir -p "${stamp%/*}"
[ -f "$stamp" ] && [ $(( $(date +%s) - $(stat -c %Y "$stamp") )) -lt 120 ] && exit 0
touch "$stamp"
setsid -f python3 "$HOME/.claude/scripts/session-recap.py" --bg-summary "$tp" "$sid" </dev/null >/dev/null 2>&1
exit 0
