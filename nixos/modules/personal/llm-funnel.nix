{ config, lib, pkgs, username, ... }:

# llama-swap (~/dev/ai/hearth-inference, 127.0.0.1:8094: opencode's models and the image models) on the internet:
#   Tailscale Funnel :10000 -> nginx 127.0.0.1:8095 -> llama-swap 127.0.0.1:8094
# The key lives in ~/dev/ai/llama-funnel (`./key.sh`, see its README), never in the Nix store.
# nginx refuses anything without it, and llama-swap checks it again (its apiKeys in ~/dev/ai/hearth-inference/module.nix).
# Turn off: comment this module out, rebuild, then `tailscale funnel --https=10000 off`.
let
  keyDir = "/home/${username}/dev/ai/llama-funnel";
  nginxPort = 8095; # loopback only
  funnelPort = 10000; # Funnel only allows 443 (the hub), 8443 (the wiki) and 10000
  router = "http://127.0.0.1:8094";
  tailscale = config.services.tailscale.package;
in
{
  services.nginx = {
    enable = true;
    # The key's map line ("Bearer " + 64 hex chars) is too long for the default 64
    mapHashBucketSize = 128;

    appendHttpConfig = ''
      # "Bearer <key>" -> 1. keys.map is written by key.sh; while it's missing the glob
      # matches nothing and everyone gets 401 (nginx still starts, so the hub stays up).
      map $http_authorization $llama_funnel_ok {
        default 0;
        include /var/lib/llama-funnel/keys.map*;
      }
      # Behind Funnel every request comes from tailscaled (127.0.0.1): rate-limit by the real client
      map $http_x_forwarded_for $llama_funnel_client {
        "" $remote_addr;
        default $http_x_forwarded_for;
      }
      limit_req_zone $llama_funnel_client zone=llama_funnel_client:1m rate=60r/m;
      limit_req_zone $server_port zone=llama_funnel_all:64k rate=120r/m;
      limit_conn_zone $llama_funnel_client zone=llama_funnel_conn:1m;
    '';

    virtualHosts."llama-funnel" = {
      listen = [ { addr = "127.0.0.1"; port = nginxPort; } ];
      extraConfig = ''
        client_max_body_size 10m; # long contexts + a few images
        limit_req_status 429;
        limit_conn_status 429;
      '';
      # Only the OpenAI-style API: /slots, /props, /models/load, the web UI... stay private
      locations."/".return = "404";
      locations."^~ /v1/" = {
        proxyPass = router;
        extraConfig = ''
          # Runs before the rate limits: a request without the key costs one string compare
          if ($llama_funnel_ok = 0) { return 401; }
          limit_req zone=llama_funnel_client burst=30 nodelay;
          limit_req zone=llama_funnel_all burst=30 nodelay;
          limit_conn llama_funnel_conn 4;

          # Streamed answers, and a model can take a while to load on its first request
          proxy_buffering off;
          proxy_read_timeout 1h;
        '';
      };
    };
  };

  # nginx can't enter my home (chmod 700): mount just the key's map file where it can read it.
  # "-" = skip while it doesn't exist yet.
  systemd.services.nginx.serviceConfig.BindReadOnlyPaths = [
    "-${keyDir}/keys.map:/var/lib/llama-funnel/keys.map"
  ];

  # Same pattern as the portal's Funnel (dotfiles-private portal.nix): re-applied every minute,
  # since the serve config is shared and a re-login or another script could drop it.
  systemd.services.llama-funnel = lib.mkIf config.services.tailscale.enable {
    description = "Tailscale Funnel for llama-swap (local models)";
    wantedBy = [ "multi-user.target" ];
    after = [ "tailscaled.service" "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecCondition = pkgs.writeShellScript "llama-funnel-missing" ''
        ! ${tailscale}/bin/tailscale serve status --json 2>/dev/null \
          | ${pkgs.jq}/bin/jq -e --arg proxy "http://127.0.0.1:${toString nginxPort}" --arg port ":${toString funnelPort}" \
              '([.Web // {} | to_entries[] | select(.key | endswith($port)) | .value.Handlers["/"].Proxy == $proxy] | any)
               and ([.AllowFunnel // {} | to_entries[] | select(.key | endswith($port)) | .value] | any)' >/dev/null
      '';
      ExecStart = "${tailscale}/bin/tailscale funnel --bg --yes --https=${toString funnelPort} http://127.0.0.1:${toString nginxPort}";
    };
  };
  systemd.timers.llama-funnel = lib.mkIf config.services.tailscale.enable {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "30s";
      OnUnitActiveSec = "1min";
    };
  };
}
