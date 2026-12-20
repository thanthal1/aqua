#!/usr/bin/env bash
# Grade each style's photos into wallpaper sets.
#
#   styles.sh [image-folder] [style-id ...]
#
# image-folder (default ~/Pictures/aqua-styles) holds one folder per style,
# named like the pack (quickshell/styles/<id>.json), with wall.* and second.*
# in it. Each becomes the set <id>-wall / <id>-second, graded in the colours
# of the pack's "grade". A set that is already newer than its photo is kept.
# The photos aren't in git: they have their own licences (see the folder's
# CREDITS.md), so each set's meta.json says where its photo came from.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=${1:-$HOME/Pictures/aqua-styles}; shift || true
data=${XDG_DATA_HOME:-$HOME/.local/share}/aqua/wallpapers
[ -d "$src" ] || { echo "no image folder: $src" >&2; exit 1; }

for pack in "$here"/../quickshell/styles/*.json; do
  id=$(basename "$pack" .json)
  if [ $# -gt 0 ] && ! printf '%s\n' "$@" | grep -qx "$id"; then continue; fi
  [ -d "$src/$id" ] || continue
  # the pack's grade, as shell assignments (defaults: AQUA's cyan)
  eval "$(python3 -I - "$pack" <<'PY'
import json, sys, shlex
g = json.load(open(sys.argv[1])).get("grade", {})
for k, env in (("tint", "TINT"), ("tintPct", "TINT_PCT"), ("vignette", "VIGNETTE"), ("night", "NIGHT"), ("glow", "GLOW"), ("dark", "DARK")):
    if k in g: print(f"export {env}={shlex.quote(str(g[k]))}")
PY
)"
  for slot in wall second; do
    img=$(ls "$src/$id/$slot".* 2>/dev/null | head -1) || true
    [ -n "$img" ] || continue
    name=$id-$slot; out=$data/$name
    if [ -f "$out/day.jpg" ] && [ "$out/day.jpg" -nt "$img" ] && [ "$out/day.jpg" -nt "$pack" ]; then continue; fi
    echo "grading $name"
    nice -n 10 bash "$here/process.sh" "$img" "$name" >/dev/null
    # where it came from: the CREDITS.md line for this file, if there is one
    credit=$(grep -F "\`$id/$(basename "$img")\`" "$src/CREDITS.md" 2>/dev/null | cut -d'|' -f5,6 | sed 's/^ *//; s/ *| */, /; s/ *|* *$//' || true)
    python3 -I - "$out/meta.json" "$name" "${credit:-unknown, see the image folder}" "$id" <<'PY'
import json, sys
path, name, credit, style = sys.argv[1:]
try: m = json.load(open(path))
except Exception: m = {}
m.update(title=name.replace("-", " ").title(), source=credit, style=style)
json.dump(m, open(path, "w"), indent=2, ensure_ascii=False)
PY
  done
  unset TINT TINT_PCT VIGNETTE NIGHT GLOW DARK
done
