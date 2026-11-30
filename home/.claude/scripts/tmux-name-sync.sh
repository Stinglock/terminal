#!/usr/bin/env bash
# keep the tmux window name and the claude session name (/rename) in sync
#   from-claude            claude hook (stdin json): window name <- session's custom title
#   from-tmux PANE NAME    tmux window-renamed hook: session name <- window name (via /rename)

title_of() { grep -o '"customTitle":"[^"]*"' "$1" 2>/dev/null | tail -1 | sed 's/^"customTitle":"//; s/"$//'; }

case "$1" in
from-claude)
    [ -n "$CLAUDE_RECAP" ] || [ -z "$TMUX_PANE" ] && exit 0
    input=$(cat)
    transcript=$(jq -r '.transcript_path // empty' <<< "$input")
    title=$(title_of "$transcript")
    if [ -z "$title" ]; then
        # untitled session in a user-named window: backfill the name once claude is idle
        [ "$(jq -r '.hook_event_name // empty' <<< "$input")" = Stop ] || exit 0
        [ "$(tmux display -p -t "$TMUX_PANE" '#{automatic-rename}')" = 0 ] || exit 0
        tmux send-keys -t "$TMUX_PANE" -l "/rename $(tmux display -p -t "$TMUX_PANE" '#W')" && tmux send-keys -t "$TMUX_PANE" Enter
        exit 0
    fi
    [ "$(tmux display -p -t "$TMUX_PANE" '#W')" = "$title" ] || tmux rename-window -t "$TMUX_PANE" "$title"
    ;;
from-tmux)
    pane="$2" name="$3"
    [ "$(tmux display -p -t "$pane" '#{automatic-rename}')" = 1 ] && exit 0
    for f in "$HOME"/.claude/sessions/*.json; do
        read -r pid sid cwd < <(jq -r 'select((.tmux // "") | endswith(".'"$pane"'")) | [.pid, .sessionId, .cwd] | @tsv' "$f" 2>/dev/null) || continue
        [ -n "$sid" ] && kill -0 "$pid" 2>/dev/null || continue
        transcript="$HOME/.claude/projects/$(printf '%s' "$cwd" | tr '/.' '--')/$sid.jsonl"
        [ "$(title_of "$transcript")" = "$name" ] && exit 0
        tmux send-keys -t "$pane" -l "/rename $name" && tmux send-keys -t "$pane" Enter
        exit 0
    done
    ;;
esac
exit 0
