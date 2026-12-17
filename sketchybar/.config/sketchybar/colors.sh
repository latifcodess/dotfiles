# Palette Catppuccin : Latte en mode clair, Mocha en mode sombre (suit macOS).
if [ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" = "Dark" ]; then
  export BASE=0xee1e1e2e      # Mocha
  export SURFACE1=0xff45475a
  export TEXT=0xffcdd6f4
  export SUBTEXT=0xffa6adc8
  export BLUE=0xff89b4fa
  export GREEN=0xffa6e3a1
  export YELLOW=0xfff9e2af
  export RED=0xfff38ba8
  export MAUVE=0xffcba6f7
  export ON_ACCENT=0xff1e1e2e # texte posé sur une couleur d'accent
else
  export BASE=0xeeeff1f5      # Latte
  export SURFACE1=0xffbcc0cc
  export TEXT=0xff4c4f69
  export SUBTEXT=0xff6c6f85
  export BLUE=0xff1e66f5
  export GREEN=0xff40a02b
  export YELLOW=0xffdf8e1d
  export RED=0xffd20f39
  export MAUVE=0xff8839ef
  export ON_ACCENT=0xffeff1f5
fi
