# Rices

One JSON file per rice. `set_rice()` (`../hypr/rices.lua`), `rice <name>` and the Rices app
(`tools/rice-picker`) all read them, so a new file here is a new rice: no list to update.
The Rices app can edit them (the ⚙ button on a card) and create new ones.

| Key | What | `null` means |
|---|---|---|
| `order` | position in the picker and in the SUPER + SHIFT + R cycle | last |
| `title`, `icon`, `tagline`, `effects` | text on the picker card | |
| `scheme` | `{name, flavour, mode}` of a scheme in `../schemes/` | colours from the wallpaper (`caelestia scheme set -n dynamic`) |
| `wallpaper` | image or video path (`~/` or relative to this folder), see Video wallpapers below | keep the current wallpaper |
| `windowfx` | window open/close effect: `petals`, `blood`, `blood-legacy`, `off` | |
| `cursorfx` | particles behind the pointer: `petals`, `blood`, `image`, `off` | |
| `trail` | pointer trail colour, `#RRGGBB` | the scheme's colour |
| `transition` | command played when switching to it (e.g. `bat-swarm`) | none |
| `cursor` | `{theme, size}` | keep the current cursor |
| `font` | `{sans, mono}`: Caelestia's fonts (see Fonts below) | Caelestia's default |
| `animations` | Hyprland animations by leaf, e.g. `{"windowsIn": {"speed": 4.5, "bezier": "windowPop", "style": "popin 50%"}}` | a leaf left out keeps its current value |

Hyprland-side settings (windowfx, cursorfx, trail, animations, transition) are applied by
`set_rice()`; the rest (scheme, wallpaper, cursor, fonts) by `rice-picker --apply <name>`, which
`set_rice()` runs.

## Fonts

A rice's fonts must be installed: they are in `nixos/modules/fonts.nix` (with the Caelestia desktop).
`rice-picker --apply` writes them to every text style in `../shell.json` (`appearance.font.{headline,title,body,label}.family`
for sans, `appearance.font.mono.family`); Caelestia picks the change up live. A font installed while the shell
runs is only seen after `caelestia shell -k && caelestia shell -d`.

| Rice | Sans | Mono |
|---|---|---|
| adaptive | Caelestia's default (no font set) | Caelestia's default |
| petals | Quicksand (round, soft) | Maple Mono NF (rounded, cursive italics) |
| vampire | EB Garamond (old-world serif) | VictorMono Nerd Font (sharp cursive italics) |

## Video wallpapers

A `wallpaper` ending in `.mp4`, `.webm`, `.mkv`, `.mov`, `.avi`, `.m4v` or `.gif` is played by
`video-wallpaper` (`tools/video-wallpaper`): mpvpaper draws it under the windows, on the GPU, paused
while a window hides it, and Caelestia gets its first frame, so the dynamic scheme, the lock screen
and rgbfx follow it. It plays again after a login, and stops by itself when Caelestia's wallpaper
changes to anything else. Outside rices: `video-wallpaper set FILE` / `video-wallpaper stop`.

## Wallpapers

One wallpaper per rice in `wallpapers/`. The `adaptive` rice has none: it keeps the current
wallpaper and takes its colours from it.

| Rice | File | Author | Source |
|---|---|---|---|
| petals | `wallpapers/petals.mp4` (video, the rice's wallpaper; `petals.png` is the old still one) | Unknown | Unknown |
| vampire | `wallpapers/vampire.png` | rinfiora (Krul Tepes, *Owari no Seraph*) | Konachan post 228944, upscaled 4x with Upscayl |

The wallpapers belong to their authors. If you are one of them and want yours credited differently
or removed, open an issue.
