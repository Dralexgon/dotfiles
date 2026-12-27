{ config, lib, inputs, pkgs, ... }:

let
  # Mouse pointer trail, drawn by Hyprland itself (tools/hypr-cursortrail).
  # Built against pkgs.hyprland: it refuses to load into another Hyprland version.
  cursortrail = import ../../../tools/hypr-cursortrail { inherit pkgs; };
  # Workspace overview (SUPER + Tab), hyprexpo ported to the current Hyprland (tools/hypr-expo).
  hyprexpo = import ../../../tools/hypr-expo { inherit pkgs; };
  # Liquid Glass / Acrylic / Mica window effects (flake input hyprliquid, tools/hypr-liquid).
  hyprliquid = import ../../../tools/hypr-liquid { inherit pkgs; src = inputs.hyprliquid; };
  # Closing / opening window animations: petals blown by the wind or blood (tools/hypr-windowfx).
  windowfx = import ../../../tools/hypr-windowfx { inherit pkgs; };
  # Petals, blood drops or images thrown behind the mouse pointer (tools/hypr-cursorfx).
  cursorfx = import ../../../tools/hypr-cursorfx { inherit pkgs; };
  # Blur behind GTK4 windows, which Hyprland skips since GTK 4.24 (tools/hypr-gtkblur).
  gtkblur = import ../../../tools/hypr-gtkblur { inherit pkgs; };
  # Preferred overview, but it often lags behind Hyprland. A failed build leaves lib/ empty instead of
  # failing the system build, and hypr/plugins.lua then falls back to hyprexpo. It is retried whenever
  # nixpkgs updates it (or Hyprland).
  # Our schemes (config/caelestia/schemes) need no patch: caelestia-lib reads custom schemes from
  # ~/.config/caelestia/schemes, which is that folder through the ~/.config/caelestia symlink.
  caelestia-cli-unwrapped = inputs.caelestia-cli.packages.${pkgs.stdenv.hostPlatform.system}.default;
  # The C++ rewrite of the CLI turned `caelestia shell`'s flags into subcommands, but Caelestia's
  # Hyprland dots (~/.config/hypr, from `caelestia install`) still call the old forms: without this,
  # `caelestia shell -d` fails at login and the shell never starts. Translates them:
  #   shell -d -> shell start -d,  shell -k -> shell stop,  shell -r [-d] -> shell restart [-d],
  #   shell <target> <fn> ... -> shell ipc <target> <fn> ...
  # Remove once upstream's hypr/hyprland/{execs,keybinds}.lua use the new subcommands.
  caelestia-cli = pkgs.symlinkJoin {
    name = "caelestia-cli-compat";
    paths = [ caelestia-cli-unwrapped ];
    postBuild = ''
      rm $out/bin/caelestia
      cat > $out/bin/caelestia <<'EOF'
      #!${pkgs.runtimeShell}
      real=${caelestia-cli-unwrapped}/bin/caelestia
      if [ "$1" = shell ] && [ $# -ge 2 ]; then
        case "$2" in
          start|restart|stop|log|ipc|-h|--help) ;;
          -k) exec "$real" shell stop ;;
          -r) shift 2; exec "$real" shell restart "$@" ;;
          -d) shift 2; exec "$real" shell start -d "$@" ;;
          -*) ;;
          *) shift; exec "$real" shell ipc "$@" ;;
        esac
      fi
      exec "$real" "$@"
      EOF
      chmod +x $out/bin/caelestia
    '';
  };
  # Petals lock screen (caelestia/lock), only active with the petals scheme: falling petals pushed
  # by the mouse, a flower blooming behind the profile picture as you type (wilting on a wrong
  # password), blossom password dots, and a petal burst on unlock. The new QML files are copied in,
  # lock-petals.patch hooks them into Caelestia's lock. If upstream changes these files the patch
  # fails and so does the build, rather than shipping a broken lock screen.
  # launcher-icons-nocache.patch: launcher app icons skip the QML image cache, so an icon theme change
  # (config/caelestia/scripts/apply-scheme.sh) shows at once instead of after the cached icons expire.
  # background-gamemode.patch: in game mode the background window goes away (wallpaper, visualiser,
  # desktop clock) to give its VRAM back to the game; it comes back when game mode ends.
  caelestia-shell = inputs.caelestia-shell.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./caelestia/lock/lock-petals.patch
      ./caelestia/launcher-icons-nocache.patch
      ./caelestia/background-gamemode.patch
    ];
    postPatch = (old.postPatch or "") + ''
      cp ${./caelestia/lock/PetalShape.qml} modules/lock/PetalShape.qml
      cp ${./caelestia/lock/PetalField.qml} modules/lock/PetalField.qml
      cp ${./caelestia/lock/PetalBloom.qml} modules/lock/center/PetalBloom.qml
    '';
  });
  hyprtasking = pkgs.hyprlandPlugins.hyprtasking.overrideAttrs {
    buildPhase = ''
      runHook preBuild
      ninja -j$NIX_BUILD_CORES || echo "hyprtasking does not build against this Hyprland, hyprexpo will be used instead"
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib
      if [ -f libhyprtasking.so ]; then ninja install; fi
      runHook postInstall
    '';
  };
