#!/bin/zsh
# Météo (wttr.in, sans clé). Remplit l'élément « weather » et son menu.
# WEATHER_CITY (dans script="…" de sketchybarrc) fixe la ville ; vide = détection
# automatique d'après l'adresse IP.
# La dernière réponse valide est gardée en cache : sans réseau, rien ne change.
DIR="${0:A:h}"
source "$HOME/.config/sketchybar/colors.sh"
source "$DIR/wifi_nom.sh"   # wifi_nom : libellé calé à gauche d'une ligne de panneau
export LC_ALL=en_US.UTF-8
CACHE="$HOME/.cache/sketchybar/weather.json"
CITY="$WEATHER_CITY"
MAX_AGE=900   # secondes
HORS_LIGNE="${CACHE:h}/weather.hors-ligne"   # présent si la dernière mise à jour a échoué
ESSAIS=3; [ "$SENDER" = "weather_update" ] && ESSAIS=0   # « Actualiser » : réponse rapide

# Cache valide, et pour la ville demandée
usable() { jq -e --arg c "$CITY" '._city == $c' "$CACHE" >/dev/null 2>&1; }

fetch() {
  local tmp q
  mkdir -p "${CACHE:h}"; tmp=$(mktemp "$CACHE.XXXXXX") || return 1
  q=$(jq -rn --arg c "$CITY" '$c | @uri')
  # Nouveaux essais : au réveil du Mac, le Wi-Fi met quelques secondes à revenir.
  # On ne garde la réponse que si elle contient bien une température et des jours.
  if curl -fsS -m 10 --retry $ESSAIS --retry-delay 5 --retry-max-time 30 --retry-all-errors \
       "https://wttr.in/$q?format=j1&lang=fr&m" 2>/dev/null |
     jq -e --arg c "$CITY" 'select((.current_condition[0].temp_C | tonumber?) != null
         and (.weather | length) > 0) | . + {_city: $c}' > "$tmp" 2>/dev/null; then
    mv "$tmp" "$CACHE"; rm -f "$HORS_LIGNE"
  else
    rm -f "$tmp"; : > "$HORS_LIGNE"; return 1
  fi
}

# Code météo (WorldWeatherOnline) -> ICON et COLOR ; $2 = "nuit" pour la lune
look() {
  case "$1" in
    113) if [ "$2" = "nuit" ]; then ICON=$'\U000f0594'; COLOR=$MAUVE
         else ICON=$'\U000f0599'; COLOR=$YELLOW; fi ;;
    116) if [ "$2" = "nuit" ]; then ICON=$'\U000f0594'; COLOR=$SUBTEXT
         else ICON=$'\U000f0595'; COLOR=$YELLOW; fi ;;
    143|248|260) ICON=$'\U000f0591'; COLOR=$SUBTEXT ;;
    200|386|389|392|395) ICON=$'\U000f0593'; COLOR=$MAUVE ;;
    179|182|227|230|317|320|323|326|329|332|335|338|350|362|365|368|371|374|377)
      ICON=$'\U000f0598'; COLOR=$TEXT ;;
    176|185|263|266|281|284|293|296|299|302|305|308|311|314|353|356|359)
      ICON=$'\U000f0597'; COLOR=$BLUE ;;
    *) ICON=$'\U000f0590'; COLOR=$SUBTEXT ;;   # 119, 122 : nuageux, couvert
  esac
}

SECTIONS=(tete2 sep1 t_heures heures pluie sep2 t_details humidite vent pression visibilite uv soleil sep3 t_previsions jour1 jour2)

vide() { # aucune donnée pour cette ville : en-tête et actions seulement
  local a=() l
  for l in $SECTIONS; do a+=(--set weather.$l drawing=off); done
  sketchybar $a --set weather icon=$'\U000f0590' icon.color=$SUBTEXT label="—" \
    --set weather.tete1 icon=$'\U000f0590' icon.color=$SUBTEXT slider.knob="$(wifi_nom "—")" \
          label="Pas encore de données" label.padding_left=-250 \
    --set weather.maj label="$([ -e "$HORS_LIGNE" ] && echo "hors ligne")"
}

