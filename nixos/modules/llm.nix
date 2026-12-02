{ lib, pkgs, pkgs-stable, ... }:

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