in
# Caelestia shell, on Hyprland (desktop.enabled, see default.nix)
lib.mkIf (lib.elem "caelestia" config.desktop.enabled) {
  # Stable path for hl.plugin.load in config/caelestia/hypr/plugins.lua
  environment.etc."hypr/plugins/cursortrail.so".source = "${cursortrail}/lib/libcursortrail.so";
  environment.etc."hypr/plugins/hyprexpo.so".source = "${hyprexpo}/lib/libhyprexpo.so";
  environment.etc."hypr/plugins/hyprliquid.so".source = "${hyprliquid}/lib/libhyprliquid.so";
  environment.etc."hypr/plugins/windowfx.so".source = "${windowfx}/lib/libwindowfx.so";
  environment.etc."hypr/plugins/cursorfx.so".source = "${cursorfx}/lib/libcursorfx.so";
  environment.etc."hypr/plugins/gtkblur.so".source = "${gtkblur}/lib/libgtkblur.so";
  # A directory: libhyprtasking.so is only there when hyprtasking built
  environment.etc."hypr/plugins/hyprtasking".source = "${hyprtasking}/lib";

  environment.systemPackages = with pkgs; [
    caelestia-shell
    caelestia-cli

    # Not sure if all these dependencies are necessary or not
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    hyprpicker
    hypridle
    wl-clipboard
    cliphist
    bluez
    bluez-tools
    inotify-tools
    app2unit
    wireplumber
    trash-cli
    foot
    fish
    fishPlugins.bass
    fastfetch
    starship
    btop
    jq
    socat
    imagemagick
    curl
    adw-gtk3
    papirus-icon-theme
    kdePackages.qt6ct
    libsForQt5.qt5ct
    qtengine # Qt platform theme set by the caelestia Hyprland env (QT_QPA_PLATFORMTHEME=qtengine)
    darkly # Qt style used by ~/.config/qtengine/config.json
    gpu-screen-recorder
    nautilus # File manager (fileExplorer in config/caelestia/hypr-vars.lua)
    spicetify-cli

    # SUPER + /: every Hyprland shortcut on a drawing of the keyboard (tools/keybinds-viewer)
    (import ../../../tools/keybinds-viewer { inherit pkgs; })

    # "Rices" in the app launcher: pick adaptive / petals / vampire (tools/rice-picker)
    (import ../../../tools/rice-picker { inherit pkgs; })

    # A video as the wallpaper, played by mpvpaper (tools/video-wallpaper), e.g. a rice's "wallpaper": "x.mp4"
    (import ../../../tools/video-wallpaper { inherit pkgs; })

    # Bats flying across the screen on a switch to the vampire rice, started by set_rice() (tools/bat-swarm)
    (import ../../../tools/bat-swarm {
      inherit pkgs;
      quickshell = inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default;
    })

    # Cherry petals falling across the screen on a switch to the petals rice, started by set_rice() (tools/petal-fall)
    (import ../../../tools/petal-fall {
      inherit pkgs;
      quickshell = inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default;
    })

    # Recolours Yaru folders to the exact scheme primary, called by apply-scheme.sh
    (writers.writePython3Bin "caelestia-recolor-folders" {
      libraries = with python3Packages; [ pillow numpy ];
      flakeIgnore = [ "E203" "E501" "W503" ];
    } (builtins.readFile ../../../config/caelestia/scripts/recolor-folders.py))
  ];

  # Adds the system profile to QT_PLUGIN_PATH so Qt apps (quickshell) can load qtengine.
  # platformTheme is left unset: QT_QPA_PLATFORMTHEME=qtengine comes from the Hyprland env.
  qt.enable = true;
}