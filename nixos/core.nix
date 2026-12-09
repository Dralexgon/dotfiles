# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  lib,
  pkgs,
  pkgs-stable,
  inputs,
  username,
  ...
}:

let
  useGrub = false; # Set to false if you don't want to use my grub theme or prefer systemd-boot

  # TUI to toggle modules and packages (also in the app launcher)
  nixcfg = import ../tools/nixcfg { inherit pkgs; };

  # Voice changer (Applio, github:Dralexgon/nix-voice-changer) in the app launcher,
  # with a tray icon while it runs (tools/voice-changer-tray).
  voice-changer = import ../tools/voice-changer-tray { inherit pkgs; };
in

{
  imports = [
    # Desktops: options to pick them per host (desktop.enabled)
    ./modules/desktop

    #inputs.nix-minecraft.nixosModules.minecraft-servers
  ];
  #nixpkgs.overlays = [ inputs.nix-minecraft.overlay ];

  # Added by flake boot-animation
  # nixos-boot = {
  #   enable = true;
  #   theme = "evil-nixos";
  # };

  # Bootloader.
  boot.loader = {
    efi.canTouchEfiVariables = true;
    grub = {
      enable = useGrub;
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
      extraConfig = ''
        menuentry "UEFI Firmware Settings" {
          fwsetup
        }
      '';
    };
    systemd-boot.enable = !useGrub; # Default boot loader
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.settings.auto-optimise-store = true;
  boot.loader.systemd-boot.configurationLimit = 10;

  ##############################
  # Configure your system here #
  ##############################

  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
    ];
  };

  # programs.ssh.startAgent = true;

  # GitHub HTTPS credentials through gh, found on PATH: `gh auth setup-git` writes a /nix/store path
  # into ~/.gitconfig that breaks once gh updates and the old store path is garbage-collected.
  # Don't run `gh auth setup-git` (and answer no to it in `gh auth login`).
  programs.git = {
    enable = true;
    config.credential = {
      "https://github.com".helper = [
        ""
        "!gh auth git-credential"
      ];
      "https://gist.github.com".helper = [
        ""
        "!gh auth git-credential"
      ];
    };
  };

  # Fonts: modules/fonts.nix, mouse pointer: modules/cursors.nix

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # Libraries expected to be in /usr/lib
      # curl.dev
      clang-tools
      # criterion (testsuites for C programs) is in criterion.nix
    ];
  };

  # NixOS defaults EDITOR to nano for every session; the bashrc's nvim only
  # reaches interactive bash, not apps started from the launcher (like nixcfg).
  environment.variables.EDITOR = "nvim";
  environment.variables.VISUAL = "nvim";

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    firefox # Always useful to have at least one browser, you can add more in ./modules/browsers.nix

    # Text editors/IDE
    vim
    pkgs-stable.vscode
    vscodium

    # Terminal <3 meow
    kitty # In kitty.conf set linux_display_server to x11 to have the same look as gnome-terminal

    # TUI to toggle modules and packages (also in the app launcher)
    nixcfg

    # Simple useful tools
    git
    gh # GitHub CLI (gh auth login, gh auth setup-git)
    tree
    tldr # better man (man pages)
    wget
    unzip
    xkill
    nvtop # TUI that displays GPU usage (AMD, NVIDIA, Intel)
    yazi # File manager in the terminal
    bat # cat with syntax highlighting
    fzf # Fuzzy finder
    zenity # GTK dialogs from scripts (e.g. a folder picker)

    # 2 discord clients for multiple accounts
    # discord
    vesktop
    # Discord in a Tauri (Rust + system webview) shell, lighter than Electron.
    # nixpkgs' webkitgtk 2.54.1 enables USE_VULKAN without volk and fails to configure,
    # so give dorion's own webkitgtk the missing dep. Drop the override once nixpkgs fixes it.
    # (dorion.override {
    #   webkitgtk_4_1 = webkitgtk_4_1.overrideAttrs (old: {
    #     buildInputs = (old.buildInputs or [ ]) ++ [ vulkan-volk ];
    #   });
    # })
  ]
  # Voice changer (Applio) in the app launcher, on hosts that have it
  ++ lib.optional (config.programs ? voice-changer && config.programs.voice-changer.enable) voice-changer;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    packages = with pkgs; [
      #thunderbird
    ];
  };

  #########################################
  # Mandatory options that I never change #
  #########################################

  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Enable networking
  networking.networkmanager.enable = true;

  # Bluetooth
  hardware.bluetooth.enable = true;
  # Without an agent that turns it on, the adapter stays "Pairable: no" and new devices can't pair
  hardware.bluetooth.settings.General.AlwaysPairable = true;
  # services.blueman.enable = true; # Gui if you Desktop Environment doesn't have it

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

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.printing.drivers = [
    pkgs.brlaser
    pkgs.brgenml1lpr
    pkgs.brgenml1cupswrapper
  ];

  # OneDrive sync (abraunegg client), user service onedrive@onedrive syncing to ~/OneDrive.
  # First login: `onedrive --reauth`. Everything is synced, so there is no
  # ~/.config/onedrive/sync_list (`/*` is refused: sync all = no file). To only
  # sync some folders, list them there (`/Documents`, `!/Captures`...: keep it
  # in ~/dotfiles-private, folder names can be personal), then run
  # `onedrive --sync --resync` once and restart onedrive@onedrive.
  services.onedrive.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false; # hardware.pulseaudio.enable = false; # old versions
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    jack.enable = true;

    wireplumber.enable = true;
  };

  # Allow unfree packages (for nix-shell / nix run outside this flake: NIXPKGS_ALLOW_UNFREE=1 ... --impure)
  nixpkgs.config.allowUnfree = true;

  # Enable experimental features like flakes
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # system.stateVersion is set in each host configuration.nix
}
