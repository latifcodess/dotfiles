#!/bin/zsh
# Remplit le panneau Wi-Fi. Sans argument : toutes les 2 s environ, jusqu'à sa
# fermeture. Avec « etat » : une seule fois, sans les mesures lentes.
DIR="${0:A:h}"
source "$HOME/.config/sketchybar/colors.sh"
source "$DIR/wifi_nom.sh"
export LC_ALL=en_US.UTF-8
zmodload zsh/datetime
LARGEUR=140   # points des graphiques (largeur donnée dans sketchybarrc)
PAS=4         # points ajoutés par mesure : 140 points = un peu plus d'une minute

octets() { netstat -ibn -I en0 | awk '/<Link/ {print $(NF-4), $(NF-1); exit}'; }
debit() { # octets par seconde -> texte
  awk -v b="$1" 'BEGIN { if (b >= 1e6) s = sprintf("%.1f Mo/s", b/1e6); else s = sprintf("%d ko/s", b/1e3); sub(/\./, ",", s); print s }'
}
ms() { # temps de réponse de l'adresse $1, en ms (vide si pas de réponse)
  [ -n "$1" ] && ping -n -c 1 -t 1 "$1" 2>/dev/null | awk -F 'time=' '/time=/ {printf "%d", $2 + 0.5}'
}
tracer() { # graphique, ancienne valeur, nouvelle valeur (0 à 1) ; ancienne vide = remplit tout
  local n=$PAS a=$2
  [ -z "$a" ] && { n=$LARGEUR; a=$3; }
  sketchybar --push "$1" $(awk -v a="$a" -v b="$3" -v n=$n 'BEGIN { for (i = 1; i <= n; i++) printf "%.3f ", a + (b - a) * i / n }')
}

MESURES=(sep1 signal debit sep2 t_reseau ip routeur dns lien latence test)   # si connecté
RESEAUX=(reseaux reconnect)                                                 # si Wi-Fi allumé
visible() { # on|off, lignes…
  local a=() v=$1 l; shift
  for l in $@; do a+=(--set wifi.$l drawing=$v); done
  sketchybar $a
}

# En-tête, lignes visibles et valeurs immédiates. Renvoie 1 si non connecté.
etat() {
  local ssid sous ip routeur dns icone cle
  if [ "$(networksetup -getairportpower en0 | awk '{print $NF}')" != "On" ]; then cle=eteint
  else
    ip=$(ipconfig getifaddr en0)
    if [ -n "$ip" ] && INFO=$("$DIR/wifi_info"); then cle=connecte; else cle=deconnecte; fi
  fi
  if [ $cle != connecte ]; then
    [ $cle = eteint ] && sous="Wi-Fi désactivé" || sous="Non connecté"
    [ $cle = eteint ] && { icone=$'\U000f092d'; C=$SUBTEXT; } || { icone=$'\U000f092f'; C=$RED; }
    if [ "$cle" != "$AVANT" ]; then
      visible off $MESURES
      [ $cle = eteint ] && { visible off $RESEAUX; sketchybar --set '/wifi\.net\..*/' drawing=off; } || visible on $RESEAUX
      sketchybar --set wifi.ssid icon="$icone" icon.color=$C slider.knob="$(wifi_nom "Wi-Fi")" label="$sous" \
        --set wifi.toggle slider.knob="$(wifi_nom "$([ $cle = eteint ] && echo Activer || echo Désactiver) le Wi-Fi")"
    fi
    AVANT=$cle; return 1
  fi

  read -r DBM RATE CHAN BAND NORM <<< "$INFO"
  if   [ "$DBM" -ge -55 ]; then Q="Excellent"; C=$GREEN;  icone=$'\U000f0928'
  elif [ "$DBM" -ge -67 ]; then Q="Bon";       C=$GREEN;  icone=$'\U000f0925'
  elif [ "$DBM" -ge -75 ]; then Q="Moyen";     C=$YELLOW; icone=$'\U000f0922'
  else                          Q="Faible";    C=$RED;    icone=$'\U000f091f'; fi
  ssid=$(ipconfig getsummary en0 | awk -F ' SSID : ' '/ SSID : / {print $2}')
  [ -z "$ssid" ] || [ "$ssid" = "<redacted>" ] && ssid="Connecté"
  ROUTER=$(ipconfig getoption en0 router)
  dns=$(scutil --dns | awk '/nameserver\[0\]/ {print $3; exit}')
  sketchybar --set wifi.ssid icon="$icone" icon.color=$C label="Wi-Fi $NORM · $BAND GHz · canal $CHAN" \
    --set wifi.signal graph.color=$C label.color=$C label="$Q  −${DBM#-} dBm" \
    --set wifi.lien label="$RATE Mbit/s"
  # Réécrit seulement ce qui change, pour ne pas effacer un « Copié ✓ »
  if [ "$cle/$ssid/$ip/$ROUTER/$dns" != "$AVANT" ]; then
    sketchybar --set wifi.ssid slider.knob="$(wifi_nom "$ssid")" --set wifi.ip label="$ip" \
      --set wifi.routeur label="${ROUTER:-—}" --set wifi.dns label="${dns:-—}" \
      --set wifi.toggle slider.knob="$(wifi_nom "Désactiver le Wi-Fi")"
    visible on $MESURES $RESEAUX
  fi
  AVANT="$cle/$ssid/$ip/$ROUTER/$dns"
}

