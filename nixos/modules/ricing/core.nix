{ pkgs, ... }:

# Ricing: eye candy and theming tools, plus the keyboard / case RGB.
# Comment a line out to disable it (or use `nixcfg`): shared by every host with this group on.
{
  imports = [
    ./tools.nix # Theming tools (GTK, icons, dconf, pywal...)
    ./razer.nix # Razer keyboard: openrazer, Polychromatic, rgbfx effects
    ./openrgb.nix # Motherboard / case RGB (OpenRGB), drawn by rgbfx
  ];

  environment.systemPackages = with pkgs; [
    # Ricing visual in the terminal
    fastfetch
    # neofetch #unmainted, use fastfetch instead
    cmatrix
    cbonsai
    pipes-rs
    cava
    eza # better ls

    # catppuccin rice
    # catppuccin-gtk
  ];
}
