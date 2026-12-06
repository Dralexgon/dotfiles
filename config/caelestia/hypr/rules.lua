-- Window rules (the rules for the apps started from a bind are next to their bind in binds.lua)

hl.window_rule({
    match = {
        class = "^(Albion-Online)$"
    },
    float = true,
    size = { 3840, 1620 }
})

-- nixcfg (kitty --class nixcfg) floats centered above windows, like Caelestia settings but a bit smaller
-- (nixcfg-legacy is its old Python version, nix run ~/dotfiles#nixcfg-legacy)
hl.window_rule({
    match = {
        class = "^(nixcfg|nixcfg-legacy)$"
    },
    float = true,
    size = "(monitor_w*0.75) (monitor_h*0.75)",
    center = true,
    fullscreen_state = 0 -- kitty asks to be maximized, which would override the size
})

-- nixcfg lives on its own special workspace, so it is hidden and shown again (SUPER + I, its tray
-- icon, Escape in nixcfg) instead of closed and reopened: showing it is instant, no new kitty
hl.window_rule({
    match = {
        class = "^(nixcfg)$"
    },
    workspace = "special:nixcfg"
})

-- rgbfx (its GTK window) floats centered like nixcfg
hl.window_rule({
    match = {
        class = "^(dev\\.dralexgon\\.rgbfx)$"
    },
    float = true,
    size = "(monitor_w*0.6) (monitor_h*0.6)",
    center = true,
    fullscreen_state = 0
})

-- keybinds-viewer (SUPER + /, tools/keybinds-viewer) floats centered like nixcfg, a bit bigger for the keyboard
hl.window_rule({
    match = {
        class = "^(dev\\.dralexgon\\.KeybindsViewer)$"
    },
    float = true,
    size = "(monitor_w*0.8) (monitor_h*0.85)",
    center = true
})

-- rice-picker ("Rices" in the app launcher, tools/rice-picker) floats centered
hl.window_rule({
    match = {
        class = "^(dev\\.dralexgon\\.RicePicker)$"
    },
    float = true,
    size = "980 450",
    center = true
})

-- File pickers opened through the portal (browsers, Electron apps, flatpaks...) float at a fixed size.
-- Caelestia only sizes some dialog titles: "File Upload" (Zen) floats at the size it asks for, which can be bigger than the screen
hl.window_rule({
    match = {
        class = "^(xdg-desktop-portal-gtk)$"
    },
    float = true,
    size = "(monitor_w*0.5) (monitor_h*0.6)",
    center = true
})
