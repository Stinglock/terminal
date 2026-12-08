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
    [ -z "$out" ] && [ -n "$TMUX_PANE" ] && printf '\033[22;1;38;2;255;255;255;48;2;194;40;9m %s \033[0m' "$(tmux display -p -t "$TMUX_PANE" '#W' 2> /dev/null)"   # white on the theme crimson, like the active tab
    exit 0
fi
[ -n "$out" ] && printf '\n'
printf '\033[38;2;208;56;45m⏻ automated shutdown will occur at %s (%d min) unless postponed · run delay-shutdown to push 1h\033[0m' "$(date -d @"$target" +%H:%M)" $(( (left + 59) / 60 ))
