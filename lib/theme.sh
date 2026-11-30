# theme rendering: the work colours in the shared files are canonical; other profiles swap them
#   theme_sed PROFILE_FILE        sed -E script, canonical -> profile colours
#   theme_sed PROFILE_FILE rev    sed -E script, profile -> canonical (used when syncing back)
THEME_TOKENS=(BG BAR ACCENT ACCENT2 SHADE MUTED OK DIM FG)
THEME_CANON=(06454e 04838c ed5316 c22809 04363d c8d6d8 a5d6a7 66999e ffffff)
rgb() { printf '%d;%d;%d' "0x${1:0:2}" "0x${1:2:2}" "0x${1:4:2}"; }
theme_sed() {
    local i from to v
    (
        # shellcheck source=/dev/null
        . "$1"
        for i in "${!THEME_TOKENS[@]}"; do
            v="THEME_${THEME_TOKENS[$i]}"
            from=${THEME_CANON[$i]} to=${!v#\#}
            to=${to,,}
            [ "$from" = "$to" ] && continue
            [ "${2:-}" = rev ] && { local t=$from; from=$to; to=$t; }
            printf 's/#%s/#%s/Ig\n' "$from" "$to"
            printf 's/(^|[^0-9])%s([^0-9]|$)/\\1%s\\2/g\n' "$(rgb "$from")" "$(rgb "$to")"
        done
    )
}
