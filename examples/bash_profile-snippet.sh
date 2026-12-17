# login routine, then join tmux. runs in local terminals and over ssh, never inside tmux
if [ -t 0 ] && [[ $- == *i* ]] && [ -z "$TMUX" ] && [ "$TERM_PROGRAM" != vscode ] \
   && [ -z "${LOGIN_DONE:-}" ] && [ -x "$HOME/.local/bin/login-routine" ]; then
    export LOGIN_DONE=1
    [ -x "$HOME/.local/bin/work-palette.sh" ] && "$HOME/.local/bin/work-palette.sh"
    "$HOME/.local/bin/login-routine" && read -rsp $'   \e[2mpress enter to join tmux\e[0m' _ && echo
    tmux new-session -A -D -s dev-home
fi
