# Local AI on this PC. Inference itself (llama-swap, the models, llama.cpp and sd.cpp) is
# ~/dev/ai/hearth-inference's module.nix, through the `hearth-inference` flake input; this file adds the tools around it.
{ inputs, pkgs, pkgs-master, ... }:

{
  imports = [
    "${inputs.hearth-inference}/module.nix"
    ../school/docker.nix # Open WebUI (~/dev/ai/open-webui)
  ];

  # Ollama, kept here in case I want it back:
  # services.ollama = {
  #   enable = true;
  #   package = pkgs.ollama-rocm; # AMD GPU (RX 9070 XT is gfx1201, built by nixpkgs ROCm)
  # };
  # # Don't start Ollama at boot: start it by hand (sudo systemctl start ollama)
  # systemd.services.ollama.wantedBy = lib.mkForce [ ];

  environment.systemPackages = with pkgs; [
    opencode # its "llama" provider is llama-swap: config/opencode/opencode.json
    # pkgs-stable.open-webui # Open WebUI now runs in Docker: ~/dev/ai/open-webui/run.sh
    docker-compose

    python3
    uv
    portaudio
    ffmpeg
    alsa-utils

    pkgs-master.claude-code # TEMPORARY: back to plain claude-code when nixpkgs-master goes (flake.nix)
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
