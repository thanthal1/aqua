#!/bin/sh
# Render the test pages through the Aqua look, the way Firefox would show
# them, in a throwaway headless Firefox profile. Served over http like a real
# site, so file:// rules don't hide anything.
#   tests/aqua-look/render.sh PALETTE LEVEL [OUTDIR]
# discord.html is loaded from "localhost", which gets Discord's site fix;
# the other pages from 127.0.0.1, which doesn't. WALL=1 turns on the
# wallpaper-behind-pages option.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
pal=${1:-sky}; lv=${2:-7}; out=${3:-${TMPDIR:-/tmp}/aqua-look-render}
mkdir -p "$out"; prof=$(mktemp -d); mkdir -p "$prof/chrome"
echo 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' > "$prof/user.js"
python3 -I - "$here/../../quickshell/scripts/aqua-look.py" "$pal" "$lv" "$prof/chrome/userContent.css" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("al", sys.argv[1]); al = importlib.util.module_from_spec(spec); spec.loader.exec_module(al)
import os
st = al.load(); st.setdefault("windows", {})["aquaPageWallpaper"] = os.environ.get("WALL") == "1"
al.page_image(st)
css = al.firefox_css(sys.argv[2], int(sys.argv[3]))
for d in al.SITE_FIXES: css = css.replace('domain("%s")' % d, 'domain("localhost")')
open(sys.argv[4], "w").write(css)
PY
python3 -m http.server 8765 --bind 127.0.0.1 --directory "$here/pages" >/dev/null 2>&1 & srv=$!
trap 'kill $srv 2>/dev/null; rm -rf "$prof"' EXIT
sleep 1
for p in "$here"/pages/*.html; do
  n=$(basename "$p" .html)
  timeout 60 firefox --headless --no-remote --profile "$prof" --window-size 1000,560 \
    --screenshot "$out/$n-$pal-$lv.png" "http://$( [ "$n" = discord ] && echo localhost || echo 127.0.0.1 ):8765/$n.html" >/dev/null 2>&1 || true
done
echo "$out"
