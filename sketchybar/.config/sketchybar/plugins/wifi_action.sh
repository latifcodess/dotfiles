#!/bin/zsh
# Actions du panneau Wi-Fi : copier, test, reseaux, rejoindre, reconnecter.
DIR="${0:A:h}"
source "$HOME/.config/sketchybar/colors.sh"
source "$DIR/wifi_nom.sh"
export LC_ALL=en_US.UTF-8
LIST="${TMPDIR:-/tmp}/sketchybar-wifi-reseaux"
FAVORIS="$HOME/.config/sketchybar/wifi_favoris"
NB=6   # lignes wifi.net.1 à wifi.net.6 créées dans sketchybarrc

ssid() { ipconfig getsummary en0 | awk -F ' SSID : ' '/ SSID : / {print $2}'; }
label() { sketchybar --set "$1" label="$2"; }
deplie() { [ "$(sketchybar --query wifi.reseaux | jq -r .label.value)" = $'\uf107' ] &&
           [ "$(sketchybar --query wifi | jq -r .popup.drawing)" = "on" ]; }
replier() { sketchybar --set '/wifi\.net\..*/' drawing=off --set wifi.reseaux label=$'\uf105'; }
force() { # ligne, dBm (vide = hors de portée)
  local c=$RED
  [ -z "$2" ] && { sketchybar --set "$1" label="hors de portée" label.color=$SUBTEXT; return; }
  [ "$2" -ge -75 ] && c=$YELLOW; [ "$2" -ge -67 ] && c=$GREEN
  sketchybar --set "$1" label="−${2#-} dBm" label.color=$c
}

case "$1" in
  copier) # copier ssid|ip|routeur|dns
    case "$2" in
      ssid)    V=$(ssid) ;;
      ip)      V=$(ipconfig getifaddr en0) ;;
      routeur) V=$(ipconfig getoption en0 router) ;;
      dns)     V=$(scutil --dns | awk '/nameserver\[0\]/ {print $3; exit}') ;;
    esac
    [ -z "$V" ] && exit 0
    print -rn -- "$V" | pbcopy
    if [ "$2" = ssid ]; then
      sketchybar --set wifi.ssid slider.knob="$(wifi_nom "Copié ✓")"; sleep 1.2
      sketchybar --set wifi.ssid slider.knob="$(wifi_nom "$V")"
    else
      label "wifi.$2" "Copié ✓"; sleep 1.2; label "wifi.$2" "$V"
    fi ;;

  test) # le panneau reste ouvert : le résultat s'affiche dans la ligne
    LOCK="${TMPDIR:-/tmp}/sketchybar-wifi-test"
    # Partage de connexion iPhone : le test consomme du forfait, on redemande.
    if [[ "$(ipconfig getoption en0 router)" == 172.20.10.* ]] &&
       [ "$(sketchybar --query wifi.test | jq -r .label.value)" != "iPhone : recliquer" ]; then
      label wifi.test "iPhone : recliquer"; exit 0
    fi
    find "$LOCK" -maxdepth 0 -mmin +2 -exec rmdir {} \; 2>/dev/null
    mkdir "$LOCK" 2>/dev/null || exit 0
    trap 'rmdir "$LOCK"' EXIT
    label wifi.test "en cours…"
    R=$(networkQuality -c -M 20 2>/dev/null | jq -r '"\(.dl_throughput) \(.ul_throughput)"' 2>/dev/null)
    if [[ "$R" == [0-9]*\ [0-9]* ]]; then
      label wifi.test "$(awk '{printf "↓ %d  ↑ %d Mbit/s", $1/1e6, $2/1e6}' <<< "$R")"
    else
      label wifi.test "impossible"
    fi ;;

  reseaux) # déplie ou replie la liste
    if deplie; then replier; exit 0; fi
    ICI=$(ssid)
    if [ -s "$FAVORIS" ]; then grep -v '^[[:space:]]*$' "$FAVORIS"
    else networksetup -listpreferredwirelessnetworks en0 | sed -e 1d -e 's/^[[:space:]]*//'
    fi | grep -vxF -- "$ICI" | head -$NB > "$LIST"
    sketchybar --set wifi.reseaux label=$'\uf107'
    if [ -n "$ICI" ] && INFO=$("$DIR/wifi_info"); then
      sketchybar --set wifi.net.0 drawing=on slider.knob="$(wifi_nom "$ICI" 20)"; force wifi.net.0 "${INFO%% *}"
    fi
    N=0
    while IFS= read -r S; do
      N=$((N + 1)); sketchybar --set wifi.net.$N drawing=on slider.knob="$(wifi_nom "$S" 20)" label="…" label.color=$SUBTEXT
    done < "$LIST"
    # Force de chaque réseau : environ 4 s par réseau, arrêt si on referme
    N=0
    while IFS= read -r S <&3; do
      N=$((N + 1)); deplie || exit 0
      R=$("$DIR/wifi_info" force "$S")
      [ "$(sketchybar --query wifi.net.$N | jq -r .label.value)" = "…" ] && force wifi.net.$N "$R"
    done 3< "$LIST" ;;

  rejoindre) # rejoindre N : ferme le panneau si ça marche, sinon affiche l'échec
    S=$(sed -n "${2}p" "$LIST"); [ -z "$S" ] && exit 0
    sketchybar --set "wifi.net.$2" label="connexion…" label.color=$SUBTEXT
    networksetup -setairportnetwork en0 "$S" >/dev/null 2>&1
    for _ in {1..10}; do
      [ "$(ssid)" = "$S" ] && { replier; sketchybar --set wifi popup.drawing=off --trigger wifi_change; exit 0; }
      sleep 1
    done
    sketchybar --set "wifi.net.$2" label="échec" label.color=$RED ;;

  reconnecter) # éteint et rallume le Wi-Fi, puis attend le retour du réseau
    # Jamais sur un partage de connexion iPhone : il s'arrête dès que le Mac le quitte,
    # et seul le menu Wi-Fi de macOS sait le rallumer (networksetup échoue, erreur -3900).
    if [[ "$(ipconfig getoption en0 router)" == 172.20.10.* ]]; then
      sketchybar --set wifi.reconnect label="pas avec un iPhone" label.color=$YELLOW; sleep 3
      sketchybar --set wifi.reconnect label="" label.color=$SUBTEXT; exit 0
    fi
    connecte() { local ip=$(ipconfig getifaddr en0); [[ -n "$(ssid)" && -n "$ip" && "$ip" != 169.254.* ]]; }
    attendre() { for _ in {1..$1}; do connecte && return 0; sleep 1; done; return 1; }
    ICI=$(ssid)
    sketchybar --set wifi popup.drawing=off
    networksetup -setairportpower en0 off; sleep 1
    networksetup -setairportpower en0 on; sleep 1
    # macOS d'abord (15 s), puis une demande explicite, sinon les réglages Wi-Fi
    attendre 15 || { [ -n "$ICI" ] && networksetup -setairportnetwork en0 "$ICI" >/dev/null 2>&1; attendre 10; } ||
      open "x-apple.systempreferences:com.apple.wifi-settings-extension"
    sketchybar --trigger wifi_change ;;
esac
