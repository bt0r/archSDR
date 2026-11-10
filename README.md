# archSDR

A software-defined radio menu for **Hyprland** on **Arch Linux / EndeavourOS** (made with HyDE): one
shortcut, `SUPER + D`, opens a rofi menu of radio apps grouped by use, frees the RTL-SDR dongle
before each launch and wires the audio decoders to the SDR. It is the desktop-PC sibling of
[uBonsole](https://github.com/bt0r/uBonsole) (ClockworkPi uConsole). The menu is in French.

| Group | Apps |
|---|---|
| Aircraft & ships | ADS-B map (readsb + tar1090), ACARS (acarsdec), VDL2 (dumpvdl2), ACARS Hub (Docker), airband voice (RTLSDR-Airband), AIS (AIS-catcher) |
| Receivers | GQRX, SDR++, DAB+ (welle.io), band scanner (rtl_power heatmap), listen to the signal |
| Satellites & weather | SatDump, Gpredict, radiosondes (radiosonde_auto_rx) |
| Amateur radio | APRS (direwolf, terrestrial or ISS), FT8 / FT4 (WSJT-X), JS8Call, SSTV (QSSTV), Morse / RTTY / NAVTEX (fldigi) |
| Sensors | 433 MHz (rtl_433) |

Everything decodes locally and listens on 127.0.0.1 only. Nothing is uploaded: AIS-catcher runs with
`-X off`, PSK Reporter / APRS spotting are off in WSJT-X and JS8Call, SondeHub upload is off in auto_rx.

## Install

```bash
bash system/packages.sh                                   # radio apps (pacman + AUR, with yay)
sudo bash system/radio-setup.sh --serial <SN> --lat <deg> --lon <deg>   # services, see below
./install.sh                                              # the menu, for your user
```

- `packages.sh`: prebuilt packages first (official repositories, chaotic-aur when enabled), then AUR
  builds. Several AUR packages have few votes: read their PKGBUILD when yay offers it.
- `radio-setup.sh` (root, safe to run again):
  - readsb can open the dongle (group `rtlsdr`), uses the given serial (`rtl_test -t`), network ports
    on 127.0.0.1; it is **not** started at boot (one dongle: the menu starts and stops it). For
    ADS-B all the time: `systemctl enable readsb`.
  - tar1090 reads readsb's JSON (`/run/readsb`; the package expects dump1090's `/run/dump1090`),
    served by lighttpd bound to 127.0.0.1: <http://localhost/tar1090/>.
  - auto_rx: systemd override to use the system Python (the AUR service expects a missing venv),
    dongle, position, SondeHub off.
  - `--lat` / `--lon` are optional (range rings, distances). Original files are kept as `*.orig`.
  - pulls the ACARS Hub image when Docker is installed.
- `install.sh`: scripts in `~/.local/bin`, settings in `~/.config/radio-menu`, and
  `~/.config/hypr/radio-menu.lua` loaded from `hyprland.lua` (Lua config, backup `hyprland.lua.bak-radio`).
  Colors come from HyDE's `~/.config/rofi/theme.rasi`; a default palette is written without HyDE.

## Using it

- **One app per dongle**: the menu stops what holds the dongle before starting another app; "Tout
  arrêter" frees everything and stops ACARS Hub. With several dongles, it asks which one to use.
- **Services** (readsb, auto_rx): without a polkit agent, a small floating terminal asks for the
  `sudo` password to start or stop them.
- **Audio modes** (FT8 / FT4, JS8Call, SSTV, fldigi): `rtl_fm` demodulates into a PipeWire virtual
  cable (`radio-audio`), which is the default input while the mode runs; the decoders' audio input
  is written before they start. "Écouter le signal" plays it on the speakers too.
- **HF** (below 24 MHz): the RTL-SDR Blog V4 uses its built-in upconverter; other R820T dongles use
  direct sampling (`rtl_fm -E direct2`). The band scanner needs the V4 below 24 MHz.
- **Airband**: the first start asks for your local frequencies and writes
  `~/.config/radio-menu/rtl_airband.conf` (edit it to change them).
- **ACARS Hub**: the container is created on first use (system time zone, tar1090 for the map), data
  in `~/.local/share/acarshub`, web view on <http://localhost:8080>.
- **Settings** (optional) in `~/.config/radio-menu/radio.conf`: `SDR_DEVICE` (index or serial
  preselected), `SDR_GAIN` (40), `TAR1090_URL`, `AUTORX_URL`, `TERMINAL` (kitty).

## Layout

```
bin/radio-menu               the menu
bin/radio-audio              PipeWire virtual audio cable (start, stop, listen)
bin/radio-scan               band scanner: rtl_power sweep, strongest signals, heatmap (feh)
config/radio-menu/           rofi theme, direwolf receive-only config
hypr/radio-menu.lua          SUPER + D and window rules (Hyprland Lua config)
system/packages.sh           radio apps (pacman + AUR)
system/radio-setup.sh        readsb, tar1090, lighttpd, auto_rx, ACARS Hub image
```

## License

MIT
