# AGENTS.md

Notes for coding agents (and me) working in this repo. The user-facing docs are in `README.md`.
Who I am and how to address me: `~/AGENTS.md`.

## Layout

- `flake.nix`: one `nixosConfiguration` per directory in `nixos/hosts/` (new host dirs must be git-added). Extra per-host modules go in `hostModules` (the towers get `${inputs.private}/nixos` there: the portal (`portal.nix`, Alex's portal, which launches life-manager) lives in `~/dotfiles-private/nixos/`, through the lazy `private` input, `git+file:///home/alex/dotfiles-private`; commit there, then `nix flake update private`). Local inference (llama-swap, the model list, llama.cpp / sd.cpp) is `~/dev/ai/hearth-inference`'s `module.nix`, imported by `nixos/modules/personal/llm.nix` through the lazy `hearth-inference` input (`git+file`: commit there, then `nix flake update hearth-inference`). The host's user is `nixos/hosts/<host>/username` (written by `install.sh`), `alex` when missing, given to modules as `username`. Also the `nixcfg` / `rgbfx` apps and dev shells.
- `nixos/core.nix`: shared base config, imported by every host.
- `nixos/hosts/<host>/configuration.nix`: per-host config. Modules are toggled by commenting their import line out (that's also what `nixcfg` edits, so keep that format).
- `nixos/modules/`: optional modules (`desktop/`, `dev/`, `gaming/`, `school/`, `ricing/`, `personal/` are groups; `personal/` holds what only makes sense on my own machines: database-viewer, llm, llm-funnel, nova, voice-changer).
- `nixos/home/`: user config (nvf Neovim).
- `config/`: dotfiles, symlinked into `$HOME` by `install.sh` (`bash` -> `~/.bashrc`, `ssh` -> `~/.ssh/config`, `clang-format` -> `~/.clang-format`, `claude/statusline.sh` -> `~/.claude/statusline.sh` (Claude Code's status line, naming the machine), the rest -> `~/.config/<name>`).
- `config/hypr-plain/`: the plain Hyprland desktop (`desktop.enabled` `"hyprland"`, no Caelestia: waybar, rofi, swaync, awww (`wallpaper.sh`), hyprlock), started by its own login session with `--config ~/.config/hypr-plain/hyprland.lua`. The compositor itself, shared with caelestia, is `nixos/modules/desktop/hyprland/compositor.nix`.
- `config/caelestia/`: the Caelestia + Hyprland setup. Its `README.md` lists every file. `hypr-user.lua` only `require`s the modules of `hypr/`: `general`, `rules`, `binds`, `plugins` and `rices` (the **Rices**: `set_rice`). `hypr-vars.lua` overrides Caelestia's `kb*` variables. `schemes/` holds the fixed colour schemes, `scripts/` the scheme post-hook (`apply-scheme.sh`) and its helpers. The shell patches (petals lock screen, launcher icons) are in `nixos/modules/desktop/caelestia/`.
- `tools/`: my own programs and Hyprland plugins (each has a `default.nix`, most have a README).
- `themes/`, `icons/`: GRUB / Plymouth / SDDM / GTK themes and assets.
- `legacy-rices/`: git submodule with the old rices (not needed by the current setup).
- `recover.sh`: boot-repair notes (mount, `nixos-enter`, reinstall the bootloader). The old GNOME rices and scripts moved to [Dralexgon/legacy-rices](https://github.com/Dralexgon/legacy-rices).

## Conventions

- Every change to `~/.config` should live in this repo: if a file isn't here yet, add it under `config/` and symlink it.
- Prefer the declarative NixOS way. Rebuild with `sudo nixos-rebuild switch --flake ~/dotfiles#<hostname>` (current machine: `nixos-tower-RX9070XT-4Tssd`).
- Python tools (rice-picker, bat-swarm, petal-fall, keybinds-viewer, rgbfx...) run from the checkout when there is one, so editing them needs no rebuild; only `default.nix` changes do.
- Hyprland plugins in `tools/hypr-*` are built against `pkgs.hyprland`: rebuild after a Hyprland update.
- Rices are one JSON file each in `config/caelestia/rices/` (see its README): `set_rice()` in `hypr/rices.lua` does the Hyprland side, `rice-picker --apply` the rest. The rices' wallpapers live in `config/caelestia/rices/wallpapers/`, referenced relative to the rices folder (`wallpapers/<rice>.png`); credit the author in the rices README.
- Nothing personal goes in this public repo (real name, work/school email...): put it in the private `~/dotfiles-private` ([Dralexgon/dotfiles-private](https://github.com/Dralexgon/dotfiles-private)) and list it in its `links` file. `install.sh` (step 3, before the host setup so a cloned life-manager preselects its module; or `./install.sh --private` alone) clones it and runs its own `install.sh` (sourced in a subshell, so it can use `ask_yes_no` / `backup_and_link` in the current installer mode; it links the `links` files and does any other private setup): quietly when the current credentials can read it, after a yes/no + GitHub login when the machine isn't logged in, and not at all when logged in with another account. The git configs live there too. Git identity is `Dralexgon <dral3xgon@gmail.com>`, the only public email.
- `username` comes from `nixos/hosts/<host>/username` (default `alex`): use it instead of hardcoding `alex`.
- Commits: conventional style, e.g. `feat(rgbfx): ...`, `docs(todo): ...`. Mark a TODO item `[x]` with a short note of what was done.

## TODO

Every change to .config should change files in dotfiles. If not create a file here and create a symlink.

### IMPORTANT

- [x] Done: `flake.nix` now generates `nixosConfigurations` from every directory in `nixos/hosts/` (extra per-host modules go in `hostModules`), and install.sh git-adds the new host dir instead of patching flake.nix

Was: make this abstract or add it in the install script :
```
nixosConfigurations."nixos-tower-RX9070XT" = nixpkgs.lib.nixosSystem {
  # Main pc POWERFUL RX 9070 XT !!!
  inherit specialArgs;
  modules = [
    ./nixos/hosts/nixos-tower-RX9070XT/configuration.nix
    # inputs.boot-animation.nixosModules.default
  ];
};
```

### install.sh

- [x] install.sh will have 2 modes : an input one : asking for user input, example : yes/no and a TUI one : where they can select their choice with the arrows (this one will be the default)
- [x] To create a new configuration.nix, ask the user what hostname and username he wants. Then ask which module he wants to install 
- [x] Ask the user if they want to caelestia install
- [x] change razer keyboard color to the caelestia colors when changing wallpapers

### Keybinds

- [x] Add a read-only Keybinds tab to nixcfg : read the Caelestia defaults (`~/.config/hypr/variables.lua`) with my overrides from `config/caelestia/hypr-vars.lua` on top, and also list my own binds from `config/caelestia/hypr-user.lua` (`hyprctl binds` is useless here, every bind shows up as `__lua`)
- [ ] Look into a Keybinds page in the Caelestia settings (nexus) to view and edit the `kb*` variables, saving to `hypr-vars.lua` : check upstream for an existing issue/PR first, then propose it as a PR
  - Researched: shell#1679 (read-only page, closed unmerged), shell#1868 + caelestia#503 (cheatsheet, open), shell#1568 (maintainer: cheatsheet planned as an official plugin). Nothing upstream edits `kb*`. Next: ask in caelestia#501 / shell#1568 whether it belongs in core or the plugin before writing the PR
- [x] Fix `Super + D` : it only toggles Vesktop when it's already running, it should launch Vesktop if it isn't open yet (`chat` toggle in `config/caelestia/cli.json`: matches discord or vesktop windows, launches discord if installed, else vesktop)

### OneDrive

- [x] Write `config/onedrive/sync_list` (one OneDrive path per line, `/` = from the root, `!` = exclude) and symlink it to `~/.config/onedrive/sync_list` (not needed: the tower syncs everything, so no file, see `nixos/core.nix`; a selective list would go in `~/dotfiles-private`. The server's upload-only list is in `dotfiles-private/nixos/database.nix`)
- [x] First sync : `onedrive --sync --resync --dry-run` to check what gets downloaded, then without `--dry-run` (needed after every `sync_list` change) (done 2026-12-17 on the tower and the server)
- [x] Restart the service with `systemctl --user restart onedrive@onedrive` : the current one started before the login and stays idle (active and syncing on both machines)

### rgbfx

- [ ] Try `FPS = 60` in `tools/rgbfx/daemon.py` (smoother wave, plasma, audio visualiser) and measure the CPU cost of rgbfx + openrazer-daemon
- [ ] Draw frames straight through the kernel driver (`/sys/.../matrix_custom_frame` then `matrix_effect_custom`) instead of D-Bus through openrazer-daemon : less CPU, a few ms less latency, makes 60 fps cheap (the USB link caps it around ~100 fps anyway). Write a whole row at once instead of the per-key Python loop. Watch out for openrazer-daemon / Polychromatic overriding it
- [ ] Rust rewrite : only if the above isn't enough (would save ~2% CPU and ~45 MB RAM, but loses the run-from-checkout setup, and the GTK window would need gtk4-rs)
- [ ] Move the ring fans' splitter (or the pump + top fans chain) from D_LED2 to the empty D_LED1 header, so the fans stop sharing LEDs 0–19 (top fans out of sync, top fan 1 tied to the ring fans). Where the headers are: "To fix: the fans share LEDs" in `tools/rgbfx/README.md`. Then measure the fans again and update `tools/rgbfx/case.py`

### Cursor trail

- [x] Make the mouse pointer trail a Hyprland plugin (`tools/hypr-cursortrail`) : drawn in the compositor render pass, so it stays in sync with the pointer and no longer polls `cursorpos` over the socket

### Hyprland plugins

- [x] Try hyprliquid (for example on the kitty terminal): `tools/hypr-liquid`, Liquid Glass on kitty in `config/caelestia/hypr-user.lua`
  - The glass only bends the background near the edges, in a band as wide as the corner rounding (15 px by default, so it barely shows). For a stronger glass look, add `["hyprliquid:rounding_lua"] = 64` to the kitty rule: the normal `rounding` rule is capped at 20 in Lua
  - Keep `no_blur = true`: with Hyprland's blur it looks frosted, not like glass
- [ ] Add the hyprfocus plugin
- [ ] Try hyprtasking (workspace overview where windows can be dragged between workspaces): SUPER + Tab already switches to it from hyprexpo as soon as `pkgs.hyprlandPlugins.hyprtasking` builds (it fails on 0.57.1), then tune its config and gestures
- [ ] Try the imgborders plugin
- [ ] Try the `csgo-vulkan-fix` plugin for Albion instead of the current way of changing the resolution
- [ ] try to use HyprCapture instead for screenshots
- [ ] Try hy3 (i3-style tiling), with i3 as the default layout
- [ ] Try a parallax wallpaper effect: no Hyprland plugin for it, but `hyprlax` (daemon, in nixpkgs) does workspace parallax and `shiftpaper` (experimental) does cursor-driven depth parallax. Caelestia draws its own wallpaper, so it would need to be turned off

### Rice switching

- [x] Vampire: bats fly across the screen when switching to the vampire rice
- [x] Petals: make a rice switching animation (falling petals) when switching to the petals rice (`tools/petal-fall`: a Quickshell overlay like bat-swarm, a gust of tumbling cherry petals in the scheme pinks, the `transition` of `petals.json`)
- [ ] Petals: use a cute catgirl cursor with cute animations for the petals rice (vampire and adaptive keep bibata)
- [ ] add sound effects for the rices (windows opening/closing, workspace switch, notifications, etc...)

### Nix config cleanup

- [x] Use bibata-cursors everywhere, in its own nix file
- [x] Move fonts into their own nix file
- [ ] Think about how nixcfg could let the user switch a package between `pkgs` (unstable) and `pkgs-stable`, e.g. a toggle per package (today it's hand-written, like `pkgs-stable.vscode` in `nixos/core.nix`)
- [ ] Remove the temporary `nixpkgs-master` input (added 2026-12-22 so claude-code is new enough for Opus 5.6): once nixos-unstable's `claude-code` is that recent, delete the input and `pkgs-master` in `flake.nix` and turn every `pkgs-master.claude-code` (`grep -rn pkgs-master nixos`) back into `claude-code`
- [ ] When updating the flake, test whether each `pkgs-stable.*` package now builds from unstable, so it can be moved back (e.g. `nix build` each one against the new unstable and report which ones pass)

### Useable repo

The repo is already public I want to make it easy to use for other people (example : nixcfg, install.sh)

- [x] make a AGENTS.md in this project to store the todo and other infos instead of this README then make a clear and readable README (`AGENTS.md` holds the notes and this TODO, `CLAUDE.md` imports it, `README.md` is rewritten for users)
- [x] add a GUI to install.sh (maybe gtk ? or quickshell ?) (GTK4 + libadwaita in `tools/installer-gui`, started by `./install.sh --gui`: install.sh `--gui-backend` sends each question as a JSON line and the window shows it as a page, sudo asks through an askpass window)
- [x] add a setting for the differents rices (petals, vampire) so we can tweaks the settings like the wallpaper, fonts, cursors, animations settings, etc... and create a new rice (one JSON file per rice in `config/caelestia/rices/`, read by `set_rice()` and rice-picker; the ⚙ button on a card unfolds its settings, "New rice" copies one under a new name, `rice-picker --apply` sets scheme / wallpaper / cursor / fonts)
- [x] move the old rices to another repo (`legacy/` is now [Dralexgon/legacy-rices](https://github.com/Dralexgon/legacy-rices), history kept; `recover.sh` stays here at the root)
- [x] add the wallpapers for the rices (moved back from legacy-rices into `config/caelestia/rices/wallpapers/`, authors credited in the rices README, unknown when not found)
- [x] create a dotfiles-private wich store all privates informations about me (true name etc...) which could be in this repo and which save the git history. Once done, clear the history of this repo (private [Dralexgon/dotfiles-private](https://github.com/Dralexgon/dotfiles-private) at `~/dotfiles-private`: `AGENTS.md` (symlinked to `~/AGENTS.md`), the git configs (`config/git/` moved there), a `links` file read by `install.sh` (private step, `./install.sh --private`), and the old 423-commit history on its `dotfiles-history` branch; this repo was squashed into one commit)

### Notif grouper

- [x] clone the notif grouper repo, fix bugs if there are some and ask me to plug my phone so I can test it (merged in notifgrouper `main`: bug fixes, full-colour logos through helper apps, new app picker with search; tested on the Galaxy A16)
