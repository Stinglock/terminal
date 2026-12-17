#!/bin/bash
in=$(cat)
out=$("$HOME/.claude/scripts/usage-limits.sh" <<< "$in")
printf '%s' "$out"
# the open PR for the session's branch ("#123 title", looked up by gh in the background, cached 10 min),
# else the jira issue in the branch or window name, else the one-line summary summary-bg.sh keeps in ~/.cache/claude-summary/<session id>
session_what() {
    local sid cwd branch key cache pr
    sid=$(jq -r '.session_id // empty' <<< "$in" 2> /dev/null)
    cwd=$(jq -r '.workspace.current_dir // .cwd // empty' <<< "$in" 2> /dev/null)
    branch=$(git -C "${cwd:-.}" symbolic-ref --short -q HEAD 2> /dev/null)
    if [ -n "$branch" ] && [[ $branch != main && $branch != master ]] && command -v gh > /dev/null; then
        key=$(printf '%s' "$(git -C "$cwd" rev-parse --show-toplevel 2> /dev/null):$branch" | md5sum | cut -c1-16)
        cache="$HOME/.cache/claude-pr/$key"
        if [ ! -f "$cache" ] || (($(date +%s) - $(stat -c %Y "$cache") > 600)); then
            mkdir -p "${cache%/*}" && touch "$cache"
            (cd "$cwd" && setsid -f bash -c 'timeout 20 gh pr view --json number,title,state -q "select(.state == \"OPEN\") | \"#\(.number) \(.title)\"" > "$1.tmp" 2> /dev/null; mv -f "$1.tmp" "$1"' _ "$cache" < /dev/null > /dev/null 2>&1)
        fi
        pr=$(head -c 200 "$cache" 2> /dev/null)
        [ -n "$pr" ] && { printf '%s' "$pr" | cut -c1-110; return; }
    fi
    # no PR: a jira key in the branch or window name ("ABC-123 subject · status"), via jira-subject.sh's cache
    local key subject status
    if [[ "$branch $(tmux display -p -t "$TMUX_PANE" '#W' 2> /dev/null)" =~ ([A-Z][A-Z0-9]+-[0-9]+) ]] && [ -x "$HOME/.tmux/jira-subject.sh" ]; then
        key=${BASH_REMATCH[1]}
        "$HOME/.tmux/jira-subject.sh" "$key" > /dev/null 2>&1   # refreshes the cache in the background when stale
        if [ -s "$HOME/.cache/tmux-jira/$key" ]; then
            IFS=$'\t' read -r subject status _ < "$HOME/.cache/tmux-jira/$key"
            # the window name is shown just before this, so skip the key when it's already there
            [[ $(tmux display -p -t "$TMUX_PANE" '#W' 2> /dev/null) == *"$key"* ]] && key=""
            printf '%s%s · %s' "${key:+$key }" "$subject" "$status" | cut -c1-110
            return
        fi
    fi
    [ -n "$sid" ] && [ -s "$HOME/.cache/claude-summary/$sid" ] && head -n1 "$HOME/.cache/claude-summary/$sid" | cut -c1-110
}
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
        printf '\033[22;1;38;5;%sm%s\033[0m' "$bg" "$(tmux display -p -t "$TMUX_PANE" '#W' 2> /dev/null)"   # bold, in the theme crimson
        # then what the session is, in white: the open PR for this branch, else the session's one-line summary
        what=$(session_what)
        [ -n "$what" ] && printf '  \033[22;38;5;255m%s\033[0m' "$what"
    fi
    exit 0
fi
[ -n "$out" ] && printf '\n'
printf '\033[38;2;208;56;45m⏻ automated shutdown will occur at %s (%d min) unless postponed · run delay-shutdown to push 1h\033[0m' "$(date -d @"$target" +%H:%M)" $(( (left + 59) / 60 ))
