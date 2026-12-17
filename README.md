# dotfiles

Ma configuration macOS, gérée avec [GNU Stow](https://www.gnu.org/software/stow/) : les fichiers sont ici, des liens symboliques les remplacent dans `~`.

| Dossier | Outil | Rôle |
|---|---|---|
| `yabai` | [yabai](https://github.com/asmvik/yabai) | placement automatique des fenêtres |
| `skhd` | [skhd](https://github.com/koekeishiya/skhd) | raccourcis clavier et leurs scripts |
| `sketchybar` | [SketchyBar](https://github.com/FelixKratz/SketchyBar) | barre du haut (Wi-Fi, météo, batterie…) |
| `borders` | [JankyBorders](https://github.com/FelixKratz/JankyBorders) | bordure de la fenêtre active |
| `ghostty` | [Ghostty](https://ghostty.org) | terminal |
| `zed` | [Zed](https://zed.dev) | éditeur (réglages et raccourcis) |
| `raccourcis` | — | aide-mémoire des raccourcis (⌥H) |

## Installer sur un nouveau Mac

Il faut [Homebrew](https://brew.sh) et les outils en ligne de commande d'Apple (`xcode-select --install`).

**1. Les outils**

```sh
brew install stow jq asmvik/formulae/yabai koekeishiya/formulae/skhd \
  felixkratz/formulae/sketchybar felixkratz/formulae/borders
brew install --cask ghostty zed font-jetbrains-mono-nerd-font
```

**2. Le dépôt**

```sh
git clone git@github.com:latifcodess/dotfiles.git ~/dotfiles
```

**3. Les liens**

```sh
mkdir -p ~/.config/zed
cd ~/dotfiles
stow yabai skhd sketchybar borders ghostty zed raccourcis
```

Stow refuse d'écraser un fichier existant : déplace-le d'abord. `stow -D <dossier>` retire les liens.

**4. Les petits programmes de SketchyBar** (non versionnés)

```sh
cd ~/.config/sketchybar/plugins
swiftc -O popup_watch.swift -o popup_watch
swiftc -O wifi_info.swift -o wifi_info
```

**5. yabai : SIP et règle sudoers**

L'animation, l'opacité et les bureaux demandent de [désactiver une partie de SIP](https://github.com/asmvik/yabai/wiki/Disabling-System-Integrity-Protection), ce qui réduit la protection du Mac. Ensuite, pour charger le module de yabai sans mot de passe :

```sh
echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 "$(command -v yabai)" | cut -d ' ' -f 1) $(command -v yabai) --load-sa" | sudo tee /private/etc/sudoers.d/yabai
sudo visudo -cf /private/etc/sudoers.d/yabai
```

**À refaire après chaque mise à jour de yabai** : la règle contient l'empreinte du programme.

**6. Les services**

```sh
yabai --start-service
skhd --start-service
brew services start sketchybar
brew services start borders
```

Autorise yabai et skhd dans Réglages Système → Confidentialité et sécurité → Accessibilité, puis relance-les (`yabai --restart-service`, `skhd --restart-service`).

## À adapter

- **Météo** : la ville est fixée par `WEATHER_CITY` dans `sketchybar/.config/sketchybar/sketchybarrc`.
- **Apps non installées par Homebrew** : Pulse (module de la barre), Plume (⌥B) et RustyFiles (⌥E).

## Au quotidien

Modifie les fichiers comme d'habitude (`~/.yabairc`, `~/.config/…`) : ce sont ceux du dépôt. Puis `cd ~/dotfiles`, `git add`, `git commit`, `git push`.
