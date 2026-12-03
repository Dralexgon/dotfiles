{ lib, pkgs, pkgs-stable, username, ... }:

let
  models = "/home/${username}/dev/ai/llama/models";
  # Models the router offers (opencode's "llama" provider: config/opencode/opencode.json).
  # [*] applies to every model; each section name is the model id in the API.
  routerPresets = pkgs.writeText "llama-router-models.ini" ''
    [*]
    ctx-size = 65536
    fit = on
    flash-attn = on
    cache-type-k = q8_0
    cache-type-v = q8_0
    jinja = true
    sleep-idle-seconds = 600

    [qwen3.8-9b]
    model = ${models}/qwen3.8-9b-distill-uncensored-heretic-Q4_K_M.gguf

    [qwen3.5-9b]
    model = ${models}/qwen3.5-9b-abliterated-huihui.gguf

    [gemma-4-26b]
    model = ${models}/gemma-4-26B-A4B-it-ultra-uncensored-heretic-Q3_K_M.gguf
  '';
in
{
  imports = [
    ./epita/docker.nix
  ];

  # Local models run on llama.cpp's llama-server (Fireside, Nova, Adrasteia), not Ollama.
  # Ollama, kept here in case I want it back:
  # services.ollama = {
  #   enable = true;
  #   package = pkgs.ollama-rocm; # AMD GPU (RX 9070 XT is gfx1201, built by nixpkgs ROCm)
  # };
  # # Don't start Ollama at boot: start it by hand (sudo systemctl start ollama)
  # systemd.services.ollama.wantedBy = lib.mkForce [ ];

  environment.systemPackages = with pkgs; [
    opencode
    llama-cpp-rocm # llama-server (GPU through ROCm)
    # pkgs-stable.open-webui # Open WebUI now runs in Docker: ~/dev/ai/llama/run.sh
    docker-compose
    (pkgs.stable-diffusion-cpp.override { vulkanSupport = true; })

    python3
    uv
    portaudio
    ffmpeg
    alsa-utils

    claude-code
  ];

  # llama-server router on port 8094 (used by opencode): lists the models above and starts
  # one on its first request (one at a time). The router alone uses no VRAM, and a model
  # unloads after 10 idle minutes. With another llama-server in the VRAM (Fireside 8091,
  # Nova 8092...), --fit puts the model on the CPU: much slower.
  systemd.user.services.llama-router = {
    description = "llama-server router (opencode models)";
    wantedBy = [ "default.target" ];
    # At boot the port can be unbindable for a few seconds: keep retrying instead of
    # hitting the start limit (5 tries in 2 s) and leaving the Funnel on a 502.
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig = {
      RestartSec = "5s";
      # The preset is copied to ~/.local/state/llama-router/models.ini so llama-monitor can change
      # --fit-target (VRAM left free) in its [*]: the value set there is kept across restarts.
      StateDirectory = "llama-router";
      # With a key from ~/dev/ai/llama-funnel/key.sh (llm-funnel.nix), requests need it too,
      # opencode's included. Without one the router stays open, on 127.0.0.1 only.
      ExecStart = pkgs.writeShellScript "llama-router" ''
        key=/home/${username}/dev/ai/llama-funnel/api-key
        preset="$STATE_DIRECTORY/models.ini"
        fit=$(${pkgs.gnused}/bin/sed -n 's/^fit-target *= *\([0-9]\+\) *$/\1/p' "$preset" 2>/dev/null | ${pkgs.coreutils}/bin/head -n1)
        ${pkgs.gnused}/bin/sed "''${fit:+/^\[\*\]$/a fit-target = $fit}" ${routerPresets} > "$preset"
        exec ${pkgs.llama-cpp-rocm}/bin/llama-server --host 127.0.0.1 --port 8094 \
          --models-preset "$preset" --models-max 1 \
          $([ -s "$key" ] && echo --api-key-file "$key")
      '';
      Restart = "on-failure";
    };
  };

  # programs.nix-ld.enable = true;   # lets pip wheels (ctranslate2, onnxruntime) run

  # Older Ollama settings:
  # services.ollama = {
  #   enable = true;
  #   environmentVariables = {
  #     OLLAMA_CONTEXT_LENGTH = "32768";
  #     OLLAMA_FLASH_ATTENTION = "1";
  #     OLLAMA_KV_CACHE_TYPE = "q8_0";  # roughly halves KV cache memory
  #   };
  # };

}