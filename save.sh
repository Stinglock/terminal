#!/usr/bin/env bash
# sync from $HOME, commit everything, push (if there's a remote). usage: ./save.sh "message"
set -euo pipefail
cd "$(dirname "$0")"
# pull-only machines (work, dev-vps profiles) never push: pending.sh lists their edits for dev-home instead
if [ -r "$HOME/.config/he-profile.sh" ] && [ "$(. "$HOME/.config/he-profile.sh"; echo "${TERMINAL_PUSH:-1}")" = 0 ]; then
    echo "pull-only machine, nothing gets pushed from here: ./pending.sh --sync puts your edits in ~/terminal-for-dev-home.patch" >&2
    exit 1
fi
./sync.sh > /dev/null
git add -A
git diff --cached --quiet || git commit -qm "${1:-sync $(date +%F)}"
if git rev-parse --abbrev-ref '@{u}' > /dev/null 2>&1; then GIT_TERMINAL_PROMPT=0 timeout 60 git push -q; fi
git log --oneline -1
