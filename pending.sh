#!/usr/bin/env bash
# pull-only machines (TERMINAL_PUSH=0 in the profile: work, dev-vps) never push this repo. this writes what the
# machine changed in the shared files to ~/terminal-for-dev-home.patch, to bring over by hand, and prints a
# one-line summary ("he.conf +1 -0, login-routine +3 -1"). nothing changed: removes the patch, prints nothing.
# usage: ./pending.sh [--sync]   (--sync first copies $HOME's shared files into the repo, as sync.sh does)
set -euo pipefail
cd "$(dirname "$0")"
out="$HOME/terminal-for-dev-home.patch"
[ "${1:-}" = --sync ] && ./sync.sh > /dev/null
# what this machine changed: its own commits + edits since it last matched github, never github's newer changes
base=$(git merge-base HEAD '@{u}' 2> /dev/null) || base=HEAD
if git diff --quiet "$base" -- home/; then
    rm -f "$out"
    exit 0
fi
{
    echo "# terminal changes made on a pull-only machine, never pushed from it."
    echo "# check theres nothing work related in here, then paste this whole file to claude on dev-home,"
    echo "# or copy it there as ~/terminal-for-dev-home.patch and run:"
    echo "#   cd ~/src/terminal && ./save.sh \"dev-home edits\""
    echo "#   git apply ~/terminal-for-dev-home.patch && ./install.sh"
    echo "#   ./save.sh \"what changed\""
    echo
    git diff "$base" -- home/
} > "$out.tmp"
mv "$out.tmp" "$out"
git diff --numstat "$base" -- home/ | awk '{n = split($3, p, "/"); printf "%s%s +%s -%s", (NR > 1 ? ", " : ""), p[n], $1, $2} END {print ""}'
