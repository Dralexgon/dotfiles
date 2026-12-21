#!/usr/bin/env bash
# Caelestia's scheme post-hook (config.json): icon theme, GTK / Qt colour scheme, Nautilus restart.
# Log in ~/.local/state/caelestia/apply-scheme.log, trimmed to its last 500 lines
log="$HOME/.local/state/caelestia/apply-scheme.log"
mkdir -p "${log%/*}"
[ -f "$log" ] && tail -n 500 "$log" >"$log.tmp" && mv "$log.tmp" "$log"
exec >>"$log" 2>&1
echo "--- $(date) hook ran ---"

# caelestia passes the scheme to the hook as SCHEME_MODE and SCHEME_COLOURS (JSON, hex without #);
# run by hand, read the current scheme from caelestia's state file instead
read -r theme mode primary < <(python3 - <<'EOF'
import json, os, sys, colorsys

if os.environ.get("SCHEME_COLOURS"):
    colours = json.loads(os.environ["SCHEME_COLOURS"])
    mode = os.environ.get("SCHEME_MODE", "dark")
else:
    try:
        state = json.load(open(os.path.expanduser("~/.local/state/caelestia/scheme.json")))
    except (OSError, ValueError) as e:
        print(f"no SCHEME_COLOURS and can't read scheme.json: {e}", file=sys.stderr)
        sys.exit(1)
    colours, mode = state.get("colours", {}), state.get("mode", "dark")

primary = colours.get("primary", "").lstrip("#")
if len(primary) != 6:
    print("no primary colour in the scheme", file=sys.stderr)
    sys.exit(1)
mode = mode.lower()
rgb = tuple(int(primary[i:i+2], 16) for i in (0, 2, 4))

def hue(c):
    h, s, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
    return h * 360, s

variants = {
    "Yaru":               (0xE9, 0x54, 0x20),
    "Yaru-wartybrown":    (0xB5, 0x83, 0x5A),
    "Yaru-yellow":        (0xF6, 0xD3, 0x2D),
    "Yaru-bark":          (0x78, 0x78, 0x59),
    "Yaru-sage":          (0x65, 0x7B, 0x69),
    "Yaru-olive":         (0x4B, 0x85, 0x01),
    "Yaru-viridian":      (0x03, 0x87, 0x5B),
    "Yaru-prussiangreen": (0x30, 0x82, 0x80),
    "Yaru-blue":          (0x00, 0x73, 0xE5),
    "Yaru-purple":        (0x77, 0x64, 0xD8),
    "Yaru-magenta":       (0xB3, 0x4C, 0xB3),
    "Yaru-red":           (0xDA, 0x34, 0x50),
}

h, s = hue(rgb)
if s < 0.12:
    name = "Yaru-sage"
else:
    circ = lambda a, b: min(abs(a - b), 360 - abs(a - b))
    name = min(variants, key=lambda k: circ(h, hue(variants[k])[0]))

print(f"primary={primary} hue={h:.0f} sat={s:.2f} -> {name} ({mode})", file=sys.stderr)

if mode == "dark":
    name += "-dark"
print(name, mode, primary)
EOF
)

echo "base=$theme mode=$mode primary=$primary"
[ -z "${theme:-}" ] && { echo "Python step failed"; exit 1; }

# Copy the closest Yaru variant with its folders recoloured to the exact primary.
# The stamp records what the copy was last built from: a rice switch runs this hook twice
# (scheme, then wallpaper) with the same colours, and the second run has nothing to rebuild.
if [ "$mode" = "dark" ]; then caelestia_theme=Caelestia-dark; else caelestia_theme=Caelestia; fi
caelestia_dir="$HOME/.local/share/icons/$caelestia_theme"
stamp="$HOME/.local/state/caelestia/icon-primary"
old_stamp=$(cat "$stamp" 2>/dev/null)
new_stamp="$theme $primary $caelestia_theme"
rebuilt=0
if [ "$new_stamp" = "$old_stamp" ] && [ -f "$caelestia_dir/index.theme" ]; then
    echo "icons already built for $new_stamp, skipped"
    theme=$caelestia_theme
elif caelestia-recolor-folders "$theme" "$primary" "$caelestia_dir"; then
    echo "$new_stamp" >"$stamp"
    theme=$caelestia_theme
    rebuilt=1
else
    echo "folder recolour failed, using $theme"
fi

old_theme=$(gsettings get org.gnome.desktop.interface icon-theme | tr -d "'")
# Same name with new colours: switch away and back so GTK apps reload the icons
if [ "$theme" = "$old_theme" ] && [ "$rebuilt" = 1 ]; then
    gsettings set org.gnome.desktop.interface icon-theme hicolor
fi
gsettings set org.gnome.desktop.interface icon-theme "$theme"

if [ "$mode" = "dark" ]; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
else
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-light'
fi

# GTK ini files (only regular, writable files)
for f in ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then
        if grep -q '^gtk-icon-theme-name=' "$f"; then
            sed -i "s/^gtk-icon-theme-name=.*/gtk-icon-theme-name=$theme/" "$f"
        else
            sed -i "/^\[Settings\]/a gtk-icon-theme-name=$theme" "$f"
        fi
    fi
done

# Qt apps (qtengine)
QTE="$HOME/.config/qtengine/config.json"
if [ -f "$QTE" ] && [ ! -L "$QTE" ]; then
    python3 - "$QTE" "$theme" <<'EOF'
import json, sys, os
path, theme = sys.argv[1], sys.argv[2]
data = json.load(open(path))
if isinstance(data.get("theme"), dict) and "iconTheme" in data["theme"]:
    data["theme"]["iconTheme"] = theme
    text = json.dumps(data, indent=4)
    # Written in place: qtengine watches this file and reloads it in running Qt apps
    with open(path, "w") as f:
        f.write(text)
else:
    print("qtengine: theme.iconTheme key not found, skipped", file=sys.stderr)
EOF
fi

# The Razer keyboard and the case fans follow the scheme by themselves (rgbfx daemon)

# Nautilus reads gtk.css only at startup (no live reload, even on a theme or colour-scheme toggle),
# so restart it when the colours changed; restart-nautilus.py puts its windows back where they were.
# The stamp skips the second hook run of a rice switch, which brings the same colours.
css_stamp="$HOME/.local/state/caelestia/gtk-css-sum"
css_sum=$(cat ~/.config/gtk-4.0/gtk.css ~/.config/gtk-4.0/thunar.css 2>/dev/null | cksum)
if [ "$css_sum" != "$(cat "$css_stamp" 2>/dev/null)" ]; then
    echo "$css_sum" >"$css_stamp"
    python3 ~/.config/caelestia/scripts/restart-nautilus.py
fi

# Quickshell (launcher) and other Qt apps: qtengine reloads its config by itself, but its icon
# loader (KIconLoader) keeps the old theme until it gets this signal. No shell restart needed.
# The pause lets qtengine reload the config first, so the loader picks up the new theme name.
sleep 0.5
busctl --user emit /KIconLoader org.kde.KIconLoader iconChanged i 0

