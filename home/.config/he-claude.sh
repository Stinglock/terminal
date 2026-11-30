# claude wrapper shared by every machine, sourced from ~/.bashrc
#   new session in a named tmux window takes the window name; on exit: clear + transcript recap + haiku summary
claude() {
    local start rc f
    start=$(date +%s)
    local name=()
    case " $* " in
        *" -r "*|*" --resume "*|*" -c "*|*" --continue "*|*" -n "*|*" --name "*|*" -p "*|*" --print "*) ;;
        *) [ -n "$TMUX" ] && [ "$(tmux display -p -t "$TMUX_PANE" '#{automatic-rename}')" = 0 ] \
               && name=(--name "$(tmux display -p -t "$TMUX_PANE" '#W')") ;;
    esac
    command claude "${name[@]}" "$@"; rc=$?
    case " $* " in *" -p "*|*" --print "*|*" -h "*|*" --help "*|*" -v "*|*" --version "*) return $rc ;; esac
    f="$HOME/.cache/claude-last-session-${TMUX_PANE#%}"
    if [ -t 1 ] && [ -s "$f" ] && [ "$(stat -c %Y "$f")" -ge "$start" ]; then
        clear -x
        python3 "$HOME/.claude/scripts/session-recap.py" "$(jq -r .transcript_path "$f")" "$(jq -r .session_id "$f")"
    fi
    return $rc
}
