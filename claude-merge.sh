#!/usr/bin/env bash
# shared claude settings (home/.claude/he-claude.json) <-> this machine's ~/.claude/settings.json, both ways
#   spinnerVerbs.verbs: a 3-way merge. a verb added on either side is kept, a verb removed on either
#     side is dropped, judged against the remote's list as of the last merge here
#     (~/.local/state/terminal/he-claude-base.json). order: the shared list, then this machine's additions
#   every other key in he-claude.json: the shared value wins
#   hooksAdd: hooks every machine gets (same shape as settings.json "hooks"). each one is added to this
#     machine's hooks when no hook there runs the same command; the machine's own hooks are left alone.
#     taking one out of hooksAdd doesn't remove it from machines that already have it
# writes the result to settings.json and to he-claude.json (so this machine's edits get pushed), and
# the shared list it merged as the next base. install.sh, sync.sh and the login routine call it.
set -euo pipefail
cd "$(dirname "$0")"
shared=home/.claude/he-claude.json
s="$HOME/.claude/settings.json"
base="$HOME/.local/state/terminal/he-claude-base.json"
# shellcheck source=/dev/null
[ -f "$HOME/.config/he-profile.sh" ] && . "$HOME/.config/he-profile.sh"   # HE_CLAUDE=0 boxes (the vps) skip this
[ -f "$shared" ] && command -v jq > /dev/null && [ "${HE_CLAUDE:-1}" != 0 ] || exit 0
mkdir -p "$(dirname "$base")" "$HOME/.claude"
[ -s "$s" ] || echo '{}' > "$s"
[ -s "$base" ] || echo '{}' > "$base"   # first run: no base, so nothing counts as removed: shared + local, merged
tmp=$(mktemp)
trap 'rm -f "$tmp" "$tmp.s" "$tmp.u" "$tmp.b"' EXIT

jq -n --slurpfile b "$base" --slurpfile l "$s" --slurpfile u "$shared" '
  def has($a; $v): any($a[]; . == $v);
  def dedupe: reduce .[] as $x ([]; if has(.; $x) then . else . + [$x] end);
  ($b[0].spinnerVerbs.verbs // []) as $B | ($l[0].spinnerVerbs.verbs // []) as $L | ($u[0].spinnerVerbs.verbs // []) as $U
  | ( [$U[] | select(has($B; .) and (has($L; .) | not) | not)]      # shared list, minus what this machine removed
    + [$L[] | select((has($U; .) | not) and (has($B; .) | not))]    # plus what this machine added
    | dedupe) as $R
  | { settings: ($l[0] * ($u[0] | del(.spinnerVerbs.verbs) | del(.hooksAdd))
        | if $u[0].spinnerVerbs then .spinnerVerbs.verbs = $R else . end
        | reduce (($u[0].hooksAdd // {}) | to_entries[]) as $e (.;
            reduce $e.value[] as $g (.; .hooks[$e.key] = ((.hooks[$e.key] // []) as $h
              | if any($h[].hooks[]?; .command == $g.hooks[0].command) then $h else $h + [$g] end)))),
      shared: ($u[0] | if .spinnerVerbs then .spinnerVerbs.verbs = $R else . end) }
' > "$tmp"

jq '.settings' "$tmp" > "$tmp.s"
jq '.shared' "$tmp" > "$tmp.u"
# next base: the list as the remote has it (a local addition that hasnt been pushed yet must not look
# like a remote removal next time), or the file just merged when there is no remote
git show "@{u}:$shared" > "$tmp.b" 2> /dev/null && jq -e . "$tmp.b" > /dev/null 2>&1 && cp "$tmp.b" "$base" || cp "$shared" "$base"
if ! cmp -s <(jq -S . "$s") <(jq -S . "$tmp.s"); then
    cp -p "$s" "$s.bak-merge" && cp "$tmp.s" "$s"
    echo "updated ~/.claude/settings.json (shared claude settings: $(jq -r 'keys | join(", ")' "$shared"))"
fi
cmp -s <(jq -S . "$shared") <(jq -S . "$tmp.u") || cp "$tmp.u" "$shared"
exit 0
