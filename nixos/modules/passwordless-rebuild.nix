{ config, lib, ... }:

# Lets admins (wheel) run `sudo nixos-rebuild` and `nh os switch/boot/test` without
# a password, so tools like coding agents (and nixcfg) can rebuild on their own.
# WARNING: both can build and switch to any config as root, so this is
# passwordless root for anything running as a wheel user.
let
  # A sudoers regex (sudo >= 1.9.10): `,` `:` `=` must be escaped with a backslash,
  # `{` `}` `[` `]` are written as bracket expressions to match them literally.
  system = "/nix/store/[a-z0-9]{32}-nixos-system-[^ /\"]+";
  bool = "(true|false)";

  # nh >= 4.5 runs its root steps as itself:
  #   sudo env VAR=value... /nix/store/...-nh-x.y.z/bin/nh __privileged '<JSON request>'
  # Only the system's own nh, and only NixOS activation (setting the system profile,
  # switch-to-configuration, the bootloader) of a NixOS system from the store.
  # nix_args must be empty: extra nix options would run as root.
  envVars = "((USER|PATH|LOCALE_ARCHIVE|NIX_PATH|NH_[A-Z_]+|NIXOS_INSTALL_BOOTLOADER|NIXOS_NO_CHECK)\\=[^ ]* )*";
  request = lib.concatStrings [
    "[{]\"log_level\"\\:\"[a-z]+\"\\,\"op\"\\:[{]\"NixosActivate\"\\:[{]"
    "\"action\"\\:\"(Switch|Boot|Test|DryActivate)\"\\,"
    "\"switch_to_configuration\"\\:\"${system}/bin/switch-to-configuration\"\\,"
    "\"system\"\\:\"${system}\"\\,"
    "\"continue_on_activation_failure\"\\:${bool}\\,"
    "\"install_bootloader\"\\:${bool}\\,"
    "\"systemd_run\"\\:${bool}\\,"
    "\"nix_args\"\\:[[][]][}][}][}]"
  ];
  nh = "${config.programs.nh.package}/bin/nh";
in
{
  security.sudo.extraRules = [{
    groups = [ "wheel" ];
    commands = [
      { command = "/run/current-system/sw/bin/nixos-rebuild"; options = [ "NOPASSWD" ]; }
    ] ++ lib.optional config.programs.nh.enable {
      command = "/run/current-system/sw/bin/env ^${envVars}${nh} __privileged ${request}$";
      options = [ "NOPASSWD" ];
    };
  }];
}
