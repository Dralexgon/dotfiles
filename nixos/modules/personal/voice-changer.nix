{ inputs, ... }:

# Virtual mic "Voice Changer Mic" + `applio` launcher (github:Dralexgon/nix-voice-changer).
# The tray icon (tools/voice-changer-tray) is in core.nix.
{
  imports = [ inputs.voice-changer.nixosModules.default ];

  programs.voice-changer.enable = true;
}
