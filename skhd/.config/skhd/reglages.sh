#!/bin/zsh
# ⌥S : ouvre les Réglages Système sur le bureau actuel.
# S'ils sont déjà ouverts sur un autre bureau, on les ferme puis on les
# rouvre : macOS les rouvre alors ici, au lieu de basculer sur l'autre bureau.
export PATH="/opt/homebrew/bin:/usr/bin:/bin"
ID=com.apple.systempreferences

pid=$(pgrep -x "System Settings" | head -1)
if [ -n "$pid" ]; then
  here=$(yabai -m query --spaces --space | jq .index)
  # Des fenêtres des Réglages, mais aucune visible sur ce bureau : on ferme.
  others=$(yabai -m query --windows | jq --argjson pid "$pid" --argjson here "$here" \
    '[.[] | select(.pid == $pid)] | (length > 0) and (map(select(.space == $here and (."is-minimized" | not))) | length == 0)')
  if [ "$others" = "true" ]; then
    osascript -e "tell application id \"$ID\" to quit" >/dev/null 2>&1
    for _ in {1..30}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    kill -0 "$pid" 2>/dev/null && kill "$pid"
  fi
fi
open -b "$ID"
