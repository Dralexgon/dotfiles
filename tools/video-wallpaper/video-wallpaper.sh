# video-wallpaper: a video as the Caelestia wallpaper, played by mpvpaper.
#
# Caelestia can't play video, so mpvpaper plays it on the "background" layer. While it plays,
# Caelestia's background.wallpaperEnabled is off (in shell.json, reloaded live): its background
# window then moves up to the "bottom" layer and turns transparent, so the audio visualiser and
# the desktop clock show above the video. It is turned back on when the video stops. Caelestia
# still gets the video's first frame as its wallpaper, so the colour scheme (dynamic), the lock
# screen and everything else that follows the wallpaper still work, and nothing jumps when the
# video starts or stops.
#
# The player runs as the systemd user unit video-wallpaper.service, with a watcher: when the
# Caelestia wallpaper changes to anything else (its wallpaper picker, a rice with an image...),
# the video stops by itself. In Caelestia's game mode the player stops too, to give its VRAM back to
# the game; Caelestia's background window is gone then too (background-gamemode.patch in
# nixos/modules/desktop/caelestia), so Hyprland's plain background shows until game mode ends.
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
shell_json="${XDG_CONFIG_HOME:-$HOME/.config}/caelestia/shell.json"

# Caelestia's own wallpaper on (true) or off (false). Rewritten in place (it is a symlink into
# the dotfiles), and only when the value changes.
caelestia_wallpaper() {
  [ -f "$shell_json" ] || return 0
  [ "$(jq '.background.wallpaperEnabled | if . == null then true else . end' "$shell_json")" = "$1" ] && return 0
  local tmp
  tmp=$(mktemp) || return 1
  jq --indent 4 --argjson v "$1" '.background.wallpaperEnabled = $v' "$shell_json" > "$tmp" \
    && cat "$tmp" > "$shell_json"
  rm -f "$tmp"
}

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
    # --no-smart: a bright frame must not flip the scheme to light (same as rice-picker)
    caelestia wallpaper set --no-smart "$frame" || exit 1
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
    player=
    # -p: pause while the wallpaper is hidden (fullscreen windows...); hwdec: decoded by the GPU;
    # panscan=1: fill the screen, cropping, like a "cover" wallpaper
    play() {
      mpvpaper -p -l background -o "no-audio loop hwdec=auto panscan=1.0 really-quiet" ALL "$video" &
      player=$!
    }
    halt() {
      [ -n "$player" ] || return 0
      kill "$player" 2>/dev/null
      wait "$player" 2>/dev/null
      player=
    }
    # Caelestia's game mode only lives in the shell's memory: ask its IPC (~40 ms)
    game_mode() {
      local exe
      exe=$(command -v caelestia-shell) || exe=/run/current-system/sw/bin/caelestia-shell
      [ "$("$exe" ipc call gameMode isEnabled 2>/dev/null)" = "true" ]
    }
    # Caelestia's wallpaper back on before the player goes, so its frame is there when the video
    # disappears. Exit on TERM too: a trap that only kills the player keeps the loop going, and
    # `systemctl stop` (so `set`, killed by rice-picker's 30 s timeout) then hangs until
    # inotifywait times out
    trap 'caelestia_wallpaper true; halt' EXIT
    trap 'exit 0' TERM INT
    mkdir -p "$(dirname "$caelestia_path")"
    game_mode || play
    # caelestia may write its state a moment after `set` returns
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      [ "$(current_wallpaper)" = "$frame" ] && break
      sleep 0.5
    done
    while :; do
      if [ "$(current_wallpaper)" != "$frame" ]; then
        rm -f "$state"
        exit 0
      fi
      if game_mode; then
        # Game mode: no player, so its decoder and frames give their VRAM back. Caelestia's
        # background is gone too (background-gamemode.patch): wallpaperEnabled stays off, so it
        # comes back transparent above the video when game mode ends
        halt
      else
        # back from game mode: give the video a moment to show before Caelestia's frame goes
        [ -n "$player" ] || { play; sleep 1; }
        # the player died by itself
        kill -0 "$player" 2>/dev/null || exit 1
        # Caelestia's wallpaper off once the video is up (so no black flash): its window moves
        # above the video, transparent, and the visualiser shows
        caelestia_wallpaper false
      fi
      # wake on a change to Caelestia's state, or every 2 s to follow game mode
      inotifywait -qq -t 2 -e close_write,moved_to,create "$(dirname "$caelestia_path")" || true
    done
    ;;
  *)
    sed -n '/^# Usage:/,/^$/p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 2
    ;;
esac
