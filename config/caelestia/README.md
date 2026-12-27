# Caelestia

My [Caelestia](https://github.com/caelestia-dots) + Hyprland setup. `install.sh` links this folder to
`~/.config/caelestia`, so edits apply without a rebuild (`hyprctl reload` for the Lua files).

| Path | What | Read by |
|---|---|---|
| `shell.json` | shell settings (bar, launcher, dashboard...) | Caelestia shell |
| `monitors/<output>/shell.json` | per-monitor overrides of `shell.json` | Caelestia shell |
| `config.json` | CLI settings: icon themes, the scheme post-hook | `caelestia` CLI (caelestia-lib) |
| `cli.json` | the `chat` toggle (SUPER + D) | Caelestia's Hyprland config (`hypr/utils/functions.lua`) |
| `user-config.fish` | fish additions (`rice <name>`) | Caelestia's fish config |
| `hypr-vars.lua` | overrides of Caelestia's `kb*` / app variables (`~/.config/hypr/variables.lua`) | Caelestia's `hyprland.lua` |
| `hypr-user.lua` | my Hyprland config: only `require`s the modules below | Caelestia's `hyprland.lua` |
| `hypr/general.lua` | monitor, animations, rendering, input and keyboard layouts | `hypr-user.lua` |
| `hypr/rules.lua` | window rules | `hypr-user.lua` |
| `hypr/binds.lua` | my binds, with the rules of the apps they start | `hypr-user.lua` |
| `hypr/plugins.lua` | cursortrail, windowfx, gtkblur, cursorfx, hyprliquid, hyprexpo / hyprtasking (`tools/hypr-*`) | `hypr-user.lua` |
| `hypr/rices.lua` | the Hyprland side of the rices: `set_rice()`, SUPER + SHIFT + R | `hypr-user.lua` |
| `rices/` | one JSON file per rice, and their wallpapers ([README](rices/README.md)) | `hypr/rices.lua`, `tools/rice-picker` |
| `schemes/` | fixed colour schemes (petals, vampire) | read by caelestia-lib from `~/.config/caelestia/schemes` |
| `scripts/apply-scheme.sh` | scheme post-hook: icon theme, GTK / Qt colour scheme, Nautilus restart. Logs to `~/.local/state/caelestia/apply-scheme.log` | `config.json` |
| `scripts/recolor-folders.py` | recolours the Yaru folders to the scheme's primary (`caelestia-recolor-folders`) | built by `caelestia.nix` |
| `scripts/restart-nautilus.py` | restarts Nautilus and puts its windows back | `apply-scheme.sh` |

## Lua modules

Caelestia adds `~/.config/caelestia/?.lua` to the Lua path, so `require("hypr.binds")` loads
`hypr/binds.lua`. A new module only needs a `require` line in `hypr-user.lua`. nixcfg's Keybinds tab
reads the `hl.bind` calls of every `hypr/*.lua` file.

Hyprland runs the config twice (plugins load in between): a plugin's keys don't exist on the first pass,
so guard them with `pcall` or `if hl.plugin.<name>` (see `hypr/plugins.lua`), otherwise the error
stops the rest of that module and of the modules required after it.

## Not here

The shell patches (petals lock screen, launcher icons without cache) are build inputs, not config:
they live in [`nixos/modules/desktop/caelestia/`](../../nixos/modules/desktop/caelestia).
