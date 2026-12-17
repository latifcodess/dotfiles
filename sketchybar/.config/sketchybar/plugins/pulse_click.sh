#!/bin/zsh
RECT=$(sketchybar --query pulse | jq '.bounding_rects | to_entries[0].value')
X=$(echo "$RECT" | jq '.origin[0] + .size[0] / 2 | floor')
Y=$(echo "$RECT" | jq '.origin[1] + .size[1] + 6 | floor')
open "pulse://show?x=$X&y=$Y"
