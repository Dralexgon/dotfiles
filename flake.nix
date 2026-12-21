{
  description = "Nixos config flake";

  inputs = {
    # Change depending on your prefered version
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
    # TEMPORARY: nixpkgs master, only for claude-code (Opus 5.6 needs a newer version than
    # nixos-unstable had, 2026-12-22). Remove it (and pkgs-master below, and its uses:
    # `grep -rn pkgs-master nixos`) once nixos-unstable's claude-code is recent enough.
    nixpkgs-master.url = "github:nixos/nixpkgs/master";


    nixpkgs23.url = "github:nixos/nixpkgs/nixos-23.11";
    # nixpkgs24.url = "github:nixos/nixpkgs/nixos-24.11";
    # nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # stylix.url = "github:danth/stylix";
    # nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    # catppuccin.url = "github:catppuccin/nix";

    quickshell = {
      # add ?ref=<tag> to track a tag
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";

      # THIS IS IMPORTANT
      # Mismatched system dependencies will lead to crashes and other issues.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    caelestia-cli = {
      url = "github:caelestia-dots/cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nvf = {
    #   url = "github:notashelf/nvf";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        # IMPORTANT: To ensure compatibility with the latest Firefox version, use nixpkgs-unstable.
        nixpkgs.follows = "nixpkgs";
        # home-manager.follows = "home-manager";
      };
    };

    # Liquid Glass / Acrylic / Mica window effects, a Hyprland plugin built by tools/hypr-liquid
    # against pkgs.hyprland (its own flake pins another Hyprland), so only its source is used.
    hyprliquid = {
      url = "github:zaregototsukai/hyprliquid";
      flake = false;
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Real-time AI voice changer (Applio/RVC on ROCm) + PipeWire virtual mic
    voice-changer = {
      url = "github:Dralexgon/nix-voice-changer";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # My private repo (Dralexgon/dotfiles-private, cloned by install.sh): personal modules
    # (the portal) for my own hosts, see hostModules. Inputs are only
    # fetched when used, so the other hosts build without it. Without that clone,
    # `nix flake update` fails on this input: update the others by name instead
    # (nixcfg does it for you).
    private = {
      url = "git+file:///home/alex/dotfiles-private";
      flake = false;
    };

    # Local inference (llama-swap, its model list, llama.cpp / sd.cpp): ~/dev/ai/hearth-inference's
    # module.nix, imported by nixos/modules/personal/llm.nix. Lazy like `private`: only hosts with
    # llm.nix fetch it. After a commit there: nix flake update hearth-inference
    hearth-inference = {
      url = "git+file:///home/alex/dev/ai/hearth-inference";
      flake = false;
    };

    lanzaboote = {
      # url = "github:nix-community/lanzaboote/0403b4b7e8b2612657f0053a4c315e6c43eee9e6";
      url = "github:nix-community/lanzaboote/v1.1.0";


      # Optional but recommended to limit the size of your system closure.
      inputs.nixpkgs.follows = "nixpkgs";
      # Its pinned rust-overlay still uses the deprecated stdenv.isLinux / isDarwin.
      inputs.rust-overlay.follows = "rust-overlay";
    };
  };


  outputs = { self, nixpkgs, lanzaboote, ... }@inputs:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    nixcfg = import ./tools/nixcfg { inherit pkgs; };
    rgbfx = import ./tools/rgbfx { inherit pkgs; };
    installer-gui = import ./tools/installer-gui { inherit pkgs; };

    # Given to every module as arguments, next to pkgs, config, lib...
    specialArgs = {
      inherit inputs;
      # Evaluated once here, instead of once per module that imports them.
      # Use them as pkgs-stable.example
      pkgs-stable = import inputs.nixpkgs-stable { inherit system; config.allowUnfree = true; };
      # TEMPORARY, see the nixpkgs-master input
      pkgs-master = import inputs.nixpkgs-master { inherit system; config.allowUnfree = true; };
      pkgs23 = import inputs.nixpkgs23 { inherit system; config.allowUnfree = true; }; # texliveFull
    };
  in
  {
    # One configuration per directory in nixos/hosts/ (named after it), built from
    # nixos/hosts/<name>/configuration.nix: a new host needs no entry here.
    # (New host directories must be git-added for the flake to see them.)
    #   default                    : generic install, uses /etc/nixos/hardware-configuration.nix
    #                                (needs --impure; pure eval gets a placeholder, see check-hardware.nix)
    #   nixos-tower-RX9070XT       : main pc POWERFUL RX 9070 XT !!!
    #   nixos-tower-RX9070XT-4Tssd : main pc POWERFUL RX 9070 XT !!! (with a 4T SSD)
    #   nixos-gray-laptop          : work laptop, nixos-gray-laptop: 50 nuance...
    #   nixos-server               : headless, always on: Minecraft server, the portal's front (standalone, no core.nix)
    # Per-host extra modules go in hostModules below.
    nixosConfigurations =
      let
        lib = nixpkgs.lib;
        hostsDir = ./nixos/hosts;
        hostNames = builtins.attrNames
          (lib.filterAttrs (_: type: type == "directory") (builtins.readDir hostsDir));

        # Extra modules for some hosts, next to their configuration.nix
        hostModules = {
          # "nixos-tower-RX9070XT" = [ inputs.boot-animation.nixosModules.default ];
          "nixos-tower-RX9070XT" = [ "${inputs.private}/nixos" ];
          "nixos-tower-RX9070XT-4Tssd" = [ "${inputs.private}/nixos" ];
          "nixos-server" = [ "${inputs.private}/nixos" ]; # the portal's front (always on)
        };

        # The host's main user: nixos/hosts/<name>/username (one line, written by
        # install.sh), else alex. Modules get it as the `username` argument.
        hostUsername = name:
          let file = hostsDir + "/${name}/username";
          in if builtins.pathExists file then lib.fileContents file else "alex";

        mkHost = name: lib.nixosSystem {
          specialArgs = specialArgs // { username = hostUsername name; };
          modules = [ (hostsDir + "/${name}/configuration.nix") ]
            ++ (hostModules.${name} or [ ]);
        };

        hosts = lib.genAttrs hostNames mkHost;
      in
      hosts // {
        # "nixos" is the hostname of a fresh install
        nixos = hosts.default;
      };

    # packages.${system}.default = (
    #   nvf.lib.neovimConfiguration {
    #     pkgs = nixpkgs.legacyPackages.${system};
    #     modules = [ ./nixos/home/nvf-config.nix ];
    #   }
    # ).neovim;

    apps.${system} = {
      # TUI to toggle modules and packages per host: nix run ~/dotfiles#nixcfg
      nixcfg = {
        type = "app";
        program = "${nixcfg}/bin/nixcfg";
      };

      # The original Python version of nixcfg, kept to fall back on: nix run ~/dotfiles#nixcfg-legacy
      nixcfg-legacy = {
        type = "app";
        program = "${nixcfg.legacy}/bin/nixcfg-legacy";
      };

      # install.sh in a window (./install.sh --gui runs it): nix run ~/dotfiles#installer-gui -- ~/dotfiles
      installer-gui = {
        type = "app";
        program = "${installer-gui}/bin/installer-gui";
      };

      # Razer keyboard effects (GTK window): nix run ~/dotfiles#rgbfx
      rgbfx = {
        type = "app";
        program = "${rgbfx}/bin/rgbfx";
      };
    };

    devShells.${system} = {
      # To work on nixcfg: nix develop ~/dotfiles#nixcfg, then in tools/nixcfg
      # cargo run -- --foreground, and python compare.py to check it against the
      # legacy Python version (textual run --dev legacy/nixcfg.py runs that one)
      nixcfg = pkgs.mkShell {
        packages = [
          pkgs.cargo
          pkgs.rustc
          pkgs.clippy
          pkgs.rustfmt
          pkgs.rust-analyzer
          (pkgs.python3.withPackages (p: nixcfg.legacy.pythonPackages p ++ [ p.textual-dev ]))
          pkgs.git
        ];
      };

      # To work on rgbfx: nix develop ~/dotfiles#rgbfx, then
      # python tools/rgbfx/rgbfx.py (stop the service first to run the daemon)
      rgbfx = pkgs.mkShell {
        packages = [ (pkgs.python3.withPackages rgbfx.pythonPackages) pkgs.gobject-introspection ];
        buildInputs = [ pkgs.gtk4 pkgs.libadwaita ];
      };
    };
  };
}
