# video-wallpaper: a video as the Caelestia wallpaper, played by mpvpaper.
#
# Caelestia can't play video, so mpvpaper plays it on the "bottom" layer, above Caelestia's
# own wallpaper and below the windows. Caelestia gets the video's first frame as its wallpaper,
# so the colour scheme (dynamic), the lock screen and everything else that follows the wallpaper
# still work, and nothing jumps when the video starts.
#
# The player runs as the systemd user unit video-wallpaper.service, with a watcher: when the
# Caelestia wallpaper changes to anything else (its wallpaper picker, a rice with an image...),
# the video stops by itself.
#
# Usage:
#   video-wallpaper set FILE   play FILE (mp4, webm, mkv, gif...) as the wallpaper
#   video-wallpaper stop       stop it, Caelestia's wallpaper shows again
#   video-wallpaper restore    at login: play the last video again, if it is still the wallpaper
#   video-wallpaper status     the playing video, if any

unit="video-wallpaper.service"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia"
state="$state_dir/video-wallpaper"               # the video's path
caelestia_path="$state_dir/wallpaper/path.txt"   # Caelestia's current wallpaper
frames="${XDG_CACHE_HOME:-$HOME/.cache}/caelestia/video-frames"

# The video's first frame, cached by path + modification time
frame_of() {
  local video=$1 key
  key=$(printf '%s %s' "$video" "$(stat -c %Y "$video")" | sha256sum | cut -c1-16)
  local frame="$frames/$key.png"
  if [ ! -s "$frame" ]; then
    mkdir -p "$frames"
    ffmpeg -nostdin -loglevel error -y -i "$video" -frames:v 1 "$frame" >&2 || return 1
  fi
  printf '%s\n' "$frame"
}

current_wallpaper() {
  [ -f "$caelestia_path" ] && realpath -m "$(head -n1 "$caelestia_path")"
}

stop() {
  systemctl --user stop "$unit" 2>/dev/null || true
  systemctl --user reset-failed "$unit" 2>/dev/null || true
}

# Starts the unit (which runs `_run`) for VIDEO, its frame being Caelestia's wallpaper
start() {
  stop
  systemd-run --user --quiet --collect --unit="$unit" \
    --description="Video wallpaper (mpvpaper)" \
    -E WAYLAND_DISPLAY -E XDG_RUNTIME_DIR \
    "$0" _run "$1" "$2"
}

case "${1:-}" in
  set)
    [ -n "${2:-}" ] || { echo "usage: video-wallpaper set FILE" >&2; exit 2; }
    video=$(realpath -e "$2") || exit 1
    frame=$(frame_of "$video") || { echo "video-wallpaper: can't read a frame of $video" >&2; exit 1; }
    stop # before the wallpaper change, or the old watcher would see it
    # -N: a bright frame must not flip the scheme to light (same as rice-picker)
    caelestia wallpaper -N -f "$frame" || exit 1
    mkdir -p "$state_dir"
    printf '%s\n' "$video" > "$state"
    start "$video" "$frame"
    ;;
  stop)
    stop
    rm -f "$state"
    ;;
  restore)
    [ -f "$state" ] || exit 0
    video=$(head -n1 "$state")
    [ -f "$video" ] || exit 0
    frame=$(frame_of "$video") || exit 1
    # only if the wallpaper wasn't changed since
    [ "$(current_wallpaper)" = "$(realpath -m "$frame")" ] || exit 0
    start "$video" "$frame"
    ;;
  status)
    systemctl --user is-active --quiet "$unit" && [ -f "$state" ] && head -n1 "$state"
    ;;
  _run) # inside the unit
    video=$2 frame=$(realpath -m "$3")
    # -p: pause while the wallpaper is hidden (fullscreen windows...); hwdec: decoded by the GPU;
    # panscan=1: fill the screen, cropping, like a "cover" wallpaper
    mpvpaper -p -l bottom -o "no-audio loop hwdec=auto panscan=1.0 really-quiet" ALL "$video" &
    player=$!
    # exit on TERM too: a trap that only kills the player keeps the loop going, and `systemctl stop`
    # (so `set`, killed by rice-picker's 30 s timeout) then hangs until inotifywait times out
    trap 'kill "$player" 2>/dev/null' EXIT
    trap 'exit 0' TERM INT
    mkdir -p "$(dirname "$caelestia_path")"
    # caelestia may write its state a moment after `set` returns
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      [ "$(current_wallpaper)" = "$frame" ] && break
      sleep 0.5
    done
    while kill -0 "$player" 2>/dev/null; do
      if [ "$(current_wallpaper)" != "$frame" ]; then
        rm -f "$state"
        exit 0
      fi
      # wake on a change to Caelestia's state, or every 30 s to notice the player dying
      inotifywait -qq -t 30 -e close_write,moved_to,create "$(dirname "$caelestia_path")" || true
    done
    ;;
  *)
    sed -n '/^# Usage:/,/^$/p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 2
    ;;
esac
