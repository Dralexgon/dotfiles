#!/usr/bin/env bash
# Points horizon-launcher.json at the newest Horizon launcher release. Horizon moved from GitHub to
# GitLab (gitlab.com/horizon-rust/horizon), which has the `launcher@X.Y.Z` tags but no release
# assets: the builds are served from dl.playhorizon.dev. Its releases.json (GitHub API format) can
# lag behind the download page (which links e.g. launcher@0.2.109-mirror.4), so both are read and
# the newest version wins. Run by nixcfg's update before `nix flake update`; run it by hand otherwise.
set -euo pipefail
json="$(dirname "$(realpath "$0")")/horizon-launcher.json"
asset='horizon-launcher-linux-x86_64.tar.gz'

# One "version url" line per candidate.
candidates=$(
  {
    curl -fsSL 'https://dl.playhorizon.dev/releases.json' \
      | jq -r --arg a "$asset" '.[] | select(.tag_name | startswith("launcher@"))
          | select((.draft or .prerelease) | not)
          | (.tag_name | ltrimstr("launcher@")) + " "
            + ([.assets[]?.browser_download_url | select(endswith("/" + $a))][0] // empty)' || true
    curl -fsSL 'https://playhorizon.dev/download' \
      | grep -oE "https://dl\.playhorizon\.dev/launcher(@|%40)[^/\"' ]+/$asset" \
      | sed -E 's#^.*/launcher(@|%40)([^/]+)/.*$#\2 &#' || true
  } | sort -u
)
line=$(sort -V -k1,1 <<<"$candidates" | tail -n 1)
version=${line%% *}
url=${line#* }
[ -n "$version" ] && [ "$url" != "$line" ] || { echo "horizon-launcher: no launcher release found" >&2; exit 1; }

current=$(jq -r .version "$json")
if [ "$version" = "$current" ] && [ "$url" = "$(jq -r '.url // empty' "$json")" ]; then
  echo "horizon-launcher: $current is the newest release"
  exit 0
fi
hash=$(nix store prefetch-file --json "$url" | jq -r .hash)
jq -n --arg v "$version" --arg u "$url" --arg h "$hash" '{version: $v, url: $u, hash: $h}' > "$json"
echo "horizon-launcher: $current -> $version"
