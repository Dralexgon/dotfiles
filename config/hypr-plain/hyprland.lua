-- Plain Hyprland, without Caelestia: the "hyprland" desktop (nixos/modules/desktop/hyprland.nix).
-- Its login session ("Hyprland (plain)") starts Hyprland with this file instead of ~/.config/hypr,
-- which is Caelestia's. Everything is in this one file, the other configs sit next to it.
--
-- waybar (bar), rofi (launcher), swaync (notifications), awww (wallpaper, wallpaper.sh),
-- hyprlock (lock screen), wlogout (logout menu), clipse (clipboard), hyprshot (screenshots).

local dir = os.getenv("HOME") .. "/.config/hypr-plain"

local terminal = "kitty"
local fileManager = "nautilus --new-window"
local menu = "pkill rofi || rofi -show drun -show-icons"

-------------------
-- Monitors
-------------------

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- The tower's 4K screen (same as config/caelestia/hypr/general.lua)
hl.monitor({ output = "DP-1", mode = "3840x2160@164.99Hz", position = "0x0", scale = 1.5 })

-------------------
-- Autostart
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar -c " .. dir .. "/waybar/config.jsonc -s " .. dir .. "/waybar/style.css")
    hl.exec_cmd("swaync")
    hl.exec_cmd(dir .. "/wallpaper.sh init")
    hl.exec_cmd("clipse -listen")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
end)

-------------------
-- Environment
-------------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("SDL_VIDEODRIVER", "wayland,x11")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-------------------
-- Look and feel
-------------------

hl.config({
    general = {
        layout        = "dwindle",
        gaps_in       = 5,
        gaps_out      = 10,
        border_size   = 2,
        resize_on_border = true,
        col           = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
    },

    decoration = {
        rounding         = 10,
        active_opacity   = 1.0,
        inactive_opacity = 0.95,
        blur             = {
            enabled           = true,
            size              = 7,
            passes            = 3,
            ignore_opacity    = true,
            new_optimizations = true,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo   = true,
        force_default_wallpaper = 0,
    },

    xwayland = {
        force_zero_scaling = true, -- games not pixelated with scale 1.5
    },

    render = {
        cm_auto_hdr = 0, -- see config/caelestia/hypr/general.lua
    },
})

hl.curve("windowPop", { type = "bezier", points = { { 0.34, 1.56 }, { 0.64, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.5, bezier = "windowPop", style = "popin 50%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "linear", style = "popin 80%" })

-------------------
-- Input
-------------------

-- Same layouts as Caelestia: us first, so the QWERTY-written binds work in every layout
hl.config({
    input = {
        kb_layout    = "us,us,fr",
        kb_variant   = ",intl,",
        follow_mouse = 1,
        sensitivity  = -0.3,
        touchpad     = {
            natural_scroll       = true,
            disable_while_typing = true,
        },
    },
})

-------------------
-- Window rules
-------------------

-- clipse (SUPER + P) floats in its own kitty
hl.window_rule({
    match = { class = "^(clipse)$" },
    float = true,
    size = { 622, 652 },
    center = true,
})

hl.window_rule({
    match = { class = "^(org.pulseaudio.pavucontrol|nm-connection-editor)$" },
    float = true,
    center = true,
})

-------------------
-- Keybinds
-------------------

local function bind(key, action, description, flags)
    flags = flags or {}
    flags.description = description
    hl.bind(key, action, flags)
end

local exec = hl.dsp.exec_cmd

-- Apps
bind("SUPER + Return", exec(terminal), "Terminal")
bind("SUPER + E", exec(fileManager), "File manager")
bind("SUPER + D", exec(menu), "App launcher")
bind("SUPER + P", exec("kitty --class clipse -e clipse"), "Clipboard history")
bind("SUPER + N", exec("swaync-client -t -sw"), "Notifications")
bind("SUPER + Space", exec("hyprctl switchxkblayout all next"), "Next keyboard layout")

-- Session
bind("SUPER + L", exec("hyprlock -c " .. dir .. "/hyprlock.conf"), "Lock")
bind("SUPER + O", exec("wlogout"), "Logout menu")
bind("CTRL + ALT + Delete", exec("uwsm stop"), "Log out")

-- Wallpaper (awww: the rices' wallpapers and ~/Pictures/Wallpapers)
bind("SUPER + W", exec(dir .. "/wallpaper.sh next"), "Next wallpaper")

-- Screenshots
bind("Print", exec("hyprshot -m output"), "Screenshot of the screen")
bind("SUPER + SHIFT + S", exec("hyprshot -m region"), "Screenshot of a region")

-- Windows
bind("SUPER + SHIFT + Q", hl.dsp.window.close(), "Close window")
bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Fullscreen")
bind("SUPER + V", hl.dsp.window.float(), "Toggle floating")
bind("SUPER + mouse:272", hl.dsp.window.drag(), "Move window", { mouse = true })
bind("SUPER + mouse:273", hl.dsp.window.resize(), "Resize window", { mouse = true })

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    bind("SUPER + " .. dir, hl.dsp.focus({ direction = dir }), "Focus " .. dir)
    bind("SUPER + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }), "Move window " .. dir)
end

-- Workspaces (SUPER + 0 is workspace 10)
for i = 1, 10 do
    local key = tostring(i % 10)
    bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }), "Workspace " .. i)
    bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move window to workspace " .. i)
end
bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }), "Next workspace")
bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }), "Previous workspace")

-- Volume
local locked = { locked = true }
local locked_repeating = { locked = true, repeating = true }
bind("XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), "Mute", locked)
bind("XF86AudioMicMute", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), "Mute the mic", locked)
bind("XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), "Volume up", locked_repeating)
bind("XF86AudioLowerVolume", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), "Volume down", locked_repeating)
