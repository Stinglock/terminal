#!/usr/bin/env bash
# jira-subject.sh KEY WIDTH BG -> "· subject [status]" for a tmux tab, read from a 10 min cache.
# needs ~/.config/tmux-jira.env (JIRA_URL, JIRA_EMAIL, JIRA_TOKEN); prints nothing without it
key=$1 width=${2:-200} bg=${3:-default}
env=~/.config/tmux-jira.env
[[ $key =~ ^[A-Z][A-Z0-9]+-[0-9]+$ && -r $env ]] || exit 0
dir=~/.cache/tmux-jira cache=~/.cache/tmux-jira/$key
mkdir -p "$dir"
if [[ ! -e $cache || -n $(find "$cache" -mmin +10) ]] && mkdir "$cache.lock" 2> /dev/null; then
    (
        . "$env"
        out=$(curl -sf --max-time 10 -u "$JIRA_EMAIL:$JIRA_TOKEN" "$JIRA_URL/rest/api/3/issue/$key?fields=summary,status" |
            jq -r '[.fields.summary, .fields.status.name, .fields.status.statusCategory.key] | @tsv')
        if [ -n "$out" ]; then printf '%s\n' "$out" > "$cache.tmp" && mv "$cache.tmp" "$cache"; else touch "$cache"; fi
        rmdir "$cache.lock"
    ) > /dev/null 2>&1 &
fi
[[ -s $cache ]] || exit 0
IFS=$'\t' read -r subject status cat < "$cache"
max=$((width / 4)); ((max > 50)) && max=50
((${#subject} > max)) && subject="${subject:0:max-1}…"
fg='#06252a'
case "${status,,}" in
    *review*) c='#3d8fe0' fg='#ffffff' ;;
    *) case $cat in done) c='#3fb96b' ;; indeterminate) c='#e0a526' ;; *) c='#9aa0a8' ;; esac ;;
esac
printf '#[nobold,fg=#ffe9a8]· %s #[bg=%s,fg=%s,bold] %s #[bg=%s,fg=#ffffff,nobold] ' "${subject//#/##}" "$c" "$fg" "$status" "$bg"
