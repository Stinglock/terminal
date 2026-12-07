#!/usr/bin/env bash
# tmux info bar, left: os › k8s › ⌂ / path above the repo › [repo, red like the current window] › path inside it › branch
# right, in a claude pane: model, context, 5h, 7d from the cache its statusline writes (box stats live on the window row)
# usage: info-bar.sh PANE_PATH PANE_ID PANE_COMMAND
PATH="$HOME/.local/bin:$PATH"
dir="${1:-$HOME}" pane="${2#%}" cmd="${3:-}"
T='#04838c' B='#06454e' R='#c22809' W='#ffffff'   # bar, background, accent (current window red), text

right=""
cache="$HOME/.cache/claude-bar/$pane"
# panes restored at boot run `bash -lc "claude --resume …; exec bash -l"`, so tmux reports bash: look for a claude child too
in_claude() { [ "$cmd" = claude ] || { [ "$cmd" = bash ] && pgrep -x claude -P "$(tmux display -p -t "%$pane" '#{pane_pid}')" > /dev/null; }; }
if [ -s "$cache" ] && in_claude && [ $(($(date +%s) - $(stat -c %Y "$cache"))) -lt 900 ]; then
    { IFS= read -r cdir; IFS= read -r right; } < "$cache"
    [ -d "$cdir" ] && dir=$cdir
fi

# segments: same colour -> thin › in the background colour; colour change -> solid arrow, like the window list
out="" cur=""
seg() { # COLOUR TEXT
    if [ -z "$cur" ]; then out+="#[bg=$1,fg=$W]"
    elif [ "$cur" = "$1" ]; then out+="#[fg=$B] "$''" #[fg=$W]"
    else out+="#[bg=$1,fg=$cur]"$''"#[fg=$W]"; fi
    [ "$1" = "$R" ] && out+="#[bold] $2 #[nobold]" || out+=" $2 "
    cur=$1
}
sl=" #[fg=$B]›#[fg=$W] "   # folder divider: small text › (segments keep the full-height thin arrow)
join() { local IFS=/; local p="$*"; printf '%s' "${p//\//$sl}"; }

[ "$(id -u)" = 0 ] && seg "$T" "⚡"
case "$(. /etc/os-release 2> /dev/null; echo "$ID")" in
    ubuntu) os=$'' ;; debian) os=$'' ;; arch) os=$'' ;; fedora) os=$'' ;; alpine) os=$'' ;;
    linuxmint) os=$'' ;; raspbian) os=$'' ;; *) os=$'' ;;
esac
seg "$T" "$os"
kctx=$(sed -n 's/^current-context: *//p' "${KUBECONFIG:-$HOME/.kube/config}" 2> /dev/null | tr -d '"')
[ -n "$kctx" ] && seg "$T" $'\U000f10fe'" ${kctx##*/}"

# path: split at the repo root when inside a git repo
home=$''
rel() { case "$1" in "$HOME") echo "" ;; "$HOME"/*) echo "${1#"$HOME"/}" ;; *) echo "${1#/}" ;; esac; }
lead() { case "$1" in "$HOME"|"$HOME"/*) printf '%s' "$home" ;; *) printf '/' ;; esac; }
top=$(git -C "$dir" rev-parse --show-toplevel 2> /dev/null)
if [ -n "$top" ]; then
    above=$(rel "$(dirname "$top")")
    seg "$T" "$(lead "$top")${above:+$sl$(join ${above//\// })}"
    seg "$R" $''" $(basename "$top")"
    below=${dir#"$top"}; below=${below#/}
    [ -n "$below" ] && seg "$T" "$(join ${below//\// })"
    st=$(git --no-optional-locks -C "$dir" status --porcelain=v2 --branch --show-stash 2> /dev/null)
    head=$(sed -n 's/^# branch.head //p' <<< "$st")
    [ "$head" = "(detached)" ] && head=$(sed -n 's/^# branch.oid //p' <<< "$st" | cut -c1-7)
    staged=$(grep -cE '^[12u] [^.]' <<< "$st") working=$(grep -cE '^([12u] .[^.]|\? )' <<< "$st")
    stash=$(sed -n 's/^# stash //p' <<< "$st")
    g=$''" $head"
    ((staged)) && g+="  "$''" $staged"
    ((staged && working)) && g+=" |"
    ((working)) && g+="  "$''" $working"
    ((${stash:-0})) && g+="  "$''" $stash"
    seg "$T" "$g"
else
    r=$(rel "$dir")
    seg "$T" "$(lead "$dir")${r:+$sl$(join ${r//\// })}"
fi
out+="#[bg=$B,fg=$cur]"$''"#[fg=$W]"

conv() {
    perl -pe 's/#/##/g;
        s/\e\[48;2;(\d+);(\d+);(\d+)m/sprintf("#[bg=#%02x%02x%02x]",$1,$2,$3)/ge;
        s/\e\[38;2;(\d+);(\d+);(\d+)m/sprintf("#[fg=#%02x%02x%02x]",$1,$2,$3)/ge;
        s/\e\[(0|49)?m/#[bg=#06454e,fg=#ffffff]/g; s/\e\[39m/#[fg=#ffffff]/g; s/\e\[[0-9;]*[A-Za-z]//g; s/\x{200b}//g'
}
printf "  %s#[align=right]%s " "$out" "$(printf '%s' "$right" | conv)"
