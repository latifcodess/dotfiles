#!/bin/zsh
source "$HOME/.config/sketchybar/colors.sh"
if [ "$SELECTED" = "true" ]; then
  sketchybar --set $NAME background.drawing=on background.color=$BLUE \
             background.height=22 background.corner_radius=7 icon.color=$ON_ACCENT
else
  sketchybar --set $NAME background.drawing=off icon.color=$SUBTEXT
fi
