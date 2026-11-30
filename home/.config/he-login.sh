# login-shell setup shared by every machine, sourced from ~/.bash_profile (profile: ~/.config/he-profile.sh via wire.sh)
#   ssh login: agent socket for tmux, palette, login routine (5s countdown), then the one tmux session
#   every login shell: oh-my-posh prompt, "exit tmux" closes the current window

export PATH="$HOME/.local/bin:$PATH"
# shellcheck source=/dev/null
[ -r "$HOME/.config/he-profile.sh" ] && . "$HOME/.config/he-profile.sh"   # HE_TMUX_SESSION, colours

if [ -n "$SSH_CONNECTION" ] && [ -S "$SSH_AUTH_SOCK" ] && [ "$SSH_AUTH_SOCK" != "$HOME/.ssh/ssh_auth_sock" ]; then
    mkdir -p "$HOME/.ssh" && ln -sf "$SSH_AUTH_SOCK" "$HOME/.ssh/ssh_auth_sock"
fi

if [[ $- == *i* ]] && command -v oh-my-posh > /dev/null; then
    eval "$(oh-my-posh init bash --config ~/.config/oh-my-posh/work-theme.omp.json)"
fi

if [ -n "$SSH_CONNECTION" ] && [ -t 0 ] && [ -z "$TMUX" ] && [[ $- == *i* ]] && [ "$TERM_PROGRAM" != vscode ]; then
    [ -x "$HOME/.local/bin/work-palette.sh" ] && "$HOME/.local/bin/work-palette.sh"
    if [ -z "${LOGIN_DONE:-}" ] && [ -x "$HOME/.local/bin/login-routine" ]; then
        export LOGIN_DONE=1
        "$HOME/.local/bin/login-routine" && read -rsp $'   \e[2mpress enter to join tmux\e[0m' _ && echo
    fi
    # one session only; -D kicks stale clients so window sizes cant fight
    command -v tmux > /dev/null && tmux new-session -A -D -s "${HE_TMUX_SESSION:-dev}"
fi

exit() {
    if [[ "$1" == "tmux" && -n "$TMUX" ]]; then tmux kill-window; else builtin exit "$@"; fi
}