if [ "$1" = "etat" ]; then etat; exit 0; fi

PIDFILE="${TMPDIR:-/tmp}/sketchybar-wifi-live.pid"
echo $$ > "$PIDFILE"   # un panneau rouvert trop vite remplace l'ancienne boucle
read -r RX TX <<< "$(octets)"; T=$EPOCHREALTIME
GS=""; GD=""           # dernières valeurs tracées
while [ "$(cat "$PIDFILE" 2>/dev/null)" = "$$" ] &&
      [ "$(sketchybar --query wifi | jq -r .popup.drawing)" = "on" ]; do
  if etat; then
    # Signal : de -90 dBm (bas) à -30 dBm (haut)
    V=$(awk -v d="$DBM" 'BEGIN { v = (d + 90) / 60; print (v < 0.03 ? 0.03 : (v > 0.97 ? 0.97 : v)) }')
    tracer wifi.signal "$GS" "$V"; GS=$V

    exec 3< <(ms "$ROUTER") 4< <(ms 1.1.1.1)
    PR=$(cat <&3); PI=$(cat <&4); exec 3<&- 4<&-
    if   [ -z "$PI" ] || [ "$PI" -gt 150 ] || [ "${PR:-0}" -gt 100 ]; then C=$RED
    elif [ "$PI" -gt 60 ] || [ "${PR:-0}" -gt 20 ];                   then C=$YELLOW
    else                                                                   C=$GREEN; fi
    sketchybar --set wifi.latence label.color=$C label="${PR:-—}${PR:+ ms} · ${PI:-—}${PI:+ ms}"

    sleep 1
    read -r RX2 TX2 <<< "$(octets)"; T2=$EPOCHREALTIME
    DOWN=$(( (RX2 - RX) / (T2 - T) )); UP=$(( (TX2 - TX) / (T2 - T) ))
    RX=$RX2; TX=$TX2; T=$T2
    # Échelle logarithmique : 1 ko/s en bas, 100 Mo/s en haut
    V=$(awk -v b="$DOWN" 'BEGIN { v = b > 1000 ? log(b / 1000) / log(1e5) : 0; print (v < 0.03 ? 0.03 : (v > 0.97 ? 0.97 : v)) }')
    [ -z "$GD" ] && tracer wifi.debit "" 0.03
    tracer wifi.debit "${GD:-0.03}" "$V"; GD=$V
    sketchybar --set wifi.debit label="↓ $(debit $DOWN)  ↑ $(debit $UP)"
  else
    GS=""; GD=""
    sleep 1
  fi
  NAME=wifi "$DIR/wifi.sh"
  sleep 0.7
done
