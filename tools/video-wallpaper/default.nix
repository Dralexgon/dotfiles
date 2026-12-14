{ pkgs }:

# video-wallpaper: a video as the Caelestia wallpaper (mpvpaper on the background layer, Caelestia's
# own wallpaper off meanwhile so its visualiser shows above, and it gets the first frame for its colours). See video-wallpaper.sh. rice-picker --apply calls it
# for a rice whose wallpaper is a video.
pkgs.writeShellApplication {
  name = "video-wallpaper";
  runtimeInputs = with pkgs; [ mpvpaper jq ffmpeg-headless inotify-tools coreutils gnused systemd ];
  text = builtins.readFile ./video-wallpaper.sh;
}
