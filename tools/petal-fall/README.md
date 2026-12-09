# petal-fall

A gust of cherry petals blowing down across every screen: the transition of the **petals** rice.
`set_rice()` in `config/caelestia/hypr/rices.lua` plays it while the colours and the wallpaper change. Try it with `petal-fall`.

It is a Quickshell overlay: click-through (it never takes the keyboard or the mouse), and it quits by itself after about 6 seconds.
Starting it again while petals are still falling replaces them instead of adding a second gust.

## Files

| File | Role |
|---|---|
| `shell.qml` | the overlay: timing, the wind, the fall (sway, spin, tumble), the petal shape and colours |
| `default.nix` | the `petal-fall` command, installed by `nixos/modules/desktop/caelestia.nix` |

The petal is drawn in `shell.qml` (no asset), in the pinks of the `petals` scheme.
The command runs `shell.qml` from the dotfiles checkout (`$PETAL_FALL_DOTFILES`, default `~/dotfiles`) when there is one, so editing it needs no rebuild.
