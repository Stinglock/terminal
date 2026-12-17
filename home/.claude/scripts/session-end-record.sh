#!/usr/bin/env bash
# SessionEnd hook: remember which session just ended in this tmux pane, for the claude() recap wrapper
[ -n "$CLAUDE_RECAP" ] && exit 0
in="$(cat)"
mkdir -p "$HOME/.cache"
printf '%s\n' "$in" | jq -c '{session_id, transcript_path, reason}' > "$HOME/.cache/claude-last-session-${TMUX_PANE#%}" 2>/dev/null
exit 0
