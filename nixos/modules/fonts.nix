{ config, lib, pkgs, ... }:

# Every font of the config.

let
  desktop = config.desktop;
in
{
  fonts.packages = with pkgs; [
    # Kitty: set its font to "JetBrains Mono Nerd Font Mono" for the nerd font icons
    jetbrains-mono
  ]
  # Caelestia shell, and the fonts of the rices (config/caelestia/rices/*.json, "font")
  ++ lib.optionals (lib.elem "caelestia" desktop.enabled) [
    nerd-fonts.jetbrains-mono
    quicksand maple-mono.NF            # petals: round and soft
    eb-garamond nerd-fonts.victor-mono # vampire: old-world serif, sharp cursive mono
  ]
  # SDDM "rice" login theme (themes/sddm)
  ++ lib.optionals (desktop.enabled != [ ] && desktop.displayManager == "sddm") [ cinzel quicksand rubik ];

  # fonts.fontDir.enable = true;
}
