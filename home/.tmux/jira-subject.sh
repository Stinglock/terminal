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
        pr=$(gh api graphql -f q="$key in:title type:pr involves:@me" -f query='query($q:String!){search(query:$q,type:ISSUE,first:10){nodes{...on PullRequest{number state isDraft reviewDecision}}}}' 2> /dev/null |
            jq -r '[.data.search.nodes[] | select(.number)] | (map(select(.state=="OPEN")) + map(select(.state!="OPEN"))) | first // empty |
                [.number, (if .state=="MERGED" then "merged" elif .state=="CLOSED" then "closed" elif .isDraft then "draft" elif .reviewDecision=="APPROVED" then "approved" elif .reviewDecision=="CHANGES_REQUESTED" then "changes" else "review" end)] | @tsv')
        if [ -n "$out" ]; then printf '%s\n' "$pr" > "$cache.pr"; fi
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
prpill=''
if [[ -s $cache.pr ]]; then
    IFS=$'\t' read -r prn prs < "$cache.pr"
    case $prs in
        approved) pc='#3fb96b' pf='#06252a' ;;
        changes) pc='#ed5316' pf='#ffffff' ;;
        review) pc='#3d8fe0' pf='#ffffff' ;;
        merged) pc='#8957e5' pf='#ffffff' ;;
        closed) pc='#c22809' pf='#ffffff' ;;
        *) pc='#9aa0a8' pf='#06252a' ;;
    esac
    prpill=$(printf '#[bg=%s,fg=%s,bold] ##%s %s #[bg=%s,fg=#ffffff,nobold] ' "$pc" "$pf" "${prn//#/##}" "$prs" "$bg")
fi
printf '#[nobold,fg=#ffe9a8]· %s #[bg=%s,fg=%s,bold] %s #[bg=%s,fg=#ffffff,nobold] %s' "${subject//#/##}" "$c" "$fg" "$status" "$bg" "$prpill"
