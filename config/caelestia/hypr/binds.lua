-- My binds, with the window rules of the apps they start. Caelestia's own binds are set through
-- the kb* variables in hypr-vars.lua. nixcfg's Keybinds tab reads the hl.bind calls of every hypr/*.lua file

-- SUPER + I shows nixcfg (its special workspace), or hides it when it is shown. Without a window
-- yet it starts one there, like Caelestia's special workspaces (tools/nixcfg/src/window.rs does the same)
hl.bind("SUPER + I", function()
    local active = hl.get_active_special_workspace()
    if active and active.name == "special:nixcfg" then
        return hl.dispatch(hl.dsp.workspace.toggle_special("nixcfg"))
    end
    for _, window in ipairs(hl.get_windows() or {}) do
        if window.class == "nixcfg" then
            if window.workspace and window.workspace.name == "special:nixcfg" then
                hl.dispatch(hl.dsp.focus({ workspace = "special:nixcfg" }))
            end
            return hl.dispatch(hl.dsp.focus({ window = "address:" .. window.address }))
        end
    end
    hl.dispatch(hl.dsp.focus({ workspace = "special:nixcfg" }))
    hl.dispatch(hl.dsp.exec_cmd("kitty --class nixcfg --title nixcfg nixcfg", { workspace = "special:nixcfg" }))
end, { description = "nixcfg (show / hide)" })

-- Nova (voice AI companion, ~/dev/ai/nova): a Quickshell overlay driven by her own backend
-- SUPER + A opens Nova, then switches her between full screen and the mini orb (top right)
hl.bind("SUPER + A",
    hl.dsp.exec_cmd("sh -c 'curl -sf -X POST http://127.0.0.1:8765/api/toggle || exec ~/dev/ai/nova/run.sh'"),
    { description = "Nova (open / toggle)" })

-- F8 talks to Nova from anywhere, like Space in her window: hold it and she sends when
-- you let go, or tap it and she listens until the next press (the logic is in Nova.ptt())
hl.bind("F8", hl.dsp.exec_cmd("curl -s -X POST http://127.0.0.1:8765/api/talk-down"),
    { description = "Talk to Nova (tap or hold)" })
hl.bind("F8", hl.dsp.exec_cmd("curl -s -X POST http://127.0.0.1:8765/api/talk-up"), { release = true })

-- SUPER + SHIFT + Return opens kitty with the plain kitty.conf colours (SUPER + Return uses the Caelestia scheme)
hl.bind("SUPER + SHIFT + Return", hl.dsp.exec_cmd("kitty"), { description = "Kitty (plain colours)" })

-- SUPER + ALT + C opens Claude Code in kitty, in ~/dotfiles (trusted, unlike ~, so no trust prompt every time).
-- A shell stays open after Claude exits. SUPER + C is Caelestia's editor bind (VSCodium, hypr-vars.lua)
-- Claude's colours (orange on warm dark) from config/kitty/claude.conf, on top of kitty.conf. Its own class
-- keeps it out of the kitty rules (and the liquid glass one in plugins.lua) and lets the rule below make it fully opaque
hl.bind("SUPER + ALT + C",
    hl.dsp.exec_cmd(
        [[kitty --class claude --config ~/.config/kitty/kitty.conf --config ~/.config/kitty/claude.conf --directory ~/dotfiles bash -lc 'claude; exec bash']]),
    { description = "Claude Code" })

-- SUPER + CTRL + C: the same, but Claude Code on nixos-server (in its ~/dotfiles), over SSH through the
-- tailnet (100.98.137.62, so it also works away from the cable). A remote shell stays open after Claude exits.
-- config/kitty/claude-server.conf on top adds a teal frame inside the window, to tell it from the tower's
hl.bind("SUPER + CTRL + C",
    hl.dsp.exec_cmd(
        [[kitty --class claude --title "claude @ server" --config ~/.config/kitty/kitty.conf --config ~/.config/kitty/claude.conf --config ~/.config/kitty/claude-server.conf ssh -t alex@100.98.137.62 "cd ~/dotfiles && claude; exec bash -l"]]),
    { description = "Claude Code (server)" })

-- No transparency for the Claude window: overrides Caelestia's 0.95 opacity on every window (active / inactive).
-- Caelestia's rule matches `fullscreen = false`, which makes it dynamic: Hyprland re-applies it whenever the
-- window state changes (kitty's maximize request right after mapping, focus...), after our static class rule,
-- so the window randomly ended up at 0.95. Matching `fullscreen = false` here too makes this rule dynamic as
-- well, re-applied in the same pass and after Caelestia's, so it always wins
hl.window_rule({
    match = {
        class = "^(claude)$",
        fullscreen = false
    },
    opacity = "1.0 override"
})
hl.window_rule({
    match = {
        class = "^(claude)$"
    },
    no_blur = true,
    fullscreen_state = 0 -- like the kitty rule below: kitty asks to be maximized
})

-- Region screenshots. Caelestia's dots still bind these to the shell's old caelestia:screenshot(Freeze)
-- shortcuts, which no longer exist (turned off in hypr-vars.lua). Once upstream's
-- hypr/hyprland/keybinds.lua uses `caelestia screenshot region`, remove both
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("caelestia screenshot region --edit"),
    { description = "Screenshot a region (annotate, copy or save)" })
hl.bind("SUPER + SHIFT + ALT + S", hl.dsp.exec_cmd("caelestia screenshot region --clipboard"),
    { description = "Screenshot a region to the clipboard" })

-- Screen recording, same story: the dots call `caelestia record [-s|-r]`, now subcommands.
-- Each one starts a recording, or stops the current one
hl.bind("CTRL + ALT + R", hl.dsp.exec_cmd("caelestia record toggle"),
    { description = "Record the screen (start / stop)" })
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("caelestia record toggle --sound"),
    { description = "Record the screen with sound (start / stop)" })
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd("caelestia record toggle region"),
    { description = "Record a region (start / stop)" })

-- SUPER + / shows the keyboard with all these shortcuts (tools/keybinds-viewer). The descriptions given
-- to hl.bind are the names it shows; Caelestia's own binds are named from their kb* variables
hl.bind("SUPER + Slash", hl.dsp.exec_cmd("keybinds-viewer"), { description = "Keyboard shortcuts" })

hl.window_rule({
    name = "no-kitty-fullscreen",
    match = {
        class = "^kitty$"
    },
    fullscreen_state = 0
})
