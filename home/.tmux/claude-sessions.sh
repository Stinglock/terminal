#!/usr/bin/env bash
set -euo pipefail

map_file="${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect/claude_sessions.tsv"

save() {
    local tmp
    tmp="$(mktemp)"
    for f in "$HOME"/.claude/sessions/*.json; do
        [ -e "$f" ] || continue
        IFS=$'\t' read -r pid session_id cwd pane < <(jq -r '[.pid, .sessionId, .cwd, (.tmux // "" | sub("^.*\\."; ""))] | @tsv' "$f") || continue
        [ -n "$pane" ] && kill -0 "$pid" 2>/dev/null || continue
        target="$(tmux display-message -p -t "$pane" '#S:#I.#P' 2>/dev/null)" || continue
        printf '%s\t%s\t%s\n' "$target" "$session_id" "$cwd" >> "$tmp"
    done
    mv "$tmp" "$map_file"
}

restore() {
    [ -f "$map_file" ] || exit 0
    while IFS=$'\t' read -r target session_id cwd; do
        tmux has-session -t "${target%%:*}" 2>/dev/null || continue
        tmux send-keys -t "$target" "cd $(printf '%q' "$cwd") && claude --resume $session_id" Enter
    done < "$map_file"
}

"$1"
