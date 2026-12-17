{ pkgs, ... }:

{
  networking.firewall.allowedTCPPorts = [ 22 ];

  services.openssh = {
    enable = true;
    ports = [ 22 ];
    settings = {
      # Keys only (~/.ssh/authorized_keys). Test after a change, from another terminal:
      # `ssh -o PubkeyAuthentication=no server` must be refused
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AllowUsers = null; # Allows all users by default. Can be [ "user1" "user2" ]
      UseDns = true;
      X11Forwarding = false;
      PermitRootLogin = "prohibit-password"; # "yes", "without-password", "prohibit-password", "forced-commands-only", "no"
    };
  };

  # Bans IPs after repeated failed SSH logins
  services.fail2ban.enable = true;

  environment.systemPackages = with pkgs; [
    cloudflared # very useful to make ssh domain
  ];
}