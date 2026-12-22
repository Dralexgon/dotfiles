{ ... }:

# Alex's own setup, probably useless to anyone else: these rely on Alex's repos
# (~/dev/ai/hearth-inference, ~/dev/ai/nova, ~/dev/ai/llama-funnel...) and services.
# Comment a line out to disable it (or use `nixcfg`): shared by every host with this group on.
{
  imports = [
    ./database-viewer.nix # Beekeeper Studio on nixos-server's databases, read-only (`server-db`)
    ./llm.nix # Local models (llama-swap from ~/dev/ai/hearth-inference), opencode, Open WebUI
    ./llm-funnel.nix # llama-swap on the internet through Tailscale Funnel (needs tailscale.nix)
    ./nova.nix # Nova, the voice AI companion (needs llm.nix)
    ./voice-changer.nix # Applio voice changer + virtual mic
  ];
}
