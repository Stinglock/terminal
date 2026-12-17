#!/usr/bin/env bash
# home -> repo: copy the files in files.txt from $HOME into home/ (themed files mapped back to the canonical colours)
set -euo pipefail
cd "$(dirname "$0")"
. lib/theme.sh
prof="$HOME/.config/he-profile.sh"
rev=""
[ -f "$prof" ] && rev=$(theme_sed "$prof" rev)
while read -r p; do
    [[ -z $p || $p == \#* ]] && continue
    [ -e "$HOME/$p" ] || continue
    mkdir -p "home/$(dirname "$p")"
    if [ -n "$rev" ] && grep -qxF "$p" themed.txt; then
        sed -E "$rev" "$HOME/$p" > "home/$p.tmp" && chmod --reference="$HOME/$p" "home/$p.tmp" && mv "home/$p.tmp" "home/$p"
    else
        cp -p "$HOME/$p" "home/$p"
    fi
done < files.txt
# shared claude settings (spinner verbs etc): this machine's edits merged into he-claude.json
./claude-merge.sh > /dev/null
