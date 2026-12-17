#!/bin/zsh
# Clic sur l'icône Wi-Fi : ouvre ou ferme le panneau, mesures en direct tant qu'il est ouvert.
DIR="${0:A:h}"
if [ "$(sketchybar --query wifi | jq -r .popup.drawing)" != "on" ]; then
  sketchybar --set '/wifi\.net\..*/' drawing=off --set wifi.reseaux label=$'\uf105'
  [ "$(sketchybar --query wifi.test | jq -r .label.value)" = "iPhone : recliquer" ] && sketchybar --set wifi.test label=""
  "$DIR/wifi_live.sh" etat   # bon contenu dès l'ouverture
fi
"$DIR/popup.sh" wifi
[ "$(sketchybar --query wifi | jq -r .popup.drawing)" = "on" ] && "$DIR/wifi_live.sh" >/dev/null 2>&1 &!
