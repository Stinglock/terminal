# login-routine config for this machine: ~/.config/login-routine/config.sh
# everything here is optional; without it the routine updates with apt + snap + flatpak

# REPO_ROOT="$HOME/dev"            # git repos to fetch/scan, default ~/src
# DOTFILES="$HOME/dotfiles"        # repo with a sync.sh, offered for commit + push each login
# TERMINAL="$HOME/src/terminal"   # this shared repo, synced both ways each login
# PR_ORG=""                        # pr line: blank = all your github prs

# SITES=(router=http://192.168.1.1/ nas=https://nas.local/)

# extra status board checks, one line each:
#   st_unit GROUP UNIT [LABEL]       systemd unit active
#   st_timer GROUP UNIT LABEL HOURS  timer last ran ok within HOURS
#   st_cmd GROUP LABEL CMD...        command exits 0 within 5s
box_status() {
    :
    # st_unit apps tailscaled tailscale
    # st_cmd apps "compose web" docker compose -f ~/web/compose.yml ps --status running -q
}

# extra clean steps and health checks (health: add to-do items with todo TEXT [CMD] [y|n] [kind])
# box_clean_extra() { step docker "docker prune" docker image prune -f; }
# box_health() { [ -d /var/crash ] && [ -n "$(ls /var/crash)" ] && todo "crash dumps in /var/crash"; }

# swap the update command or add steps after it
# box_update() { sudo apt-get -qq update && sudo apt-get -qq full-upgrade -y; }
# box_update_extra() { step rust "rustup" rustup update; }
