# terminal look-and-feel extras (sourced from ~/.bashrc)

# cat and man pages with syntax highlighting (bat; called batcat on ubuntu)
if command -v batcat >/dev/null; then
    cat() {  # bat for `cat file` to the screen; flags or pipes get real cat so scripts/pipes behave
        if [ -t 1 ] && [ $# -gt 0 ] && [[ " $* " != *" -"* ]]; then batcat --paging=never --style=plain "$@"; else command cat "$@"; fi
    }
    alias bat='batcat'
    export MANPAGER="sh -c 'col -bx | batcat -l man -p'"
    export MANROFFOPT="-c"
fi

# fzf: ctrl+r history, ctrl+t files with preview, alt+c cd
export FZF_CTRL_T_OPTS="--preview 'batcat --color=always --style=numbers --line-range :200 {} 2>/dev/null || ls -AF --color=always {}'"
export FZF_ALT_C_OPTS="--preview 'ls -AF --color=always {}'"
[ -r /usr/share/doc/fzf/examples/key-bindings.bash ] && . /usr/share/doc/fzf/examples/key-bindings.bash

# lsd (preferred; skips the outdated sandboxed snap) or eza: icons, folders first, git status; ll = long, lt = tree
if command -v lsd >/dev/null && [ "$(command -v lsd)" != /snap/bin/lsd ]; then
    alias ls='lsd -AF --group-dirs first --icon auto'
    alias ll='lsd -lAF --group-dirs first --icon auto --git --date relative --blocks permission,size,date,git,name'
    alias lt='lsd -AF --group-dirs first --icon auto --tree --depth 2 --ignore-glob .git --ignore-glob node_modules --ignore-glob vendor'
elif command -v eza >/dev/null; then
    alias ls='eza --icons=auto --group-directories-first -aF'
    alias ll='eza --icons=auto --group-directories-first -al --git --time-style=relative --no-user'
    alias lt='eza --icons=auto --group-directories-first --tree --level=2 -a --git-ignore'
fi
