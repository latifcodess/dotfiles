#!/bin/zsh
source "$HOME/.config/sketchybar/colors.sh"
VOL=${INFO:-$(osascript -e 'output volume of (get volume settings)')}
if   [ "$VOL" -ge 50 ]; then ICON=$'\uf028'
elif [ "$VOL" -gt 0 ];  then ICON=$'\uf027'
else                         ICON=$'\uf026'; fi
sketchybar --set $NAME icon="$ICON" icon.color=$YELLOW label="${VOL}%"
