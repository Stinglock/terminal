#!/usr/bin/env bash
# window-row stats for tmux (cpu load, ram, disk free), rendered by oh-my-posh and converted to tmux styles
PATH="$HOME/.local/bin:$PATH"
export HE_DISK_FREE="$(df --output=pcent / | tail -1 | tr -dc 0-9 | awk "{print 100-\$1}")%"
oh-my-posh print primary --config "$HOME/.config/oh-my-posh/work-stats.omp.json" --shell bash --escape=false 2> /dev/null \
    | perl -pe 's/#/##/g;
        s/\e\[48;2;(\d+);(\d+);(\d+)m/sprintf("#[bg=#%02x%02x%02x]",$1,$2,$3)/ge;
        s/\e\[38;2;(\d+);(\d+);(\d+)m/sprintf("#[fg=#%02x%02x%02x]",$1,$2,$3)/ge;
        s/\e\[(0|49)?m/#[bg=#06454e,fg=#ffffff]/g; s/\e\[39m/#[fg=#ffffff]/g; s/\e\[[0-9;]*[A-Za-z]//g'
printf '  '
