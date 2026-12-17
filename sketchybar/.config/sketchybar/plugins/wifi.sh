#!/bin/zsh
# Icône Wi-Fi de la barre (le menu est rempli par wifi_live.sh).
source "$HOME/.config/sketchybar/colors.sh"
POWER=$(networksetup -getairportpower en0 | awk '{print $NF}')
if   [ "$POWER" != "On" ];               then sketchybar --set wifi icon=$'\U000f05aa' icon.color=$SUBTEXT
elif [ -z "$(ipconfig getifaddr en0)" ]; then sketchybar --set wifi icon=$'\U000f05aa' icon.color=$RED
else                                          sketchybar --set wifi icon=$'\uf1eb' icon.color=$BLUE; fi
