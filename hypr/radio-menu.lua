-- Radio menu (archSDR): SUPER + D. Loaded from ~/.config/hypr/hyprland.lua by install.sh
hl.bind("SUPER + D", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/radio-menu"))
-- Terminal qui demande le mot de passe sudo pour readsb / auto_rx : flottant, centré
hl.window_rule({
    name   = "radio-sudo",
    match  = { class = "^(radio-sudo)$" },
    float  = true,
    center = true,
    size   = "(monitor_w*0.4) (monitor_h*0.25)",
})
-- Résultat du scanner de bande (feh) : flottant pour voir toute l'image
hl.window_rule({
    name  = "radio-scan",
    match = { title = "^(Radio · scan)$" },
    float = true,
})
