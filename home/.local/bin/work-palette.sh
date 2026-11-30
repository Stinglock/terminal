#!/usr/bin/env bash
# remap the terminal's colours to work-theme (#21): dark teal bg, white text, red/green kept for diffs
pal=(
  1 '#ed5316'  9 '#ed5316'
  2 '#a5d6a7' 10 '#a5d6a7'
  3 '#ffffff' 11 '#ffffff'
  4 '#ffffff' 12 '#ffffff'
  5 '#ffffff' 13 '#ffffff'
  6 '#ffffff' 14 '#ffffff'
  7 '#ffffff' 15 '#ffffff'
  8 '#66999e'
  24 '#06454e' 37 '#04838c'
)
seq='\e]10;#ffffff\a\e]11;#06454e\a\e]12;#ed5316\a'
for ((i = 0; i < ${#pal[@]}; i += 2)); do seq+="\e]4;${pal[i]};${pal[i+1]}\a"; done
if [ -n "$TMUX" ]; then
    printf "\ePtmux;$(printf "$seq" | sed 's/\x1b/\x1b\x1b/g')\e\\"
else
    printf "$seq"
fi
