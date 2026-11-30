# internet-facing vps: amber on warm black, tmux session "dev-vps". apt only, no standup
HE_PROFILE=dev-vps
HE_TMUX_SESSION=dev-vps
HE_THEME_NAME=amber
THEME_BG=#15120e THEME_BAR=#332b20 THEME_ACCENT=#ff8c1a THEME_ACCENT2=#c2650a THEME_SHADE=#0e0c09
THEME_MUTED=#d6ccbd THEME_OK=#5fd75f THEME_DIM=#8f8474 THEME_FG=#f5efe6
STANDUP=0
TERMINAL_PUSH=0      # pull-only: an internet-facing box never gets push access to a repo other machines run at login
HE_TOOLS=0           # keep the box lean: no bat/fzf/vivid/lsd from the login routine
HE_CLAUDE=0          # no claude here: wire.sh skips the claude wrapper and settings
SUDO_EVERY_LOGIN=1   # the security checks (exposure, logins, tamper, lynis) need root
HE_RESURRECT=0       # no tpm/resurrect plugins (third-party code from github) on the internet-facing box
UPDATE_LABEL="apt"
box_update() {
    sudo apt-get -qq update && sudo DEBIAN_FRONTEND=noninteractive apt-get -qq -o Dpkg::Options::=--force-confold full-upgrade -y \
        && sudo apt-get -qq autoremove -y && sudo apt-get -qq clean
}
