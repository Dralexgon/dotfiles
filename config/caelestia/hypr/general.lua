-- Monitor, animations, rendering and input (keyboard layouts, mouse)

hl.monitor({
    output = "DP-1", -- your monitor name, use hyprctl monitors
    mode = "3840x2160@164.99Hz",
    -- mode = "3840x2160@60Hz",
    position = "0x0",
    scale = 1.5
})

-- Overshoot curve ("easeOutBack"): goes past 1.0, then settles back
hl.curve("windowPop", {
    type = "bezier",
    points = { { 0.34, 1.56 }, { 0.64, 1 } }
})

hl.animation({
    leaf = "windowsIn",
    enabled = true,
    speed = 4.5,
    bezier = "windowPop",
    style = "popin 50%"
})

hl.animation({
    leaf = "windowsOut",
    enabled = true,
    speed = 1.49,
    bezier = "linear",
    style = "popin 55%"
})

hl.config({
    xwayland = {
        force_zero_scaling = true -- avoid pixelated game when using scale = 1.5 on monitors
    }
})

-- Don't switch DP-1 to HDR when a fullscreen app asks for it (VSCodium on SUPER + F did): the monitor
-- changes mode, goes black for a few seconds and shows its "HDR" popup
hl.config({
    render = {
        cm_auto_hdr = 0
    }
})

-- Keyboard layouts: en, en_international, fr. SUPER + Space rolls between them (bind below).
-- Not the xkb option grp:win_space_toggle: xkb fires it on top of the Hyprland binds,
-- and binds made by xkb are invisible to `hyprctl binds` (and keybinds-viewer)
-- us must stay the FIRST layout: Hyprland also matches binds against the first layout's keysyms,
-- which is what keeps the QWERTY-written binds (SUPER + 1, Slash...) working while typing in fr.
-- The laptop (AZERTY keyboard) just switches to fr (index 2) at startup instead.
local function read_hostname()
    local file = io.open("/etc/hostname", "r")
    if not file then return "" end
    local name = file:read("*l") or ""
    file:close()
    return name
end

-- A video wallpaper doesn't survive a logout: play it again if it is still the wallpaper (tools/video-wallpaper)
hl.on("hyprland.start", function()
    hl.exec_cmd("video-wallpaper restore")
end)

if read_hostname() == "nixos-gray-laptop" then
    hl.on("hyprland.start", function()
        hl.exec_cmd("hyprctl switchxkblayout all 2")
    end)
end

hl.config({
    input = {
        sensitivity = -0.3, -- -0.3, -- -0.1,
        kb_layout = "us,us,fr",
        kb_variant = ",intl,",
        kb_options = ""
    }
})

hl.bind("SUPER + Space", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { description = "Next keyboard layout" })
