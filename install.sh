#!/bin/bash
# Installs the radio menu for the current user: scripts in ~/.local/bin, settings in
# ~/.config/radio-menu, SUPER + D in Hyprland. Run as your user:  ./install.sh
set -e
cd "$(dirname "$0")"
mkdir -p ~/.local/bin ~/.config/radio-menu ~/.config/hypr
install -m 755 bin/radio-menu bin/radio-audio bin/radio-scan ~/.local/bin/
install -m 644 config/radio-menu/radio.rasi config/radio-menu/direwolf.conf ~/.config/radio-menu/
# Colors: the menu uses HyDE's rofi palette; outside HyDE, a default one
if [ ! -f ~/.config/rofi/theme.rasi ]; then
  mkdir -p ~/.config/rofi
  cat > ~/.config/rofi/theme.rasi <<'RASI'
* {
    main-bg:   #26233ae6;
    main-fg:   #e0def4ff;
    main-br:   #31748fff;
    main-ex:   #c4a7e7cc;
    select-bg: #c4a7e7ff;
    select-fg: #191724ff;
}
RASI
fi
install -m 644 hypr/radio-menu.lua ~/.config/hypr/radio-menu.lua
HYPR=~/.config/hypr/hyprland.lua
if [ -f "$HYPR" ]; then
  if ! grep -q 'radio-menu' "$HYPR"; then
    cp "$HYPR" "$HYPR.bak-radio"
    printf '\n-- Radio menu (archSDR)\ndofile(os.getenv("HOME") .. "/.config/hypr/radio-menu.lua")\n' >> "$HYPR"
    hyprctl reload >/dev/null 2>&1 || true
  fi
else
  echo "No ~/.config/hypr/hyprland.lua (Lua config): bind ~/.local/bin/radio-menu to a key yourself."
fi
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "Add ~/.local/bin to your PATH." ;; esac
echo "Done: SUPER + D opens the radio menu."
