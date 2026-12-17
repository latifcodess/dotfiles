#!/bin/zsh
# Usage : open_menu_extra.sh "<nom du processus>"
osascript -e "tell application \"System Events\" to tell process \"$1\" to click menu bar item 1 of menu bar 2"
