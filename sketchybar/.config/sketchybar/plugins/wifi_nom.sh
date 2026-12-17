# Libellé d'une ligne du panneau Wi-Fi (à charger avec « source »).
# Coupe à $2 caractères (26 par défaut), puis complète par des espaces et un point :
# plus large que la ligne, le texte reste calé à gauche quand on clique. Le point tombe
# au-delà du bord de la ligne, donc on ne le voit jamais.
wifi_nom() { local n="${1[1,${2:-26}]}"; print -rn -- "${(r:60:)n}." }
