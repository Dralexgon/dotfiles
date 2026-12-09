#!/usr/bin/env bash
# Wallpaper of the plain Hyprland desktop, drawn by awww (animated transitions, GIFs play too).
#
#   wallpaper.sh init     start awww-daemon (it restores the last wallpaper), the default one the first time
#   wallpaper.sh next     next wallpaper of the folders below, with a random transition (SUPER + W)
#   wallpaper.sh FILE     that one
#
# Wallpapers: the rices' (~/.config/caelestia/rices/wallpapers) and ~/Pictures/Wallpapers.

dirs=("$HOME/.config/caelestia/rices/wallpapers" "$HOME/Pictures/Wallpapers")
default="$HOME/.config/caelestia/rices/wallpapers/petals.png"
transitions=(grow outer wipe wave center any)

set_wallpaper() {
    local t=${transitions[RANDOM % ${#transitions[@]}]}
    awww img "$1" --resize crop -t "$t" --transition-duration 1.2 --transition-fps 120
}

current() {
    awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1
}

case "${1:-}" in
    init)
        pgrep -x awww-daemon >/dev/null || (awww-daemon >/dev/null 2>&1 &)
        for _ in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.1; done
        [ -n "$(current)" ] || awww img "$default" --resize crop -t none
        ;;
    next)
        mapfile -t walls < <(find "${dirs[@]}" -maxdepth 1 -type f \
            \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) \
            2>/dev/null | sort)
        [ ${#walls[@]} -gt 0 ] || exit 0
        cur=$(current) next=${walls[0]}
        for i in "${!walls[@]}"; do
            if [ "${walls[i]}" = "$cur" ]; then next=${walls[(i + 1) % ${#walls[@]}]}; fi
        done
        set_wallpaper "$next"
        ;;
    "" | -h | --help)
        sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
        ;;
    *)
        set_wallpaper "$1"
        ;;
esac
