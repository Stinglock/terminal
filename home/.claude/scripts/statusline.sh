#!/bin/bash
out=$("$HOME/.claude/scripts/usage-limits.sh")
printf '%s' "$out"
[ -x /usr/local/bin/shutdown-target ] || exit 0
target=$(/usr/local/bin/shutdown-target)
[[ -n $target ]] || exit 0
left=$(( target - $(date +%s) ))
(( left > 0 && left <= 3600 )) || exit 0
[ -n "$out" ] && printf '\n'
printf '\033[38;2;208;56;45m⏻ automated shutdown will occur at %s (%d min) unless postponed · run delay-shutdown to push 1h\033[0m' "$(date -d @"$target" +%H:%M)" $(( (left + 59) / 60 ))
