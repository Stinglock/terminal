# work theme: colours only (sourced from ~/.bashrc). no aliases or behaviour here.
[ -n "$TMUX" ] && export COLORTERM=truecolor   # tmux strips it; claude/apps need it for 24-bit colour
command -v vivid >/dev/null && export LS_COLORS="$(vivid generate standard)"
export BAT_THEME="Dracula"
export GREP_COLORS='mt=01;38;2;255;192;67:fn=38;2;187;154;247:ln=38;2;158;206;106:se=38;2;138;168;171'
export JQ_COLORS='0;38;5;245:0;38;5;210:0;38;5;150:0;38;5;215:0;38;5;222:1;38;5;255:1;38;5;255'
export FZF_DEFAULT_OPTS="--height=50% --layout=reverse --border=rounded --info=inline \
--color=bg:-1,bg+:#04838c,fg:#ffffff,fg+:#ffffff,hl:#ffc043,hl+:#ffc043,info:#7dcfff,prompt:#ed5316,pointer:#ed5316,marker:#9ece6a,spinner:#bb9af7,header:#73daca,border:#04838c,gutter:-1"
