#!/bin/zsh
# ⌥C : ferme la fenêtre active ; si c'est la dernière fenêtre de l'app, quitte
# l'app (comme ⌘Q). Le Finder n'est jamais quitté. Pour Terminal et Ghostty,
# chaque onglet compte comme une fenêtre.
YABAI=/opt/homebrew/bin/yabai
JQ=/opt/homebrew/bin/jq

win=$($YABAI -m query --windows --window 2>/dev/null) || exit 0
id=$(print -r -- "$win" | $JQ -r '.id')
pid=$(print -r -- "$win" | $JQ -r '.pid')
subrole=$(print -r -- "$win" | $JQ -r '.subrole')
bundle=$(/usr/bin/osascript -e "tell application \"System Events\" to get bundle identifier of first process whose unix id is $pid" 2>/dev/null)

close_window() { $YABAI -m window "$id" --close; }

# Dialogue, panneau… : on ferme simplement. Le Finder : jamais quitté.
if [ "$subrole" != "AXStandardWindow" ] || [ "$bundle" = "com.apple.finder" ] || [ -z "$bundle" ]; then
  close_window; exit 0
fi

case "$bundle" in
  com.apple.Terminal|com.mitchellh.ghostty)
    # yabai ne voit que l'onglet affiché : on compte les onglets via AppleScript.
    count=$(/usr/bin/osascript -e "tell application id \"$bundle\"
      set n to 0
      repeat with w in windows
        set n to n + (count tabs of w)
      end repeat
      return n
    end tell" 2>/dev/null)
    ;;
  *)
    # Fenêtres standard de l'app, sur tous les bureaux, minimisées comprises.
    count=$($YABAI -m query --windows | $JQ --argjson pid "$pid" \
      '[.[] | select(.pid == $pid and .subrole == "AXStandardWindow")] | length')
    ;;
esac

# Comptage impossible : dans le doute, on ferme seulement la fenêtre.
[[ "$count" == <-> ]] || { close_window; exit 0; }

if [ "$count" -gt 1 ]; then
  close_window
else
  # Quitte proprement (l'app propose d'enregistrer). On n'attend pas la réponse
  # pour ne pas bloquer pendant un dialogue d'enregistrement.
  /usr/bin/osascript -e "ignoring application responses
    tell application id \"$bundle\" to quit
  end ignoring" >/dev/null 2>&1
fi
