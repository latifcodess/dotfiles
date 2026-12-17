#!/bin/zsh
VM=$(vm_stat)
PAGE=$(echo "$VM" | awk '/page size of/ {print $8}')
ACTIVE=$(echo "$VM" | awk '/Pages active/ {gsub("\\.","",$3); print $3}')
WIRED=$(echo "$VM" | awk '/Pages wired/ {gsub("\\.","",$4); print $4}')
COMP=$(echo "$VM" | awk '/occupied by compressor/ {gsub("\\.","",$5); print $5}')
TOTAL=$(sysctl -n hw.memsize)
PCT=$(( (ACTIVE + WIRED + COMP) * PAGE * 100 / TOTAL ))
sketchybar --set $NAME label="${PCT}%"
