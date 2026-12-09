{ pkgs, ... }:

# Nova (voice AI companion, ~/dev/ai/nova) in the app launcher.
# Same as SUPER + A: toggles her if she runs, starts her otherwise.
# Her models go through llama-swap, so this needs llm.nix too (same group).
let
  nova = pkgs.makeDesktopItem {
    name = "nova";
    desktopName = "Nova";
    genericName = "Voice AI companion";
    comment = "Talk with Nova";
    exec = "${pkgs.writeShellScript "nova-launch" ''
      ${pkgs.curl}/bin/curl -sf -X POST http://127.0.0.1:8765/api/toggle \
        || exec "$HOME/dev/ai/nova/run.sh"
    ''}";
    icon = "audio-input-microphone";
    categories = [ "Utility" ];
    keywords = [
      "nova"
      "ai"
      "voice"
      "assistant"
      "claude"
    ];
  };
in
{
  environment.systemPackages = [ nova ];
}
