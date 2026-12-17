#!/bin/zsh
# Affiche seulement les bureaux qui ont des fenêtres, plus le bureau actif
yabai -m query --spaces 2>/dev/null \
  | jq -r '.[] | "\(.index) \(."has-focus") \(.windows | length)"' \
  | while read IDX FOCUS COUNT; do
      [ "$IDX" -gt 9 ] && continue
      if [ "$FOCUS" = "true" ] || [ "$COUNT" -gt 0 ]; then
        sketchybar --set space.$IDX drawing=on
      else
        sketchybar --set space.$IDX drawing=off
      fi
    done
