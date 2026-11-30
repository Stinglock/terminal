#!/usr/bin/env bash
# sync from $HOME, commit everything, push (if there's a remote). usage: ./save.sh "message"
set -euo pipefail
cd "$(dirname "$0")"
./sync.sh > /dev/null
git add -A
git diff --cached --quiet || git commit -qm "${1:-sync $(date +%F)}"
if git rev-parse --abbrev-ref '@{u}' > /dev/null 2>&1; then GIT_TERMINAL_PROMPT=0 timeout 60 git push -q; fi
git log --oneline -1
