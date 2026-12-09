{ config, lib, pkgs, username, ... }:

# Plain Hyprland, without Caelestia: waybar, rofi, swaync, awww, hyprlock, wlogout.
# The compositor itself is in hyprland/compositor.nix (shared with caelestia).
#
# Its own login session, "Hyprland (plain)", starts Hyprland with config/hypr-plain/hyprland.lua
# (linked to ~/.config/hypr-plain) instead of ~/.config/hypr, which is Caelestia's config
# and starts the Caelestia shell.
lib.mkIf (lib.elem "hyprland" config.desktop.enabled) {
  programs.uwsm.waylandCompositors.hyprland-plain = {
    prettyName = "Hyprland (plain)";
    comment = "Hyprland without Caelestia: waybar, rofi, swaync";
    binPath = "/run/current-system/sw/bin/Hyprland";
    extraArgs = [ "--config" "${config.users.users.${username}.home}/.config/hypr-plain/hyprland.lua" ];
  };

  environment.systemPackages = with pkgs; [
    waybar # Status bar
    rofi # App launcher
    swaynotificationcenter # Notifications and their panel
    awww # Wallpaper, with animated transitions (and GIFs)
    hyprlock # Lock screen
    wlogout # Logout menu
    clipse # Clipboard history
    wl-clipboard # wl-copy / wl-paste, used by clipse
    hyprshot # Screenshots (uses grim + slurp)
    grim
    slurp
    pavucontrol # Sound settings
    nautilus # File manager
    networkmanagerapplet # Wifi menu in waybar's tray
  ];
}
