#!/usr/bin/env bash
# repo -> home: copy home/ over $HOME in this machine's profile colours, backing up anything that differs
set -euo pipefail
cd "$(dirname "$0")"
. lib/theme.sh
# the public repo guard (.githooks/pre-push: refuses pushes that mention ~/.config/terminal/deny-words)
git config core.hooksPath .githooks 2> /dev/null || true
prof="$HOME/.config/he-profile.sh"
backup="$HOME/.terminal-backup/$(date +%Y%m%d-%H%M%S)"
# wire.sh copied this machine's profile once: bring later changes to it (pull-only, colours) in on every install
# shellcheck source=/dev/null
pname=$( [ -f "$prof" ] && . "$prof"; echo "${HE_PROFILE:-}")
if [ -n "$pname" ] && [ -f "profiles/$pname.sh" ] && ! cmp -s "profiles/$pname.sh" "$prof"; then
    mkdir -p "$backup/.config" && cp -p "$prof" "$backup/.config/he-profile.sh"
    cp "profiles/$pname.sh" "$prof" && echo "updated ~/.config/he-profile.sh"
fi
# pull-only machines (TERMINAL_PUSH=0: work, dev-vps) can't push at all: any push fails at once
# shellcheck source=/dev/null
if [ -f "$prof" ] && [ "$(. "$prof"; echo "${TERMINAL_PUSH:-1}")" = 0 ]; then
    git remote set-url --push origin no-push 2> /dev/null || true
elif [ "$(git config --get remote.origin.pushurl 2> /dev/null)" = no-push ]; then
    git config --unset remote.origin.pushurl
fi
fwd=""
[ -f "$prof" ] && fwd=$(theme_sed "$prof")
# HE_CLAUDE=0 profiles (the vps): no claude scripts, hooks, skills, wrapper or status line themes at all
no_claude=0
[ -f "$prof" ] && [ "$(. "$prof"; echo "${HE_CLAUDE:-1}")" = 0 ] && no_claude=1
claude_only() { [[ $1 == .claude/* || $1 == .config/he-claude.sh || $1 == .tmux/claude-sessions.sh || $1 == .config/oh-my-posh/claude-* ]]; }
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
cd home
find . -type f ! -path ./.claude/he-claude.json | while read -r f; do
    f=${f#./}
    if ((no_claude)) && claude_only "$f"; then
        # left over from before the profile turned claude off: remove it (backed up first)
        if [ -e "$HOME/$f" ]; then
            mkdir -p "$backup/$(dirname "$f")" && cp -p "$HOME/$f" "$backup/$f" && rm -f "$HOME/$f" && echo "removed ~/$f (no claude on this machine)"
        fi
        continue
    fi
    if [ -n "$fwd" ] && grep -qxF "$f" ../themed.txt; then sed -E "$fwd" "$f" > "$tmp"; else cp "$f" "$tmp"; fi
    cmp -s "$tmp" "$HOME/$f" && continue
    if [ -e "$HOME/$f" ]; then mkdir -p "$backup/$(dirname "$f")" && cp -p "$HOME/$f" "$backup/$f"; fi
    mkdir -p "$HOME/$(dirname "$f")"
    cp "$tmp" "$HOME/$f" && chmod --reference="$f" "$HOME/$f"
    echo "updated ~/$f"
done
((no_claude)) && [ -d "$HOME/.claude" ] && find "$HOME/.claude" -mindepth 1 -type d -empty -delete && rmdir "$HOME/.claude" 2> /dev/null
# the login routine prints its own one-line welcome, so Ubuntu's banner (motd, last login) stays quiet
[ -f "$prof" ] && [ ! -e "$HOME/.hushlogin" ] && touch "$HOME/.hushlogin" && echo "created ~/.hushlogin (the login routine's welcome line replaces the banner)"
# shared claude settings (spinner verbs etc): 3-way merge with this machine's settings.json
../claude-merge.sh
command -v oh-my-posh > /dev/null && oh-my-posh cache clear > /dev/null 2>&1 || true
[ -n "${TMUX:-}" ] && tmux source-file "$HOME/.tmux.conf" 2> /dev/null || true
