#!/usr/bin/env bash
# PostToolUse hook (Edit/Write/MultiEdit): when claude edits a file the shared terminal repo tracks,
# push it to the other machines ~30s later (one commit per burst of edits). pull-only machines never push:
# they refresh ~/terminal-for-dev-home.patch and say to carry it to dev-home.
[ -n "$CLAUDE_RECAP" ] && exit 0
repo="${TERMINAL:-$HOME/src/terminal}"
[ -x "$repo/save.sh" ] || exit 0
# shellcheck source=/dev/null
[ -r "$HOME/.config/he-profile.sh" ] && . "$HOME/.config/he-profile.sh"
f=$(jq -r '.tool_input.file_path // empty')
[ -n "$f" ] || exit 0
rel=${f#"$HOME"/}
[ "$rel" != "$f" ] && grep -qxF "$rel" "$repo/files.txt" || exit 0
if [ "${TERMINAL_PUSH:-1}" = 0 ]; then
    [ -x "$repo/pending.sh" ] || exit 0
    s=$("$repo/pending.sh" --sync 2> /dev/null) || exit 0
    [ -n "$s" ] && jq -nc --arg m "terminal: pull-only machine, this edit stays here. carry it to dev-home: ~/terminal-for-dev-home.patch ($s)" '{systemMessage: $m}'
    exit 0
fi
pending="$HOME/.cache/terminal-autosave.pending"
[ -e "$pending" ] && exit 0   # a save is already queued and will pick this edit up too
mkdir -p "${pending%/*}" && touch "$pending"
setsid -f bash -c 'sleep 30; rm -f "$1"; flock -w 120 "$1.lock" "$2/save.sh" "auto: $(hostname -s) edits" >> "$HOME/.cache/terminal-autosave.log" 2>&1' _ "$pending" "$repo" < /dev/null > /dev/null 2>&1
exit 0
