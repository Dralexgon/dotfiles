{ pkgs, ... }:

# Beekeeper Studio on nixos-server's PostgreSQL, read-only.
#
# `server-db [database]` (or "Server databases" in the launcher) opens an SSH tunnel to the server's
# PostgreSQL socket, then Beekeeper Studio on that database (portal by default), and closes the
# tunnel with the app. It signs in as "viewer", a role that can't write
# (~/dotfiles-private/nixos/database.nix), without a password: SSH is the authentication.
let
  port = "5433"; # on this machine only

  server-db = pkgs.writeShellApplication {
    name = "server-db";
    runtimeInputs = [ pkgs.openssh pkgs.libnotify pkgs.beekeeper-studio ];
    text = ''
      db="''${1:-portal}"

      ssh -N -o BatchMode=yes -o ConnectTimeout=10 -o ExitOnForwardFailure=yes \
        -o ServerAliveInterval=15 \
        -L "127.0.0.1:${port}:/run/postgresql/.s.PGSQL.5432" server &
      tunnel=$!
      trap 'kill "$tunnel" 2>/dev/null || true' EXIT

      # Wait for the tunnel, or say why there is none
      until (exec 3<>"/dev/tcp/127.0.0.1/${port}") 2>/dev/null && kill -0 "$tunnel" 2>/dev/null; do
        if ! kill -0 "$tunnel" 2>/dev/null; then
          echo "server-db: no tunnel (server unreachable, or port ${port} already used)" >&2
          notify-send -a "Server databases" "No tunnel to the server" \
            "It is unreachable, or port ${port} is already used" || true
          exit 1
        fi
        sleep 0.2
      done

      beekeeper-studio "postgresql://viewer@127.0.0.1:${port}/$db"
    '';
  };

  desktopItem = pkgs.makeDesktopItem {
    name = "server-db";
    desktopName = "Server databases";
    comment = "Browse nixos-server's PostgreSQL, read-only";
    exec = "server-db";
    icon = "beekeeper-studio";
    categories = [ "Development" "Database" ];
  };
in
{
  environment.systemPackages = [ pkgs.beekeeper-studio server-db desktopItem ];
}
