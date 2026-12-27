# hypr-gtkblur

A Hyprland plugin giving GTK4 windows (Nautilus, GNOME apps, my own GTK tools...) their blur back.

GTK 4.24 creates an `ext-background-effect-v1` object for each window, but only sends a blur region when the app's CSS uses `backdrop-filter`.
Hyprland 0.57 reads an effect without a region as "no blur", so translucent GTK4 windows show what is behind them sharp.
The plugin makes those windows follow the normal `decoration:blur` settings (and `no_blur` rules) again. Windows that send a region keep it, and layers are left alone.

No config. Remove it once Hyprland or GTK changes this behaviour.

## Build

`default.nix` builds it against `pkgs.hyprland`, and `nixos/modules/desktop/caelestia.nix` installs it as `/etc/hypr/plugins/gtkblur.so`,
loaded in `config/caelestia/hypr/plugins.lua`. Rebuild after a Hyprland update.
