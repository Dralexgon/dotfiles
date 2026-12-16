# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

# Headless, always-on server: Minecraft (through a playit.gg tunnel) and the front of Alex's portal
# (the private repo's portal.nix: hub + Funnel, the PC's sites through the ethernet cable).

{ pkgs, lib, config, inputs, username, ... }:

{
  networking.hostName = "nixos-server";

  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix


    # Not imported here: it brings the desktop setup (desktops, firefox, vscode, kitty,
    # pipewire, bluetooth, printing...). Its base options are set below instead.
    # ./../../core.nix

    # Modules: comment a line out to disable it (or use `nixcfg`)
    # ./../../modules/gpu/amd.nix
    # ./../../modules/gpu/nvidia.nix
    # ./../../modules/auto-update.nix
    # ./../../modules/boot-animation.nix
    # ./../../modules/cursors.nix

    # ./../../modules/school/core.nix

    # ./../../modules/file-transfer.nix
    # ./../../modules/flatpak.nix
    # ./../../modules/fonts.nix

    # ./../../modules/gaming/core.nix

    # ./../../modules/latest-kernel.nix
    # ./../../modules/personal/core.nix
    # ./../../modules/dev/core.nix
    # ./../../modules/nix.nix
    ./../../modules/passwordless-rebuild.nix
    # ./../../modules/quality-of-life.nix
    # ./../../modules/quickshell.nix
    # ./../../modules/ricing/core.nix
    # ./../../modules/secure-boot.nix
    ./../../modules/ssh.nix
    # ./../../modules/swap.nix
    ./../../modules/tailscale.nix
    # ./../../modules/troubleshooting.nix
    # ./../../modules/useful-apps.nix
    # ./../../modules/vm.nix
    # ./../../modules/windows.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Enable networking
  networking.networkmanager.enable = true;
  # Minecraft. SSH only from the cable to the PC and the tailnet, not from the Wi-Fi (a shared
  # network): mkForce drops the port 22 that ssh.nix opens everywhere.
  networking.firewall.allowedTCPPorts = lib.mkForce [ 25565 ];
  networking.firewall.interfaces."enp3s0".allowedTCPPorts = [ 22 ];
  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ 22 ];

  # Set your time zone.
  time.timeZone = "Europe/Paris";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "fr_FR.UTF-8";
    LC_IDENTIFICATION = "fr_FR.UTF-8";
    LC_MEASUREMENT = "fr_FR.UTF-8";
    LC_MONETARY = "fr_FR.UTF-8";
    LC_NAME = "fr_FR.UTF-8";
    LC_NUMERIC = "fr_FR.UTF-8";
    LC_PAPER = "fr_FR.UTF-8";
    LC_TELEPHONE = "fr_FR.UTF-8";
    LC_TIME = "fr_FR.UTF-8";
  };

  # Configure console keymap
  console.keyMap = "us";

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Enable experimental features like flakes
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # VS Code / VSCodium Remote-SSH: the editor downloads its own server (a prebuilt Node) into
  # ~/.vscode-server or ~/.vscodium-server, which needs a /lib64 loader and the usual libs.
  programs.nix-ld.enable = true;

  # playit.gg tunnel, so the Minecraft server is reachable from outside
  systemd.services.alex-playit-gg = {
    description = "playit.gg tunnel";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "/home/${username}/playit-linux-amd64";
      Restart = "always";
      User = username;
    };
  };

  # ~/start.sh: logs the boot date in ~/reboot.log, then starts the Minecraft server
  # (~/Minecraft/MinecraftServerRose-1.21.4/start.sh). The scripts have no shebang,
  # so they're run through bash, from ~ and with java on the PATH.
  systemd.services.alex-startup-script = {
    description = "Minecraft server startup script";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    path = [ pkgs.zulu21 pkgs.coreutils ];
    serviceConfig = {
      ExecStart = "${pkgs.bash}/bin/bash /home/${username}/start.sh";
      WorkingDirectory = "/home/${username}";
      Restart = "always";
      User = username;
    };
  };

  # Packages for this host only
  environment.systemPackages = with pkgs; [
    vim
    git # pulls my websites (~/dev/..., ~/wholmund/...)
    nodejs # npm for the sites the hub starts here (the Wholmund wiki's run.sh)
    wget
    tmux
    unzip
    gnutar
    zulu21 # Java for the Minecraft server (21 LTS: zulu23 is EOL, removed from nixpkgs)

    nh # To rebuild easier
    chromium # To let claude test the wiki
    firefox # To let claude test the wiki in Firefox too
    gh # To use git easier
    python3 # Scripting and debugging (JSON from the Wifirst portal...)
    imagemagick # `magick` for wholmund-combat's tools/card-art.py (the editor's Claude tab paints card art)
  ];

  # NixOS release this host was installed with: keep it, even after upgrades
  # (read `man configuration.nix` before changing it).
  system.stateVersion = "24.11";
}
