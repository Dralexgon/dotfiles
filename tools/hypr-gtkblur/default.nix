# Hyprland plugin giving GTK4 windows their blur back (see main.cpp).
# Built against pkgs.hyprland, so it must match the running Hyprland: rebuild after updates.
{ pkgs }:

pkgs.hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "gtkblur";
  version = "1.0";
  src = ./.;
  nativeBuildInputs = with pkgs; [ cmake pkg-config ];
  meta.description = "Blur behind the windows that bind ext-background-effect without setting a blur region (GTK4)";
}
