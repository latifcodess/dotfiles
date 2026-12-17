#!/bin/zsh
if [ "$(networksetup -getairportpower en0 | awk '{print $NF}')" = "On" ]; then
  networksetup -setairportpower en0 off
else
  networksetup -setairportpower en0 on
fi
sleep 2
sketchybar --trigger wifi_change
