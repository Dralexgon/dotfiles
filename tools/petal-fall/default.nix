{ pkgs, quickshell }:

# petal-fall: a gust of cherry petals falling across every screen, the petals rice's transition,
# played by set_rice() (config/caelestia/hypr/rices.lua). A Quickshell overlay (shell.qml) that
# quits by itself. Runs the source in the dotfiles checkout when there is one, so editing it needs
# no rebuild (like bat-swarm). The store copy is only a fallback.
pkgs.writeShellScriptBin "petal-fall" ''
  dotfiles="''${PETAL_FALL_DOTFILES:-$HOME/dotfiles}"
  if [ -f "$dotfiles/tools/petal-fall/shell.qml" ]; then
    qml="$dotfiles/tools/petal-fall/shell.qml"
  else
    qml=${./shell.qml}
  fi
  # A new switch while petals are still falling replaces them rather than stacking a second gust
  ${pkgs.procps}/bin/pkill -f -- "-p $qml" 2>/dev/null
  exec ${quickshell}/bin/qs -p "$qml" >/dev/null 2>&1
''
