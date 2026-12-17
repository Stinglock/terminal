#!/usr/bin/env bash
# Claude Code Stop / Notification / PreToolUse(AskUserQuestion) hook: flag this tmux window
# when the session is waiting for you. Rings the bell on the pane (tmux marks the window in
# the status bar and passes the bell on, so Windows Terminal flashes) and shows a short
# message on attached clients. Does nothing outside tmux.
#
# The window name also goes red (work-theme.conf reads @claude_waiting), but only when
# claude actually needs you: a permission prompt, a question box, or a turn that ends by
# asking or offering something ("ok to commit?", "next is step 2, whenever youre ready").
# A turn that just reports back stays white.
# "working" mode: UserPromptSubmit / PostToolUse, animates the name while claude is busy (claude-spin.sh)
# "clear" mode: SessionEnd
[ -n "$TMUX" ] && [ -n "$TMUX_PANE" ] || exit 0

opt() { tmux show -wqv -t "$TMUX_PANE" "$1"; }
unset_opt() { [ -z "$(opt "$1")" ] || tmux set -wu -t "$TMUX_PANE" "$1"; }

case "${1:-}" in
  clear) unset_opt @claude_waiting; unset_opt @claude_working; exit 0 ;;
  working)
    # UserPromptSubmit / PostToolUse: claude is busy, so the name animates (claude-spin.sh).
    # a background subagent's tool calls don't count: they'd wipe a real "needs you"
    input=$(cat)
    [ -z "$(jq -r '.agent_id // empty' <<< "$input" 2>/dev/null)" ] || exit 0
    unset_opt @claude_waiting
    if [ -z "$(opt @claude_working)" ]; then
      name=$(tmux display -p -t "$TMUX_PANE" '#W')
      tmux set -w -t "$TMUX_PANE" @claude_pos 0 \; set -w -t "$TMUX_PANE" @claude_a "" \; \
        set -w -t "$TMUX_PANE" @claude_b "${name:0:1}" \; set -w -t "$TMUX_PANE" @claude_c "${name:1}" \; \
        set -w -t "$TMUX_PANE" @claude_working 1
    fi
    setsid -f "$HOME/.claude/scripts/claude-spin.sh" > /dev/null 2>&1 < /dev/null
    exit 0 ;;
esac

input=$(cat)
unset_opt @claude_working   # the turn ended, or claude stopped to ask: no more animation
event=$(jq -r '.hook_event_name // empty' <<< "$input" 2>/dev/null)

# does the turn's last message ask or offer something? checks its last few lines
asks_you() {
  local text transcript
  text=$(jq -r '.last_assistant_message // empty' <<< "$input" 2>/dev/null)
  if [ -z "$text" ]; then
    transcript=$(jq -r '.transcript_path // empty' <<< "$input" 2>/dev/null)
    [ -r "$transcript" ] || return 1
    text=$(tail -n 200 "$transcript" | jq -r 'select(.type == "assistant") | [.message.content[]? | select(.type == "text") | .text] | join("\n") | select(length > 0)' 2>/dev/null | tail -n 40)
  fi
  grep -v '^[[:space:]]*$' <<< "$text" | tail -n 4 | grep -qiE \
    '\?|whenever (you|youre|you'\''re) ready|ready when you are|want me to|should i |shall i |ok to |okay to |let me know|your call|up to you|say (if|the word|go)|go ahead|do you want|would you like|which (one|do you)'
}

needs_you=0
case "$event" in
  Notification)
    # the idle reminder ("Claude is waiting for your input") follows every finished turn: not a need
    jq -r '.message // empty' <<< "$input" | grep -qi 'waiting for your input' || needs_you=1 ;;
  PreToolUse) needs_you=1 ;;   # AskUserQuestion: a question box is up
  Stop) asks_you && needs_you=1 ;;
esac
((needs_you)) && tmux set -w -t "$TMUX_PANE" @claude_waiting 1 2>/dev/null
[ "$event" = PreToolUse ] && exit 0

info=$(tmux display -p -t "$TMUX_PANE" '#{window_active}|#{session_attached}|#{window_index}|#{window_name}|#{pane_tty}' 2>/dev/null) || exit 0
IFS='|' read -r active attached idx name tty <<EOF
$info
EOF

# you're on this window right now: no alert
[ "$active" = 1 ] && [ "${attached:-0}" -gt 0 ] && exit 0

case "$event" in
  Notification) why="needs you" ;;
  *)            why="is waiting" ;;
esac

[ -w "$tty" ] && printf '\a' > "$tty"
tmux display-message -d 4000 "⏳ $idx:$name $why" 2>/dev/null
exit 0
