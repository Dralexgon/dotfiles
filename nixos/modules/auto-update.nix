{ config, username, ... }:

# Rebuilds this host from ~/dotfiles every night (04:40, up to 45 min later) with the newest
# nixos-unstable. Missed runs (PC off at night) happen at the next boot.
# The lock file isn't written (it would be root-owned in the repo), so a manual rebuild
# goes back to the locked nixpkgs until `nix flake update` (or `u` in nixcfg).
# Logs: journalctl -u nixos-upgrade. Run it now: sudo systemctl start nixos-upgrade
let
  home = "/home/${username}";
in
{
  system.autoUpgrade = {
    enable = true;
    flake = "${home}/dotfiles#${config.networking.hostName}";
    flags = [
      # The newest nixos-unstable without touching flake.lock
      # (`--update-input` is deprecated)
      "--override-input" "nixpkgs" "github:nixos/nixpkgs/nixos-unstable"
      "--no-write-lock-file"
      "-L" # full build logs in the journal
    ];
    randomizedDelaySec = "45min";
    allowReboot = false;
  };

  # The upgrade runs as root, and Nix's libgit2 refuses a repo owned by someone else
  # ("is not owned by current user"): trust the repos the flake reads (git+file inputs).
  programs.git = {
    enable = true;
    config.safe.directory = [
      "${home}/dotfiles"
      "${home}/dotfiles-private"
      "${home}/dev/ai/hearth-inference"
    ];
  };
}
