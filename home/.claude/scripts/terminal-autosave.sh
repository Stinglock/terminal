#!/usr/bin/env bash
# PostToolUse hook (Edit/Write/MultiEdit): when claude edits a file the shared terminal repo tracks,
# push it to the other machines ~30s later (one commit per burst of edits). pull-only machines skip it.
[ -n "$CLAUDE_RECAP" ] && exit 0
repo="${TERMINAL:-$HOME/src/terminal}"
[ -x "$repo/save.sh" ] || exit 0
# shellcheck source=/dev/null
[ -r "$HOME/.config/he-profile.sh" ] && . "$HOME/.config/he-profile.sh"
[ "${TERMINAL_PUSH:-1}" = 0 ] && exit 0
f=$(jq -r '.tool_input.file_path // empty')
[ -n "$f" ] || exit 0
rel=${f#"$HOME"/}
[ "$rel" != "$f" ] && grep -qxF "$rel" "$repo/files.txt" || exit 0
pending="$HOME/.cache/terminal-autosave.pending"
[ -e "$pending" ] && exit 0   # a save is already queued and will pick this edit up too
mkdir -p "${pending%/*}" && touch "$pending"
setsid -f bash -c 'sleep 30; rm -f "$1"; flock -w 120 "$1.lock" "$2/save.sh" "auto: $3 edits" >> "$HOME/.cache/terminal-autosave.log" 2>&1' _ "$pending" "$repo" "${HE_PROFILE:-machine}" < /dev/null > /dev/null 2>&1
exit 0
