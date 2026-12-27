-- My Hyprland config, loaded by Caelestia after its own (~/.config/hypr/hyprland.lua).
-- Split into hypr/*.lua: Caelestia adds ~/.config/caelestia/?.lua to the Lua path, so
-- require("hypr.binds") loads hypr/binds.lua. Caelestia's kb* variables are in hypr-vars.lua.
require("hypr.general")  -- monitor, animations, input, keyboard layouts
require("hypr.rules")    -- window rules
require("hypr.binds")    -- my binds and the rules of the apps they start
require("hypr.plugins")  -- cursortrail, windowfx, gtkblur, cursorfx, hyprliquid, hyprexpo / hyprtasking
require("hypr.rices")    -- RICES: set_rice(), SUPER + SHIFT + R
