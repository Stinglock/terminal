#!/bin/bash
MODE="omp"
BASE_CMD="$(command -v oh-my-posh || echo "$HOME/.local/bin/oh-my-posh") claude --config $HOME/.config/oh-my-posh/claude-work-theme.omp.json"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/claude-rate-limits.json"
ESC=$'\033'

DEFS='
def left: (. - now | floor) as $s
  | if $s >= 86400 then "\($s / 86400 | floor)d \($s % 86400 / 3600 | floor)h"
    elif $s >= 3600 then "\($s / 3600 | floor)h \($s % 3600 / 60 | floor)m"
    else "\($s / 60 | floor)m" end;
def colour($pace): if $pace >= 120 then "#d0382d" elif $pace >= 85 then "#ffc043" else "#4caf50" end;
def win($w):
  if (.used_percentage | type) != "number" then empty
  else (.used_percentage | round) as $p
    | if (.resets_at | type) != "number" then {pct: "\($p)%", left: "", colour: colour($p), hot: ($p >= 90)}
      elif .resets_at <= now then {pct: "reset", left: "", colour: "", hot: false}
      else ($w - (.resets_at - now)) as $e
        | {pct: "\($p)%", left: (.resets_at | left), colour: colour(if $e < $w / 20 then $p else $p * $w / $e end), hot: ($p >= 90)}
      end
  end;
def wins: [(.five_hour // {} | [win(18000)][0]), (.seven_day // {} | [win(604800)][0])];
def part: .pct + (if .left != "" then " · " + .left else "" end);
def plain: [wins[] | select(.) | part] | join("  │  ");
def rgb: {"#d0382d": "208;56;45", "#ffc043": "255;192;67", "#4caf50": "76;175;80"}[.];
def ansi($e): [wins[] | select(.) | if .colour == "" then part
  else "\($e)[38;2;\(.colour | rgb)m\(.pct)\($e)[0m" + (if .left != "" then " · \($e)[38;2;\(.colour | rgb)m\(.left)\($e)[0m" else "" end) end]
  | join("  │  ");
def envs: wins as $w | ["5H", "7D"] | to_entries[] | select($w[.key]) | .value as $k | $w[.key]
  | "export CLAUDE_\($k)_PCT=\(.pct | @sh) CLAUDE_\($k)_LEFT=\(.left | @sh) CLAUDE_\($k)_COLOR=\(.colour | @sh) CLAUDE_\($k)_HOT=\(if .hot then "1" else "" end | @sh)";
'

if [ "${1:-}" = "--cached" ]; then
    [ -s "$CACHE" ] || exit 0
    jq -r "$DEFS"' (.saved_at | strflocaltime("%H:%M")) as $t | .rate_limits | plain | select(. != "") | "Usage: \(.) (as of \($t))"' "$CACHE" 2>/dev/null
    exit 0
fi

INPUT="$(cat)"
RL="$(printf '%s' "$INPUT" | jq -c '.rate_limits // empty | select(type == "object")' 2>/dev/null)"
if [ -n "$RL" ]; then
    mkdir -p "$(dirname "$CACHE")"
    TMP="$(mktemp "$CACHE.XXXXXX")" && printf '%s' "$RL" | jq -c '{saved_at: now, rate_limits: .}' > "$TMP" && mv "$TMP" "$CACHE"
fi

case "$MODE" in
    omp)
        [ -n "$RL" ] && eval "$(printf '%s' "$RL" | jq -r "$DEFS"' envs' 2>/dev/null)"
        eval "$(printf '%s' "$INPUT" | jq -r '
            (.effort.level // "") as $e
            | (.context_window.used_percentage // null) as $u
            | ((.model.display_name // "") | ascii_downcase) as $m
            | "export CLAUDE_SL_EFFORT=\($e | @sh)",
              # cool for light, hot for heavy: effort low blue, medium green, high yellow, xhigh orange, max red; model haiku blue, sonnet green, opus orange, fable red
              "export CLAUDE_SL_EFFORT_COLOR=\({"low": "#8fdcff", "medium": "#9eeaa0", "high": "#ffd35c", "xhigh": "#ffa04d", "max": "#ff5b5b"}[$e] // "#ffffff" | @sh)",
              "export CLAUDE_SL_MODEL_COLOR=\(if ($m | test("haiku")) then "#8fdcff" elif ($m | test("sonnet")) then "#9eeaa0" elif ($m | test("opus")) then "#ffa04d" elif ($m | test("fable")) then "#ff5b5b" else "#ffffff" end | @sh)",
              (if $u == null then empty else ($u | round) as $p | ($p / 20 | floor | if . > 5 then 5 else . end) as $f
                | "export CLAUDE_SL_CTX_COLOR=\(if $p >= 80 then "#d0382d" elif $p >= 50 then "#ffc043" else "#4caf50" end | @sh) CLAUDE_SL_CTX_PCT=\("\($p)%" | @sh) CLAUDE_SL_CTX_HOT=\(if $p >= 90 then "1" else "" end | @sh) CLAUDE_SL_CTX_BAR=\(([range($f)] | map("▰") | join("")) + ([range(5 - $f)] | map("▱") | join("")) | @sh)" end)
        ' 2>/dev/null)"
        J="$(printf '%s' "$INPUT" | jq -c 'if (.context_window | type) == "object" then .context_window |= with_entries(if (.value | type) == "number" then .value |= round else . end) else . end' 2>/dev/null)"
        # inside tmux the info bar shows claude (model, context, limits) for this pane: hand it over and stay blank here
        if [ -n "${TMUX_PANE:-}" ] && [ "${HE_CLAUDE_BAR:-1}" = 1 ]; then
            d="${XDG_CACHE_HOME:-$HOME/.cache}/claude-bar"
            mkdir -p "$d"
            { printf '%s' "$INPUT" | jq -r '.workspace.current_dir // .cwd // ""'
              printf '%s' "$J" | ${BASE_CMD%-theme.omp.json}-bar.omp.json | tr -d '\n'; echo; } > "$d/${TMUX_PANE#%}.tmp" \
                && mv "$d/${TMUX_PANE#%}.tmp" "$d/${TMUX_PANE#%}"
            tmux refresh-client -S 2> /dev/null || true
            exit 0
        fi
        L="$(printf '%s' "$J" | $BASE_CMD)"
        R="$(printf '%s' "$J" | ${BASE_CMD%.omp.json}-right.omp.json)"
        W="$(tmux display -p -t "$TMUX_PANE" '#{pane_width}' 2>/dev/null)"
        vis() { printf '%s' "$1" | sed 's/\x1b\[[0-9;]*m//g; s/\xe2\x80\x8b//g' | wc -m; }
        pad=$(( ${W:-${COLUMNS:-120}} - 4 - $(vis "$L") - $(vis "$R") ))
        (( pad < 1 )) && pad=1
        printf '%s%*s%s' "$L" "$pad" "" "$R"
        ;;
    cmd)
        BASE="$(printf '%s' "$INPUT" | $BASE_CMD)"
        USAGE="$([ -n "$RL" ] && printf '%s' "$RL" | jq -r --arg e "$ESC" "$DEFS"' ansi($e)' 2>/dev/null)"
        printf '%s' "$BASE"
        [ -n "$USAGE" ] && printf '\n%s' "$USAGE"
        ;;
    *)
        [ -n "$RL" ] && printf '%s' "$RL" | jq -r --arg e "$ESC" "$DEFS"' ansi($e)' 2>/dev/null
        ;;
esac
