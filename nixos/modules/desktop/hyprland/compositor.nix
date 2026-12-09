{ config, lib, pkgs, ... }:

# The Hyprland compositor, shared by the two desktops that run on it:
# caelestia (the Caelestia shell) and hyprland (plain Hyprland, see ../hyprland.nix).
# Imported by ../default.nix (not a desktop itself, hence this subfolder: install.sh and
# nixcfg list the files of desktop/ as desktops).
lib.mkIf (lib.elem "hyprland" config.desktop.enabled || lib.elem "caelestia" config.desktop.enabled) {
  programs.hyprland = {
    enable = true;
    # package = pkgs-stable.hyprland; # to go to an old version of hyprland
    withUWSM = true; # to enable gtk portals
  };
  i18n.inputMethod.enable = false; # disable a notif

  # Screen sharing and gtk apps support
  xdg.portal.enable = true;
  xdg.portal.extraPortals = with pkgs; [
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
  ];
}
