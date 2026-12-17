#!/bin/zsh
# macOS a basculé clair/sombre : on recharge la barre pour reprendre colors.sh.
# (Ignore l'appel forcé au démarrage, sinon la barre se recharge en boucle.)
[ "$SENDER" = "appearance_changed" ] || exit 0
sleep 0.3
sketchybar --reload
