#!/bin/zsh
# Clic sur la météo : ouvre ou ferme le panneau. Il est déjà rempli depuis le cache ;
# à l'ouverture, weather.sh ne contacte wttr.in que si les données ont plus de 15 min.
DIR="${0:A:h}"
if [ "$(sketchybar --query weather | jq -r .popup.drawing)" != "on" ]; then
  sketchybar --set weather.actualiser label="" --trigger weather_open
fi
"$DIR/popup.sh" weather
