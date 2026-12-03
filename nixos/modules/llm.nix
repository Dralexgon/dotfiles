{ lib, pkgs, pkgs-stable, username, ... }:

let
  home = "/home/${username}";
  models = "${home}/dev/ai/llama/models";
  # Image models, one folder per kind (checkpoints/, diffusion_models/, text_encoders/, vae/, loras/, upscale_models/)
  images = "${home}/dev/ai/image-models";
  keyFile = "${home}/dev/ai/llama-funnel/api-key";

  # sd-cli / sd-server on ROCm, built for the RX 9070 XT only (faster to build). Not Vulkan:
  # Chroma lost the Vulkan device and reset the GPU; on ROCm it runs fine (tested 2026-12-03).
  stable-diffusion = pkgs.stable-diffusion-cpp.override {
    rocmSupport = true;
    rocmGpuTargets = [ "gfx1201" ];
  };

  # A chat model (opencode's "llama" provider: config/opencode/opencode.json, Fireside, Nova).
  # --fit sizes the context and the GPU layers to the free VRAM and keeps 4 GiB of it free: at
  # ~15.4 GB used, Hyprland crashed (amdgpu "Not enough memory for command submission").
  llm = name: file: extra: {
    inherit name;
    cmd = "${pkgs.llama-cpp-rocm}/bin/llama-server --host 127.0.0.1 --port \${PORT} -m ${models}/${file}"
      + " --fit on --fit-target 4096 --flash-attn on --cache-type-k q8_0 --cache-type-v q8_0 --jinja --no-webui"
      + " ${extra}";
    metadata.kind = "text";
  };

  # An image model: one sd-server per model (it preloads the model given on its command line).
  # The flags after the model files are its defaults when a request leaves them out.
  image = name: args: {
    inherit name;
    cmd = "${stable-diffusion}/bin/sd-server --listen-ip 127.0.0.1 --listen-port \${PORT}"
      + " --vae-tiling --lora-model-dir ${images}/loras ${args}";
    checkEndpoint = "/sdapi/v1/sd-models"; # sd-server has no /health
    metadata.kind = "image";
  };
  zimage = encoder: "--diffusion-model ${images}/diffusion_models/z-image-turbo-Q5_K_M.gguf"
    + " --llm ${images}/text_encoders/${encoder} --vae ${images}/vae/ae.safetensors --steps 8 --cfg-scale 1";

  # llama-swap: every local model behind one port. A request names its model; llama-swap starts
  # it and stops whatever else is loaded first (no groups = one model in the VRAM at a time), so
  # apps never load two models over each other. A request still running (a picture being drawn,
  # an answer being written) is never cut: the next swap waits for it. Idle models unload after
  # 10 minutes. Its web UI (models, logs, activity) is http://127.0.0.1:8094/ui/.
  swapSettings = withKey: {
    healthCheckTimeout = 300; # Gemma 26B with --fit takes a while
    globalTTL = 600;
    logToStdout = "proxy";
    startPort = 10001;
    apiKeys = lib.optional withKey "\${env.LLAMA_SWAP_API_KEY}";
    models = {
      "qwen3.8-9b" = llm "Qwen 3.8 9B" "qwen3.8-9b-distill-uncensored-heretic-Q4_K_M.gguf" "--ctx-size 65536";
      # Nova's Lilith
      "qwen3.5-9b" = llm "Qwen 3.5 9B" "qwen3.5-9b-abliterated-huihui.gguf" "--ctx-size 65536";
      # Fireside's model: 128K context in one slot, eyes (the mmproj, on the CPU), and
      # --load-mode none: the experts --fit leaves on the CPU are loaded in RAM instead of
      # mmapped, or the kernel evicts them under memory pressure and prompts crawl.
      "gemma-4-26b" = llm "Gemma 4 26B A4B" "gemma-4-26B-A4B-it-ultra-uncensored-heretic-Q3_K_M.gguf" (
        "--ctx-size 131072 --parallel 1 --cache-ram 2048 --load-mode none"
        + " --mmproj ${models}/gemma-4-26B-A4B-it-mmproj-BF16.gguf --no-mmproj-offload"
      );

      "z-image-turbo" = image "Z-Image Turbo" (zimage "Qwen3-4B-Q5_K_M.gguf");
      "z-image-turbo-uncensored" = image "Z-Image Turbo (uncensored)" (zimage "Z-Image-AbliteratedV1.Q5_K_M.gguf");
      # ~12 GB of weights: only this one streams them from RAM (--offload-to-cpu)
      "chroma1-hd" = image "Chroma1-HD (uncensored)" (
        "--diffusion-model ${images}/diffusion_models/Chroma1-HD-Q5_K_S.gguf"
        + " --t5xxl ${images}/text_encoders/t5xxl_fp8_e4m3fn_scaled.safetensors --vae ${images}/vae/ae.safetensors"
        + " --offload-to-cpu --steps 26 --cfg-scale 3.5 --sampling-method euler"
      );
      "wai-illustrious" = image "WAI Illustrious v17 (anime SDXL)" (
        "-m ${images}/checkpoints/waiIllustriousSDXL_v170.safetensors --steps 28 --cfg-scale 6 --sampling-method euler_a"
      );
    };
  };
  # Checked with `llama-swap -validate` at build time, like the NixOS module does
  swapConfig = withKey:
    pkgs.runCommandLocal "llama-swap${lib.optionalString withKey "-key"}.yaml" {
      file = (pkgs.formats.yaml { }).generate "llama-swap.yaml" (swapSettings withKey);
      nativeBuildInputs = [ pkgs.llama-swap ];
      LLAMA_SWAP_API_KEY = "validate-only";
    } ''
      llama-swap -validate -config $file
      cp $file $out
    '';
in
{
  imports = [
    ./epita/docker.nix
  ];

  # Local models run on llama.cpp's llama-server and stable-diffusion.cpp, through llama-swap.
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
    llama-swap
    # pkgs-stable.open-webui # Open WebUI now runs in Docker: ~/dev/ai/llama/run.sh
    docker-compose
    stable-diffusion

    python3
    uv
    portaudio
    ffmpeg
    alsa-utils

    claude-code
  ];

  # llama-swap on port 8094 (opencode, imagegen, Fireside, Nova, the Funnel): see swapSettings
  # above. It alone uses no VRAM. A user service, not the NixOS module's system one: that one
  # can't read ~/dev/ai.
  systemd.user.services.llama-swap = {
    description = "llama-swap (local models on demand, one at a time)";
    wantedBy = [ "default.target" ];
    # At boot the port can be unbindable for a few seconds: keep retrying instead of
    # hitting the start limit (5 tries in 2 s) and leaving the Funnel on a 502.
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig = {
      RestartSec = "5s";
      # With a key from ~/dev/ai/llama-funnel/key.sh (llm-funnel.nix), every request needs it,
      # opencode's and imagegen's included. Without one it stays open, on 127.0.0.1 only.
      ExecStart = pkgs.writeShellScript "llama-swap" ''
        config=${swapConfig false}
        if [ -s ${keyFile} ]; then
          LLAMA_SWAP_API_KEY=$(${pkgs.coreutils}/bin/head -n1 ${keyFile})
          export LLAMA_SWAP_API_KEY
          config=${swapConfig true}
        fi
        exec ${pkgs.llama-swap}/bin/llama-swap --listen 127.0.0.1:8094 --config "$config"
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
