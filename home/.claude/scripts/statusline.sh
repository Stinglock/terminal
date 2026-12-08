#!/bin/bash
out=$("$HOME/.claude/scripts/usage-limits.sh")
printf '%s' "$out"
# under the input box: the shutdown warning when one is due within the hour, else the tmux window name
# (in tmux, usage-limits.sh prints nothing: the usage goes to the tmux info bar instead)
left=0
if [ -x /usr/local/bin/shutdown-target ] && target=$(/usr/local/bin/shutdown-target) && [[ -n $target ]]; then
    left=$(( target - $(date +%s) ))
fi
if ! (( left > 0 && left <= 3600 )); then
    if [ -z "$out" ] && [ -n "$TMUX_PANE" ]; then
        # claude converts status line colours to its own 256-colour pick (#c22809 came out pink, 161), so
        # hand it the nearest 256 colour to this machine's theme crimson (THEME_ACCENT2) ourselves
        hex=$( [ -f "$HOME/.config/he-profile.sh" ] && . "$HOME/.config/he-profile.sh"; echo "${THEME_ACCENT2:-#c22809}")
        hex=${hex#\#}
        bg=$(awk -v r=$((16#${hex:0:2})) -v g=$((16#${hex:2:2})) -v b=$((16#${hex:4:2})) 'function near(v,  i,best,d,bd){split("0 95 135 175 215 255",L," ");bd=999;for(i=1;i<=6;i++){d=v-L[i];if(d<0)d=-d;if(d<bd){bd=d;best=i-1}}return best}
            BEGIN{print 16+36*near(r)+6*near(g)+near(b)}')
        printf '\033[22;1;38;5;255;48;5;%sm %s \033[0m' "$bg" "$(tmux display -p -t "$TMUX_PANE" '#W' 2> /dev/null)"   # white on the theme crimson, like the active tab
    fi
    exit 0
fi
[ -n "$out" ] && printf '\n'
printf '\033[38;2;208;56;45m⏻ automated shutdown will occur at %s (%d min) unless postponed · run delay-shutdown to push 1h\033[0m' "$(date -d @"$target" +%H:%M)" $(( (left + 59) / 60 ))
