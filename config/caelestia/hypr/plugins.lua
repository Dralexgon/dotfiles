-- Hyprland plugins: pointer trail, window and pointer effects, liquid glass, workspace overview
-- (all from tools/hypr-*, installed by nixos/modules/desktop/caelestia.nix). Their looks are set by the rice (rices.lua)

-- Mouse pointer trail, a Hyprland plugin (tools/hypr-cursortrail, installed by nixos/modules/desktop/caelestia.nix).
-- Follows the Caelestia scheme and hides in game mode. Tunable with
-- hl.config({ plugin = { cursortrail = { width = 8, life_ms = 220, color = 0 } } })
hl.plugin.load("/etc/hypr/plugins/cursortrail.so")
-- Its colour is set by the rice (hypr/rices.lua)

-- Closing / opening window animations, a Hyprland plugin (tools/hypr-windowfx, installed by
-- nixos/modules/desktop/caelestia.nix). It replaces windowsOut / windowsIn for those windows and stays off in game mode.
--  petals: closing windows shatter into petals blown away by the wind, opening ones assemble from petals.
--  blood:  closing windows shrink to nothing at their centre and burst into blood droplets (cursorfx's
--          drops); opening windows pop in from 50% (like windowsIn), then drops drip off their edges.
--  blood-legacy: blood runs down closing windows, then they splash away in droplets; opening windows
--          rise from the drops and the blood runs off them.
-- Switch live with hyprctl eval 'hl.config({ plugin = { windowfx = { style = "petals" } } })'   (petals | blood | blood-legacy | off)
-- Tunable with hl.config({ plugin = { windowfx = { max_pieces = 240, open = 1, open_duration_ms = 900,
-- open_spread_ms = 280, open_delay_ms = 60, open_refresh_ms = 80, open_speed = 1.0,
-- size = 44, duration_ms = 1700, spread_ms = 380, wind_x = 1.0, wind_y = -0.45, wind_strength = 750, tint = 0.3, color = 0,
-- blood_color = 0xFF8A0012, blood_size = 0 (0 = cursorfx's size), blood_close_ms = 120, blood_open_ms = 450,
-- blood_drops = 40, blood_drips = 1.0, blood_gravity = 1600, blood_splat = 1, blood_splat_ms = 1600,
-- blood_legacy_size = 18, blood_legacy_max_drops = 1500, blood_legacy_duration_ms = 1000, blood_legacy_spread_ms = 420,
-- blood_legacy_gravity = 1900 } } })
hl.plugin.load("/etc/hypr/plugins/windowfx.so")

-- Blood. open_speed only speeds up the petals' opening; the hidden wait before an opening window shows
-- and its snapshot refresh are halved for both styles (60 / 80 ms).
-- The plugin's keys do not exist on the first config pass (see the hyprexpo note below), and windowfx has
-- no hl.plugin.windowfx table to test, so pcall keeps the error from aborting the rest of this file
pcall(hl.config, {
    plugin = {
        windowfx = {
            open_speed = 2.0,
            open_delay_ms = 30,
            open_refresh_ms = 40
        }
    }
})

-- Blur behind GTK4 windows, a Hyprland plugin (tools/hypr-gtkblur, installed by nixos/modules/desktop/caelestia.nix):
-- since GTK 4.24 Hyprland skips it for the apps that do not ask for a blur region. No config
hl.plugin.load("/etc/hypr/plugins/gtkblur.so")

-- Petals, blood drops or images thrown behind the mouse pointer, a Hyprland plugin (tools/hypr-cursorfx,
-- installed by nixos/modules/desktop/caelestia.nix). Stays off in game mode. Switch live with
-- hyprctl eval 'hl.config({ plugin = { cursorfx = { style = "blood" } } })'   (petals | blood | image | off)
-- Tunable with hl.config({ plugin = { cursorfx = { style = "petals", image = "~/Pictures/bat.png", density = 5,
-- size = 14, life_ms = 1400, max_particles = 400, color = 0, blood_color = 0xFF8A0012, splat_ms = 1600 } } })
-- (wrap it in pcall like windowfx above: the keys do not exist on the first config pass)
hl.plugin.load("/etc/hypr/plugins/cursorfx.so")
-- Its style is set by the rice (hypr/rices.lua)

-- Liquid Glass / Acrylic / Mica window effects, a Hyprland plugin (tools/hypr-liquid, installed by
-- nixos/modules/desktop/caelestia.nix). Options: https://github.com/zaregototsukai/hyprliquid#configuration
-- hl.plugin.load("/etc/hypr/plugins/hyprliquid.so")
-- Unknown rule keys abort the file before the plugin is loaded (see the hyprexpo note below)
if hl.plugin.hyprliquid then
    hl.window_rule({
        name = "kitty-liquid-glass",
        match = {
            class = "^kitty$"
        },
        no_blur = true,                                             -- the glass refracts the sharp background (blur hides the effect)
        ["hyprliquid:effect"] = "liquid_glass",                     -- or acrylic, acrylic_thin, mica, mica_alt, aero
        ["hyprliquid:tint_color"] = "rgba(0x14, 0x0c, 0x1e, 0.45)", -- dark violet, keeps text readable
        ["hyprliquid:highlight_style"] = 2,                         -- top-left and bottom-right edges
        ["hyprliquid:glass_dispersion"] = true
    })
end

-- Workspace overview on SUPER + Tab: hyprtasking when it builds against the current Hyprland
-- (it often lags behind), else hyprexpo (tools/hypr-expo). Both are installed by nixos/modules/desktop/caelestia.nix.
local HYPRTASKING = "/etc/hypr/plugins/hyprtasking/libhyprtasking.so"
local function file_exists(path)
    local file = io.open(path, "r")
    if file then
        file:close()
    end
    return file ~= nil
end
-- only one of them: both take over the workspace rendering
local use_hyprtasking = file_exists(HYPRTASKING)
hl.plugin.load(use_hyprtasking and HYPRTASKING or "/etc/hypr/plugins/hyprexpo.so")

hl.bind("SUPER + Tab", function()
    if hl.plugin.hyprtasking then
        hl.plugin.hyprtasking.toggle("cursor")
    elseif hl.plugin.hyprexpo then
        hl.plugin.hyprexpo.expo("toggle") -- click a workspace (or SUPER + Tab again) to go there
    end
end, { description = "Workspace overview" })

-- Plugins load after the config runs, then Hyprland runs it again: on the first pass the plugin's
-- config keys and functions do not exist yet (and an unknown key aborts the rest of this file)
if hl.plugin.hyprexpo then
    hl.config({
        plugin = {
            hyprexpo = {
                columns = 3,
                gap_size = 5,
                bg_col = 0xff111111,
                workspace_method = "center current", -- or "first 1"
                skip_empty = 0                       -- 1: only workspaces that exist
            }
        }
    })
    -- 4-finger swipe up on a trackpad (3 fingers up/down and 4 down/horizontal are Caelestia's)
    hl.plugin.hyprexpo.gesture(4, "up")
end
