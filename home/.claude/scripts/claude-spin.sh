#!/usr/bin/env bash
# One red letter sweeps across the tmux window name while claude works in that window
# (like claude's spinner text). notify-waiting.sh sets @claude_working and starts this;
# work-theme.conf draws @claude_a, @claude_b (the red letter) and @claude_c in place of #W.
# One ticker serves every window and exits once nothing is working.
exec 9> "${XDG_RUNTIME_DIR:-/tmp}/claude-spin.lock"
flock -n 9 || exit 0

STEP=0.2   # seconds per letter
tick=0
while :; do
    wins=$(tmux list-windows -a -F '#{window_id}|#{@claude_working}|#{@claude_pos}|#{window_name}' 2> /dev/null) || exit 0
    cmd=() any=0
    while IFS='|' read -r id working pos name; do
        [ "$working" = 1 ] || continue
        # safety net every ~2s: a turn interrupted with esc never runs the Stop hook,
        # so stop once claude's footer no longer says "esc to interrupt"
        if ((tick % 10 == 9)) && ! tmux capture-pane -p -t "$id" 2> /dev/null | grep -q 'esc to interrupt'; then
            cmd+=(set -wu -t "$id" @claude_working \;)
            continue
        fi
        any=1
        n=${#name}
        ((n > 0)) || continue
        pos=$(((${pos:--1} + 1) % n))
        cmd+=(set -w -t "$id" @claude_pos "$pos" \; set -w -t "$id" @claude_a "${name:0:pos}" \;
            set -w -t "$id" @claude_b "${name:pos:1}" \; set -w -t "$id" @claude_c "${name:pos+1}" \;)
    done <<< "$wins"
    for c in $(tmux list-clients -F '#{client_name}' 2> /dev/null); do cmd+=(refresh-client -S -t "$c" \;); done
    ((${#cmd[@]})) && tmux "${cmd[@]}" 2> /dev/null
    ((any)) || exit 0
    tick=$((tick + 1))
    sleep "$STEP"
done
