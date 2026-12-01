# Set up a machine (home pc, vps or a rebuild)

Do these on the home pc with the stinglock `gh` login. Read before changing files, back up anything you replace (`*.bak-he`).

The repo already exists (`Stinglock/terminal`: public, main protected, only the stinglock account can push). Part 1 only matters if you ever rebuild it from scratch.

<details><summary>Part 1 (done 2026-11-30)</summary>

Create + lock down the repo
```bash
gh repo create stinglock/terminal --public --description "shared terminal setup: theme, login routine, tmux"
gh repo edit stinglock/terminal --enable-issues=false --enable-wiki=false --enable-projects=false --enable-discussions=false
# block force pushes + deleting main
gh api -X POST repos/stinglock/terminal/rulesets --input - <<'JSON'
{"name":"protect main","target":"branch","enforcement":"active",
 "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
 "rules":[{"type":"deletion"},{"type":"non_fast_forward"}]}
JSON
# only collaborators can open PRs / comment (renew every 6 months)
gh api -X PUT repos/stinglock/terminal/interaction-limits -f limit=collaborators_only -f expiry=six_months
```
Don't add the work account as a collaborator. It had push access until 2026-12-01; the work dev box is pull-only now (`profiles/work.sh`) and its edits reach the repo through dev-home.

</details>

## Set up the machine
```bash
git clone https://github.com/stinglock/terminal ~/src/terminal
~/src/terminal/install.sh
~/src/terminal/wire.sh dev-home
```
- `wire.sh dev-home` picks the home profile: crimson colours, tmux session `dev-home`, apt + snap + flatpak updates. On a VPS use `wire.sh dev-vps` instead (amber, `dev-vps`, apt only). It hooks the shared files into `.bashrc`, `.bash_profile`, `.tmux.conf` and `~/.claude/settings.json`. If it flags old tmux, prompt or login-routine lines in `.bash_profile` (from earlier handoffs), remove those. `he-login.sh` now does all of it.
- Replace any older login routine. The new one is in `~/.local/bin/`. Move this box's own checks into `~/.config/login-routine/config.sh`, starting from `examples/config.sh`, and add `STANDUP_SLACK=0` so the standup never reads work Slack at home.
- On the Windows pc you connect from, in PowerShell: `.\windows\setup.ps1 -SshHost <box> -Theme crimson` (`-Theme amber` for the vps). Add `-AllProfiles` to style every tab. This installs SpaceMono Nerd Font, adds the work colour scheme and an ssh tab, and hides ssh's known-hosts warning. Then reopen Windows Terminal.
- Check: open a new ssh login. You should see the countdown, standup, glance bar, the stages, then tmux `dev-home`. `login-routine --dry-run` works too.

## How sync works after that
Every login copies the shared files from $HOME into the repo, then pulls and installs whatever changed upstream. On dev-home (the one push machine), local edits get committed and pushed straight away. Pull-only machines (the vps, the work dev box) never push: their local edits go in `~/terminal-for-dev-home.patch`, listed in the to-do, to check and apply on dev-home. Machine-specific files (`.bashrc`, `.bash_profile`, `.tmux.conf`, `config.sh`) never sync. Don't put secrets or work data in the shared files.

## Still to do at home (as of 2026-11-30)
- [ ] Open a real ssh login to dev-home. You should see the countdown, standup (from the 2nd login on), glance bar, stages, to-do, status, then tmux `dev-home`.
- [ ] On the Windows pc: `.\windows\setup.ps1 -SshHost dev-home -Theme crimson`, then reopen Windows Terminal (font + colours + tab).
- [x] dev-home Claude: switch devbox's `bootstrap.sh` to this repo (`install.sh` + `wire.sh dev-home`), and set up dev-vps with `wire.sh dev-vps` (pull-only, amber). Done 2026-11-30.
- [ ] dev-home first update day: the to-do list offers unused images built over 30 days ago (only re-pullable ones, never local builds or images ~/.claude.json runs) and lists unused volumes. Volumes default to no: check the names first, they can be caches or data.
