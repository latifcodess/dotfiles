#!/bin/zsh
# Ouvre ou ferme le menu de l'élément $1 ; ouvert, il se ferme au clic en dehors.
DIR="${0:A:h}"
sketchybar --set "$1" popup.drawing=toggle
INFO=$(sketchybar --query "$1")
[ "$(jq -r '.popup.drawing' <<< "$INFO")" = "on" ] || exit 0
RECTS=($(jq -r '.bounding_rects[] | (.origin + .size)[]' <<< "$INFO"))
"$DIR/popup_watch" "$(command -v sketchybar)" "$1" $RECTS >/dev/null 2>&1 &!
