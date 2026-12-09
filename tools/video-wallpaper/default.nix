{ pkgs }:

# video-wallpaper: a video as the Caelestia wallpaper (mpvpaper on the bottom layer, Caelestia
# gets the first frame for its colours). See video-wallpaper.sh. rice-picker --apply calls it
# for a rice whose wallpaper is a video.
pkgs.writeShellApplication {
  name = "video-wallpaper";
  runtimeInputs = with pkgs; [ mpvpaper ffmpeg-headless inotify-tools coreutils gnused systemd ];
  text = builtins.readFile ./video-wallpaper.sh;
}
