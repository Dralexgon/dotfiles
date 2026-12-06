# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ pkgs, config, inputs, ... }:

{
  networking.hostName = "nixos-tower-RX9070XT-4Tssd";

  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix


    # You probably shouldn't remove it
    ./../../core.nix

    # Modules: comment a line out to disable it (or use `nixcfg`)
    ./../../modules/amd-drivers.nix
    ./../../modules/auto-update.nix
    ./../../modules/boot-animation.nix
    ./../../modules/cursors.nix

    # ./../../modules/epita/core.nix

    ./../../modules/file-transfer.nix
    ./../../modules/flatpak.nix
    ./../../modules/fonts.nix

    ./../../modules/gaming/core.nix

    ./../../modules/hyprland-utils.nix
    ./../../modules/latest-kernel.nix
    ./../../modules/llm.nix
    ./../../modules/llm-funnel.nix
    inputs.voice-changer.nixosModules.default # Applio voice changer + virtual mic
    ./../../modules/dev/core.nix
    ./../../modules/nix.nix
    ./../../modules/nova.nix
    ./../../modules/openrgb.nix
    # ./../../modules/nvidia-drivers.nix
    ./../../modules/passwordless-rebuild.nix
    # ./../../modules/quality-of-life.nix
    ./../../modules/quickshell.nix
    ./../../modules/razer.nix
    ./../../modules/ricing.nix
    ./../../modules/ricing-tools.nix
    ./../../modules/secure-boot.nix
    # ./../../modules/ssh.nix
    ./../../modules/swap.nix
    ./../../modules/tailscale.nix
    # ./../../modules/theme-catpuccin.nix
    ./../../modules/troubleshooting.nix
    ./../../modules/useful-apps.nix
    # ./../../modules/vm.nix
    ./../../modules/windows.nix
    ./../../modules/browsers.nix
  ];

  # Desktops: all selectable on the login screen (or use `nixcfg`).
  # caelestia also turns hyprland on. See nixos/modules/desktop/default.nix
  desktop.enabled = [
    "caelestia"
    "gnome"
    "hyprland"
    # "kde"
    # "wayfire"
  ];
  desktop.defaultSession = "caelestia";

  # Configure console keymap
  console.keyMap = "us";

  # Blacklist my buggy wifi card
  # boot.blacklistedKernelModules = [ "rtw88_8822ce" ];

  # Enable the rtl88x2bu driver for my wifi dongle
  # boot.extraModulePackages = [ config.boot.kernelPackages.rtl88x2bu ];

  # Disable powersave for wifi because it prevents my card from reconnecting after a wifi crash
  networking.networkmanager.wifi.powersave = false;
  # Direct ethernet link to another PC: "Wired connection 1" is in NetworkManager's
  # shared mode (ipv4.method shared), its dnsmasq needs DHCP + DNS let through.
  networking.firewall.interfaces.enp8s0.allowedUDPPorts = [ 53 67 ];
  networking.firewall.interfaces.enp8s0.allowedTCPPorts = [ 53 ];

  # Packages for this host only
  environment.systemPackages = with pkgs; [
    wirelesstools
    usbutils
    pciutils
    gparted
  ];

  # Virtual mic "Voice Changer Mic" + `applio` launcher (github:Dralexgon/nix-voice-changer)
  programs.voice-changer.enable = true;

  # NixOS release this host was installed with: keep it, even after upgrades
  # (read `man configuration.nix` before changing it).
  system.stateVersion = "24.11";
}
