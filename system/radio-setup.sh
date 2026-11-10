#!/bin/bash
# System setup for the radio menu (Arch / EndeavourOS): ADS-B (readsb + tar1090 + lighttpd on
# http://localhost/tar1090/), auto_rx (radiosondes) and the ACARS Hub image. Run as root once the
# packages are installed (system/packages.sh):
#   sudo bash system/radio-setup.sh [--serial <SN>] [--lat <deg> --lon <deg>]
#     --serial   RTL-SDR serial number (rtl_test -t) used by readsb and auto_rx (default: device 0)
#     --lat/lon  receiver position for tar1090's range rings and auto_rx (default: none)
# Safe to run again. Everything listens on 127.0.0.1 only.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
SERIAL=0 LAT="" LON=""
while [ $# -gt 0 ]; do
  case $1 in
    --serial) SERIAL=$2; shift 2 ;;
    --lat) LAT=$2; shift 2 ;;
    --lon) LON=$2; shift 2 ;;
    *) echo "unknown option: $1"; exit 1 ;;
  esac
done
[ -n "$LAT" ] && [ -z "$LON" ] && { echo "--lat needs --lon"; exit 1; }
[ -n "$LON" ] && [ -z "$LAT" ] && { echo "--lon needs --lat"; exit 1; }

echo "== readsb may open the RTL-SDR dongles (udev group rtlsdr)"
mkdir -p /etc/sysusers.d
echo 'm readsb rtlsdr' > /etc/sysusers.d/readsb-rtlsdr.conf
systemd-sysusers
id readsb

echo "== /etc/default/readsb: dongle by serial, network ports on localhost"
cp -n /etc/default/readsb /etc/default/readsb.orig
sed -i -E "s/--device [^ \"]+/--device $SERIAL/" /etc/default/readsb
grep -q -- '--device ' /etc/default/readsb || sed -i -E "s/^RECEIVER_OPTIONS=\"/&--device $SERIAL /" /etc/default/readsb
grep -q -- '--net-bind-address' /etc/default/readsb || sed -i -E 's/^NET_OPTIONS="/&--net-bind-address 127.0.0.1 /' /etc/default/readsb
grep -E '^(RECEIVER|DECODER|NET|JSON)_OPTIONS' /etc/default/readsb

echo "== tar1090 reads readsb's JSON (the package defaults to dump1090's /run/dump1090)"
sed -i 's|^SOURCE_DIR=.*|SOURCE_DIR=/run/readsb|' /etc/default/tar1090
sed -i 's|/run/dump1090|/run/readsb|g' /etc/lighttpd/conf.d/tar1090.conf
grep '^SOURCE_DIR' /etc/default/tar1090

echo "== lighttpd: tar1090, bound to 127.0.0.1"
CONF=/etc/lighttpd/lighttpd.conf
cp -n "$CONF" "$CONF.orig"
if ! grep -q 'conf.d/tar1090.conf' "$CONF"; then
  cat >> "$CONF" <<'EOF'

# ADS-B map (tar1090), added by adsb-setup.sh
server.bind = "127.0.0.1"
server.modules += ("mod_alias", "mod_redirect", "mod_setenv")
include "conf.d/tar1090.conf"
EOF
fi
lighttpd -tt -f "$CONF"

echo "== auto_rx (radiosondes): system Python (the package's service expects a venv that does not exist)"
mkdir -p /etc/systemd/system/auto_rx.service.d
cat > /etc/systemd/system/auto_rx.service.d/system-python.conf <<'EOF'
[Service]
ExecStart=
ExecStart=/usr/bin/python3 /opt/radiosonde_auto_rx/auto_rx/auto_rx.py -t 0
Restart=on-failure
EOF
CFG=/opt/radiosonde_auto_rx/auto_rx/station.cfg
cp -n "$CFG" "$CFG.orig"
# The dongle, the position if given, no upload to SondeHub (enable it there with your call sign if you want)
sed -i -E "0,/^device_idx = .*/s//device_idx = $SERIAL/" "$CFG"
[ -n "$LAT" ] && sed -i -E "s/^station_lat = .*/station_lat = $LAT/; s/^station_lon = .*/station_lon = $LON/" "$CFG"
sed -i -E 's/^sondehub_enabled = .*/sondehub_enabled = False/' "$CFG"
grep -E '^(device_idx|station_lat|station_lon|sondehub_enabled)' "$CFG" | head -5
systemctl daemon-reload

echo "== services"
# readsb n'est pas lancé au démarrage : une seule clé, le menu radio (SUPER + D) le démarre et l'arrête.
# Pour l'ADS-B en permanence : systemctl enable readsb
systemctl enable --now tar1090 lighttpd
systemctl start readsb
# Receiver position, for the range rings and distances
if [ -n "$LAT" ]; then
  readsb-set-location "$LAT" "$LON"
  grep -o -- '--lat [^ ]* --lon [^ ]*\|--lon [^ ]* --lat [^ ]*' /etc/default/readsb
fi
sleep 5
systemctl --no-pager --lines=0 status readsb tar1090 lighttpd | grep -E '^\S|Active:'
curl -s -o /dev/null -w "tar1090: HTTP %{http_code}\n" http://127.0.0.1/tar1090/
curl -s -o /dev/null -w "aircraft.json: HTTP %{http_code}\n" http://127.0.0.1/tar1090/data/aircraft.json

echo "== ACARS Hub: Docker image (the radio menu creates and starts the container)"
systemctl start docker
docker pull ghcr.io/sdr-enthusiasts/docker-acarshub:latest | tail -2
