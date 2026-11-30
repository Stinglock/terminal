#!/usr/bin/env bash
# set this machine's profile and hook the shared files in (idempotent, safe to re-run)
# usage: ./wire.sh work|dev-home|dev-vps      (profiles/*.sh: colours, tmux session, update defaults)
#   ~/.bashrc       colours, shell extras, claude wrapper
#   ~/.bash_profile tmux session name + shared login (agent socket, prompt, login routine, tmux attach)
#   ~/.tmux.conf    shared tmux setup (+ tpm plugin manager)
#   ~/.claude/settings.json  approval gate (profiles with HE_APPROVAL_GATE=1 only), statusline, dark-ansi, exit-recap (+ background haiku summary) + tmux name-sync hooks
set -euo pipefail
cd "$(dirname "$0")"
profile="${1:-}"
if [ ! -f "profiles/$profile.sh" ]; then
    echo "usage: $0 <profile>   profiles: $(cd profiles && ls *.sh | sed 's/\.sh$//' | paste -sd' ')"; exit 1
fi
mkdir -p ~/.config
cp "profiles/$profile.sh" ~/.config/he-profile.sh
# shellcheck source=/dev/null
. ~/.config/he-profile.sh
session=$HE_TMUX_SESSION
echo "  profile $profile: $HE_THEME_NAME colours, tmux session $session"
./install.sh
add() { # FILE LINE...: append each line unless it's already there
    local f=$1 l
    shift
    touch "$f"
    for l in "$@"; do
        grep -qxF "$l" "$f" && continue
        [ -e "$f.bak-wire" ] || cp "$f" "$f.bak-wire"
        printf '%s\n' "$l" >> "$f"
        echo "  + ${f/#$HOME/~}: $l"
    done
}

add ~/.bashrc \
    '[ -r ~/.config/work-colors.sh ] && . ~/.config/work-colors.sh' \
    '[ -r ~/.config/he-shell.sh ] && . ~/.config/he-shell.sh'
[ "${HE_CLAUDE:-1}" = 0 ] || add ~/.bashrc '[ -r ~/.config/he-claude.sh ] && . ~/.config/he-claude.sh'

# a new ~/.bash_profile hides ~/.profile from bash, so chain to it (it sources ~/.bashrc on ubuntu)
if ! grep -qE 'bashrc|\.profile' ~/.bash_profile 2> /dev/null; then
    if [ -r ~/.profile ]; then add ~/.bash_profile '[[ -r ~/.profile ]] && . ~/.profile'; else add ~/.bash_profile '[[ -r ~/.bashrc ]] && . ~/.bashrc'; fi
fi
sed -i '/^export HE_TMUX_SESSION=/d' ~/.bash_profile   # comes from ~/.config/he-profile.sh now
add ~/.bash_profile '[ -r ~/.config/he-login.sh ] && . ~/.config/he-login.sh'
if grep -nE 'tmux (new-session|attach)|oh-my-posh init|login-routine"' ~/.bash_profile | grep -v he-login; then
    echo "  ! ~/.bash_profile still has its own tmux/prompt/login-routine lines (above): remove them, he-login.sh does all of that"
fi

add ~/.tmux.conf 'source-file ~/.tmux/he.conf'
if [ "${HE_RESURRECT:-1}" = 0 ]; then
    touch ~/.config/he-no-resurrect   # he.conf skips tpm + resurrect/continuum
else
    rm -f ~/.config/he-no-resurrect
fi
if [ "${HE_RESURRECT:-1}" != 0 ] && [ ! -d ~/.tmux/plugins/tpm ]; then
    git clone -q https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm && echo "  + tpm (in tmux press prefix + I once to install resurrect/continuum)"
fi

# shared claude personality, imported at the top of this machine's CLAUDE.md (machine-only rules stay below it)
if [ "${HE_CLAUDE:-1}" != 0 ] && ! grep -qF '@~/.claude/personality.md' ~/.claude/CLAUDE.md 2> /dev/null; then
    mkdir -p ~/.claude && touch ~/.claude/CLAUDE.md && cp ~/.claude/CLAUDE.md ~/.claude/CLAUDE.md.bak-wire
    { printf '@~/.claude/personality.md\n\n'; cat ~/.claude/CLAUDE.md.bak-wire; } > ~/.claude/CLAUDE.md
    echo "  + ~/.claude/CLAUDE.md: imports the shared personality"
fi

if [ "${HE_CLAUDE:-1}" != 0 ] && command -v jq > /dev/null; then
    s=~/.claude/settings.json
    mkdir -p ~/.claude && [ -s "$s" ] || echo '{}' > "$s"
    cp "$s" "$s.bak-wire"
    jq --arg bg "${HE_BG_SUMMARY:-0}" --arg gate "${HE_APPROVAL_GATE:-0}" '
      def hook($ev; $cmd; $t): .hooks[$ev] = ((.hooks[$ev] // []) as $h
        | if any($h[].hooks[]?; .command == $cmd) then $h else $h + [{hooks: [{type: "command", command: $cmd, timeout: $t}]}] end);
      .theme = "dark-ansi"
      | .statusLine = {type: "command", command: "$HOME/.claude/scripts/statusline.sh", refreshInterval: 60}
      | hook("SessionEnd"; "$HOME/.claude/scripts/session-end-record.sh"; 10)
      | .hooks.PostToolUse = ((.hooks.PostToolUse // []) as $h
          | if any($h[].hooks[]?; .command | test("terminal-autosave")) then $h
            else $h + [{matcher: "Edit|Write|MultiEdit", hooks: [{type: "command", command: "$HOME/.claude/scripts/terminal-autosave.sh", timeout: 5}]}] end)
      | .hooks.PreToolUse = ((.hooks.PreToolUse // []) as $h
          | if $gate != "1" then [$h[] | .hooks |= map(select(.command | test("approval-gate") | not)) | select(.hooks | length > 0)]
            elif any($h[].hooks[]?; .command | test("approval-gate")) then $h
            else $h + [{matcher: "Bash|mcp__.*", hooks: [{type: "command", command: "$HOME/.claude/hooks/approval-gate.sh", onFailure: "block"}]}] end)
      | if $bg == "1" then hook("Stop"; "$HOME/.claude/scripts/summary-bg.sh"; 5)
        else .hooks.Stop = [(.hooks.Stop // [])[] | .hooks |= map(select(.command | test("summary-bg") | not)) | select(.hooks | length > 0)] end
      | reduce ("UserPromptSubmit", "Stop", "SessionStart") as $e (.; hook($e; "$HOME/.claude/scripts/tmux-name-sync.sh from-claude"; 5))
    ' "$s.bak-wire" > "$s"
    cmp -s "$s" "$s.bak-wire" || echo "  + ~/.claude/settings.json: statusline, dark-ansi, recap + name-sync hooks"
fi

command -v oh-my-posh > /dev/null && oh-my-posh cache clear > /dev/null 2>&1 || true
[ -n "${TMUX:-}" ] && tmux source-file ~/.tmux.conf 2> /dev/null || true
echo "wired as $profile. open a new ssh login to see it."
