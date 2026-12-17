#!/bin/zsh
# Ouvre une nouvelle fenêtre de l'app $1 sur le bureau actuel, ou lance l'app.
# On clique la commande ⌘N du menu sans activer l'app d'abord : l'activer
# d'abord enverrait la fenêtre sur le bureau où l'app en a déjà une.
# Usage : nouvelle_fenetre.sh <App> <processus>
pgrep -axq "$2" || exec /usr/bin/open -a "$1"

/usr/bin/osascript - "$2" <<'AS' >/dev/null
on run argv
  tell application "System Events" to tell (first process whose name is (item 1 of argv))
    repeat with m in (menu bar items 3 thru -1 of menu bar 1) -- après  et le menu de l’app
      repeat with i in menu items of menu 1 of m
        try
          if value of attribute "AXMenuItemCmdChar" of i is "N" and value of attribute "AXMenuItemCmdModifiers" of i is 0 then
            click i
            delay 0.2
            set frontmost to true
            return
          end if
        end try
      end repeat
    end repeat
  end tell
  error "commande ⌘N introuvable"
end run
AS
