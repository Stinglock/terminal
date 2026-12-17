# terminal

Shared terminal setup for every machine: work theme (oh-my-posh, tmux bar, palette, vivid file colours, Claude statusline), the login routine, and the Claude exit recap + tmux name sync scripts. Generic only, no work data or secrets.

## Restore / new machine
Full walkthrough (repo setup, windows side, checklist): [docs/setup-a-machine.md](docs/setup-a-machine.md).

```bash
git clone https://github.com/stinglock/terminal ~/src/terminal
~/src/terminal/install.sh            # copy the shared files into $HOME
~/src/terminal/wire.sh dev-home      # pick the profile, render its colours, hook into .bashrc / .bash_profile / .tmux.conf / claude settings
```
Then open a new ssh login. On the Windows pc: `windows\setup.ps1 -SshHost <box>`.

**Public repo guard:** this repo is public, so `.githooks/pre-push` (turned on by `install.sh`) refuses a push whose
new commits mention anything listed in `~/.config/terminal/deny-words` (one word or regex per line, matched against
each commit's author, committer, message and diff). The list lives only on each machine, chmod 600, never in here:
create it on every machine that pushes. No list means no check.

**Pull-only machines:** profiles with `TERMINAL_PUSH=0` (`work`, `dev-vps`) never push. `install.sh` sets their push
address to `no-push`, `save.sh` refuses, and the login routine (and Claude's autosave hook) put the machine's edits to
the shared files in `~/terminal-for-dev-home.patch` instead, with a one-line summary in the to-do list. Check the patch
has nothing work related, apply it on dev-home (the steps are at the top of the file), and the pull-only machine's next
login fast-forwards to it. Only the stinglock account can push to this repo.

## Files
- `install.sh`: copy `home/` over `$HOME` (anything replaced is backed up to `~/.terminal-backup/`), keep `~/.config/he-profile.sh` in step with `profiles/`, and block pushes on pull-only machines
- `wire.sh <profile>`: sets `~/.config/he-profile.sh`, installs, wires (idempotent); flags old tmux/prompt lines left in `.bash_profile`
- `save.sh "msg"`: sync + commit + push (refuses on pull-only machines)
- `pending.sh [--sync]`: pull-only machines: write the machine's unpushed edits to `~/terminal-for-dev-home.patch` and print a one-line summary
- `.claude/personality.md`: how claude talks and writes (imported at the top of each machine's `~/.claude/CLAUDE.md`; machine-only rules go below the import)
- `.claude/hooks/approval-gate.sh`: asks before anything leaves the machine (git push, github/slack/jira/notion writes). Only wired on profiles with `HE_APPROVAL_GATE=1` (work); `wire.sh` removes it elsewhere. MCP servers in `~/.config/approval-gate-skip` are never gated.
- `.claude/skills/`: generic skills (button-logic, pr-remediation). Work-only skills stay in the private dotfiles.
- `.claude/he-claude.json`: shared claude settings (spinner verbs), merged into each `settings.json`; edit them in `settings.json` on any machine and they sync back
- `sync.sh`: copy the files in `files.txt` from `$HOME` back into `home/`
- The login routine does both on every login: pulls and installs upstream changes, and pushes local edits straight away (pull-only machines list them in the dev-home patch instead).

Windows Terminal (the pc you connect from): `windows/setup.ps1 -SshHost <box>` installs SpaceMono Nerd Font, adds the "work" colour scheme and an ssh tab (as a Terminal fragment, settings.json untouched), and quiets ssh's known-hosts warning. Add `-AllProfiles` to give every tab the font + colours.

Per machine, not in here: `~/.config/login-routine/config.sh` (update command, sites, checks; start from `examples/config.sh`) and the tmux session name (`wire.sh` arg). Shared: tmux (`.tmux/he.conf`), login + tmux attach (`.config/he-login.sh`), claude wrapper (`.config/he-claude.sh`).
