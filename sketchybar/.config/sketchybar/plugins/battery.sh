#!/bin/zsh
source "$HOME/.config/sketchybar/colors.sh"
BATT=$(pmset -g batt)
PCT=$(echo "$BATT" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')
[ -z "$PCT" ] && exit 0
if   [ "$PCT" -ge 80 ]; then ICON=$'\uf240'; COLOR=$GREEN
elif [ "$PCT" -ge 60 ]; then ICON=$'\uf241'; COLOR=$GREEN
elif [ "$PCT" -ge 40 ]; then ICON=$'\uf242'; COLOR=$YELLOW
elif [ "$PCT" -ge 20 ]; then ICON=$'\uf243'; COLOR=$YELLOW
else                         ICON=$'\uf244'; COLOR=$RED; fi
echo "$BATT" | grep -q 'AC Power' && ICON=$'\uf0e7'
sketchybar --set $NAME icon="$ICON" icon.color=$COLOR label="${PCT}%"