show() {
  local a=() today stamp quand sun now l n x max titre
  local city desc temp feels hum wind dir pres vis uv cur rise set tmin tmax
  local hmin hmax pluie_t pluie_p pluie_h points d code min2 max2 d2
  today=$(date +%F); now=$(date +%H%M)
  # Une valeur par ligne : un champ vide ne décale pas les suivants.
  { for l in city desc temp feels hum wind dir pres vis uv cur rise set tmin tmax \
             hmin hmax pluie_t pluie_p pluie_h points; do IFS= read -r $l; done
  } < <(jq -r --arg t "$today" --arg n "$(date '+%Y-%m-%d %H:%M')" '
      def num: tonumber | round | if . == 0 then 0 else . end;   # « -0 » -> 0
      def txt: (. // "") | gsub("^\\s+|\\s+$"; "");
      def h24: (strptime("%I:%M %p") | strftime("%H:%M"))? // "";
      def desc: [.lang_fr[0].value?, .weatherDesc[0].value?] | map(txt) | map(select(. != ""))
                | first // "—" | sub(" à proximité$"; "");
      .current_condition[0] as $c
      | ((.weather | map(select(.date == $t)) | first) // .weather[0]) as $d
      # Prévisions toutes les 3 h ; heures locales comptées comme si elles étaient UTC
      | ($n | strptime("%Y-%m-%d %H:%M") | mktime) as $now
      | [.weather[] | (.date | strptime("%Y-%m-%d") | mktime) as $j | .hourly[]
         | {t: ($j + (.time | tonumber) * 36), c: (.tempC | tonumber),
            p: (.chanceofrain | tonumber? // 0), n: (.chanceofsnow | tonumber? // 0)}] as $h
      # Température toutes les 24 h / 319, interpolée (320 points = largeur du graphique)
      | [range(320) | $now + . * 86400 / 319
         | . as $x | ([$h[] | select(.t <= $x)] | last) as $a | ([$h[] | select(.t > $x)] | first) as $b
         | if $a and $b then $a.c + ($b.c - $a.c) * ($x - $a.t) / ($b.t - $a.t)
           elif $a and $x - $a.t < 10800 then $a.c else empty end] as $v
      | ($v | min) as $lo | ($v | max) as $hi
      # Pluie ou neige : risque le plus fort des 12 prochaines heures, à partir de 30 %
      | ([$h[] | select(.t + 10800 > $now and .t < $now + 43200)
          | if .n > .p then {t, p: .n, q: "Neige"} else {t, p, q: "Pluie"} end]
         | map(select(.p >= 30)) | (map(.p) | max) as $m | map(select(.p == $m)) | first) as $r
      | (if ._city != "" then ._city else (.nearest_area[0].areaName[0].value | txt) end),
        ($c | desc), ($c.temp_C | num), ($c.FeelsLikeC | num), $c.humidity, $c.windspeedKmph,
        ($c.winddir16Point | txt | gsub("W"; "O")), $c.pressure, $c.visibility, $c.uvIndex,
        $c.weatherCode, ($d.astronomy[0].sunrise | h24), ($d.astronomy[0].sunset | h24),
        ($d.mintempC | num), ($d.maxtempC | num),
        (if $lo then ($lo | num) else "" end), (if $hi then ($hi | num) else "" end),
        ($r.q // ""), ($r.p // ""),
        (if $r then (if $r.t <= $now then "en ce moment" else "vers \($r.t | strftime("%H") | tonumber)h" end) else "" end),
        # Graphique : le point envoyé en dernier est à gauche, donc ordre inversé
        (if ($v | length) > 40 then ([$hi - $lo, 4] | max) as $e
          | [$v | reverse[] | 0.5 + (. - ($hi + $lo) / 2) / $e * 0.8 | . * 1000 | round / 1000] | join(" ")
         else "" end)' "$CACHE" 2>/dev/null)
  [ -n "$temp" ] || return 1

  sun=jour
  [[ -n "$rise" && -n "$set" ]] && [[ "$now" < "${rise/:/}" || "$now" > "${set/:/}" ]] && sun=nuit
  look "$cur" $sun
  for l in $SECTIONS; do a+=(--set weather.$l drawing=on); done

  # En-tête : description et ville juste après la température (13 px par caractère)
  x=$((44 + ${#temp} * 13 + 13 + 12)); max=$(( (316 - x) * 10 / 73 ))   # 7,2 px par caractère
  titre="$desc · ${city:-Ville inconnue}"
  if [ ${#titre} -gt $max ]; then   # trop long : on raccourcit la description
    n=$((max - ${#city} - 4)); [ $n -lt 6 ] && n=6
    titre="${desc[1,$n]}… · $city"; titre="${titre[1,$max]}"
  fi
  a+=(--set weather icon="$ICON" icon.color=$COLOR label="${temp}°C"
      --set weather.tete1 icon="$ICON" icon.color=$COLOR slider.knob="$(wifi_nom "${temp}°")"
            label="$titre" label.padding_left=$((x - 320))
      --set weather.tete2 label="Ressenti ${feels}° · Min ${tmin}° · Max ${tmax}°")

  # Prochaines heures (masquées si le cache est trop vieux)
  if [ -n "$points" ]; then
    a+=(--set weather.t_heures label="min ${hmin}° · max ${hmax}°" --push weather.heures ${=points})
    if [ -n "$pluie_t" ]; then
      [ "$pluie_t" = Neige ] && l=$'\U000f0598' || l=$'\U000f0597'
      a+=(--set weather.pluie icon="$l" icon.color=$BLUE slider.knob="$(wifi_nom "$pluie_t : $pluie_p % $pluie_h" 40)")
    else
      a+=(--set weather.pluie icon=$'\U000f0597' icon.color=$SUBTEXT slider.knob="$(wifi_nom "Pas de pluie prévue")")
    fi
  else
    for l in t_heures heures pluie sep2; do a+=(--set weather.$l drawing=off); done
  fi

  # Détails
  case "$uv" in
    ""|*[!0-9]*) l="—"; n=$SUBTEXT ;;
    [0-2]) l="$uv · faible"; n=$GREEN ;;
    [3-5]) l="$uv · modéré"; n=$YELLOW ;;
    [67])  l="$uv · élevé";  n=$RED ;;
    *)     l="$uv · très élevé"; n=$RED ;;
  esac
  a+=(--set weather.humidite label="${hum:-—}${hum:+ %}" --set weather.vent label="${wind:-—}${wind:+ km/h} $dir"
      --set weather.pression label="${pres:-—}${pres:+ hPa}" --set weather.visibilite label="${vis:-—}${vis:+ km}"
      --set weather.uv label="$l" label.color=$n --set weather.soleil label="${rise:-—} · ${set:-—}")

  # 2 prochains jours (temps prévu à midi) ; lignes masquées si le cache est trop vieux
  n=0
  while IFS=$'\t' read -r d code min2 max2 d2; do
    n=$((n + 1)); look "$code"
    [ ${#d2} -gt 18 ] && d2="${d2[1,17]}…"
    a+=(--set weather.jour$n icon="$ICON" icon.color=$COLOR label="${min2}° / ${max2}°"
        slider.knob="$(wifi_nom "$(LC_ALL=fr_CH.UTF-8 date -j -f %Y-%m-%d "$d" '+%a %-d')  $d2" 36)")
  done < <(jq -r --arg t "$today" '[.weather[] | select(.date > $t)][:2][]
      | ((.hourly[] | select(.time == "1200")) // .hourly[0]) as $m
      | [.date, $m.weatherCode, .mintempC, .maxtempC,
         ($m.lang_fr[0].value? // $m.weatherDesc[0].value? // "" | gsub("^\\s+|\\s+$"; "") | sub(" à proximité$"; ""))]
      | @tsv' "$CACHE" 2>/dev/null)
  [ $n -eq 0 ] && a+=(--set weather.sep3 drawing=off --set weather.t_previsions drawing=off)
  while [ $n -lt 2 ]; do n=$((n + 1)); a+=(--set weather.jour$n drawing=off); done

  # Pied : heure des données, et si la dernière mise à jour a échoué
  stamp=$(stat -f %m "$CACHE"); quand=$(date -r "$stamp" +%H:%M)
  [ "$(date -r "$stamp" +%F)" = "$today" ] || quand="$(LC_ALL=fr_CH.UTF-8 date -r "$stamp" '+%-d %b') $quand"
  if [ -e "$HORS_LIGNE" ]; then a+=(--set weather.maj label="hors ligne · données de $quand")
  else a+=(--set weather.maj label="Mis à jour à $quand"); fi
  sketchybar $a
}

# Tout de suite depuis le cache, sans attendre le réseau
if usable; then show; else vide; fi

# Rechargement de la barre, changement de Wi-Fi ou ouverture du panneau : on ne
# redemande que si les données ont plus de 15 min.
case "$SENDER" in
  forced|wifi_change|weather_open)
    # Retour du réseau après un échec : on redemande, pour effacer « hors ligne »
    { [ "$SENDER" != wifi_change ] || [ ! -e "$HORS_LIGNE" ]; } && usable &&
      [ $(( $(date +%s) - $(stat -f %m "$CACHE") )) -lt $MAX_AGE ] && exit 0 ;;
  weather_update) sketchybar --set weather.actualiser label="en cours…" label.color=$SUBTEXT ;;
esac
if fetch; then R="à jour ✓"; C=$GREEN; else R="hors ligne"; C=$RED; fi
if usable; then show; else vide; fi
[ "$SENDER" = "weather_update" ] && sketchybar --set weather.actualiser label="$R" label.color=$C
exit 0
