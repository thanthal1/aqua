#!/bin/bash
# Keep the login screen's copy of your look current. AQUA's login screen
# (greeter.qml) runs as the `greeter` user, which can't read your home, so
# this copies what it needs to a folder it can (set up by
# aqua-greeter-install.sh, readable only by you and the greeter):
#   settings.json  (clock format, colours, weather place, sounds on/off)
#   sounds         (the unlock and error sounds)
#   wallpaper.jpg  (the picture showing now, shrunk: it's blurred anyway)
#   face.png       (your profile picture, ~/.face)
#   greeter.json   (who logs in, the session to start, how the wallpaper sits)
#
#   aqua-greeter-sync.sh [WALLPAPER_FILE]
# The shell runs it at start and when the wallpaper or settings change. Does
# nothing if the login screen isn't installed.
set -u
SNAP="${AQUA_GREETER_DIR:-/var/lib/aqua-greeter/home}"
[ -d "$SNAP" ] && [ -w "$SNAP" ] || exit 0
umask 027

cfg="${XDG_CONFIG_HOME:-$HOME/.config}/aqua"
data="${XDG_DATA_HOME:-$HOME/.local/share}/aqua"
mkdir -p "$SNAP/.config/aqua" "$SNAP/.local/share/aqua/sounds"

[ -f "$cfg/settings.json" ] && cp -f "$cfg/settings.json" "$SNAP/.config/aqua/settings.json"
[ -d "$data/sounds" ] && cp -f "$data"/sounds/*.wav "$SNAP/.local/share/aqua/sounds/" 2>/dev/null

wall="${1:-}"
wall="${wall#file://}"; wall="${wall%%\?*}"
if [ -n "$wall" ] && [ -r "$wall" ]; then
  stamp="$wall $(stat -c %Y "$wall")"
  if [ "$(cat "$SNAP/.wallpaper-from" 2>/dev/null)" != "$stamp" ]; then
    magick "$wall" -resize '1920x1920>' -quality 88 "$SNAP/.wallpaper.tmp.jpg" 2>/dev/null \
      && mv -f "$SNAP/.wallpaper.tmp.jpg" "$SNAP/wallpaper.jpg" && echo "$stamp" > "$SNAP/.wallpaper-from"
  fi
fi

if [ -s "$HOME/.face" ]; then
  cmp -s "$HOME/.face" "$SNAP/face.png" || cp -f "$HOME/.face" "$SNAP/face.png"
else
  rm -f "$SNAP/face.png"
fi

python3 - "$SNAP/greeter.json" "$USER" "$([ -f "$SNAP/wallpaper.jpg" ] && echo wallpaper.jpg)" "${2:-}" <<'PY'
import json, os, sys
path, user, wall, layout = sys.argv[1:5]
new = {"user": user, "session": ["niri-session"], "wallpaper": wall}
try:
    lay = json.loads(layout) if layout else None
    if isinstance(lay, dict) and lay.get("fit", "fill") in ("fill", "fit", "stretch", "center", "tile"):
        new["layout"] = {k: lay[k] for k in ("fit", "x", "y", "zoom") if k in lay}
except ValueError:
    pass
try:
    old = json.load(open(path))
except Exception:
    old = None
if old != new:
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(new, f)
    os.replace(tmp, path)
PY
