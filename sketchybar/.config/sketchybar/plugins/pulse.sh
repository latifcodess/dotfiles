#!/bin/zsh
source "$HOME/.config/sketchybar/colors.sh"
FILE="$HOME/Library/Application Support/Pulse/usage.json"

color_for() {
  if   [ "$1" -ge 80 ]; then echo $RED
  elif [ "$1" -ge 50 ]; then echo $YELLOW
  else                       echo $GREEN; fi
}
local_time() { # ISO UTC → HH:MM local
  [ -z "$1" ] || [ "$1" = "null" ] && return
  S=$(date -j -u -f "%Y-%m-%dT%H:%M:%SZ" "${1%%.*}Z" +%s 2>/dev/null) || S=$(date -j -u -f "%Y-%m-%dT%H:%M:%SZ" "$1" +%s 2>/dev/null)
  [ -n "$S" ] && date -r "$S" +%H:%M
}

sketchybar --remove '/pulse\.p\..*/' 2>/dev/null

if [ ! -f "$FILE" ] || [ "$(jq '.providers | length' "$FILE")" = "0" ]; then
  sketchybar --set pulse icon.color=$SUBTEXT label="—"
  exit 0
fi

MAX=$(jq -r '[.providers[].percent] | max | floor' "$FILE")
sketchybar --set pulse label.color=$(color_for $MAX) label="${MAX}%"

jq -r '.providers[] | "\(.id)\t\(.name)\t\(.percent | floor)\t\(.resets_at // "null")"' "$FILE" |
while IFS=$'\t' read ID PNAME PCT RESET; do
  T=$(local_time "$RESET")
  LABEL="$PNAME  ${PCT}%"
  [ -n "$T" ] && LABEL="$LABEL   ↺ $T"
  sketchybar --add item pulse.p.$ID popup.pulse \
    --set pulse.p.$ID icon=$'\uf111' icon.color=$(color_for $PCT) \
          label="$LABEL" padding_left=6 padding_right=10
done

sketchybar --add item pulse.p.zopen popup.pulse \
  --set pulse.p.zopen icon=$'\uf08e' icon.color=$BLUE label="Ouvrir Pulse" \
        padding_left=6 padding_right=10 \
        click_script="sketchybar --set pulse popup.drawing=off; open -a Pulse"
