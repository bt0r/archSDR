#!/bin/bash
# Radio apps for the menu, on Arch / EndeavourOS. Run as your user (not root):
#   bash system/packages.sh
# 1. prebuilt packages (official repositories; gpredict, fldigi, js8call, satdump and sdrpp-git come
#    from chaotic-aur when it is enabled, otherwise yay builds them from the AUR)
# 2. AUR builds (a few have very few votes: read their PKGBUILD when yay offers it)
set -e
PREBUILT=(gqrx rtl-sdr rtl_433 feh python-pillow pipewire gpredict fldigi js8call satdump sdrpp-git)
AUR=(wsjtx qsstv direwolf welle.io libacars acarsdec dumpvdl2 ais-catcher rtlsdr-airband-git
     radiosonde_auto_rx lighttpd readsb-wiedehopf-git tar1090-git)
command -v yay >/dev/null || { echo "yay is needed (EndeavourOS ships it)"; exit 1; }
yay -S --needed "${PREBUILT[@]}"
yay -S --needed "${AUR[@]}"
# ACARS Hub runs in Docker (pulled by radio-setup.sh)
pacman -Q docker >/dev/null 2>&1 || echo "Optional, for ACARS Hub: sudo pacman -S docker && sudo usermod -aG docker \$USER"
