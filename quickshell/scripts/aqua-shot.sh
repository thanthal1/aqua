#!/bin/bash
# AQUA screenshots: the Screenshot side of the capture bar.
#
#   aqua-shot.sh freeze          a still of every screen, shown by the capture
#                                bar while you choose (menus and tooltips stay
#                                put); prints "frozen NAME FILE" per screen
#   aqua-shot.sh unfreeze        throw the stills away
#   aqua-shot.sh area NAME X Y W H   part of screen NAME (logical pixels on it)
#   aqua-shot.sh screen NAME     all of screen NAME
#   aqua-shot.sh window ID       one niri window, as niri draws it (even if
#                                something covers it)
#   options (before the command): --dir DIR   --no-notify   --no-copy
#
# A shot comes from the screen's still when there is one, otherwise from the
# screen as it is now. It is saved as a PNG, copied to the clipboard, and a
# bubble offers Open / Show in Files. Prints "saved FILE" or "error MESSAGE".
set -u
FREEZE="${XDG_RUNTIME_DIR:-/tmp}/aqua-freeze"
dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
notify=1
copy=1
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) [ -n "${2:-}" ] && dir="$2"; shift 2 ;;
    --no-notify) notify=0; shift ;;
    --no-copy) copy=0; shift ;;
    *) break ;;
  esac
done

# a screen's scale and position, from niri
output_info() {
  niri msg --json outputs | python3 -c '
import json, sys
o = json.load(sys.stdin).get(sys.argv[1]) or {}
l = o.get("logical") or {}
print(l.get("scale", 1), l.get("x", 0), l.get("y", 0))' "$1"
}

saved() {
  local f="$1" uri act
  [ "$copy" = 1 ] && wl-copy --type image/png < "$f" 2>/dev/null
  echo "saved $f"
  [ "$notify" = 1 ] || return 0
  # the bubble waits for a click, so it goes on in the background
  (
    act=$(notify-send -a "Screenshot" -i "$f" -A open=Open -A show="Show in Files" \
          "Screenshot saved" "$(basename "$f") · copied, ready to paste")
    case "$act" in
      open) xdg-open "$f" ;;
      show)
        uri=$(python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).as_uri())' "$f")
        gdbus call --session --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1 \
          --method org.freedesktop.FileManager1.ShowItems "['$uri']" "" >/dev/null 2>&1 || xdg-open "$(dirname "$f")" ;;
    esac
  ) >/dev/null 2>&1 &
}

target() {
  mkdir -p "$dir" || { echo "error Can't create $dir"; exit 1; }
  local f="$dir/Screenshot from $(date '+%Y-%m-%d %H-%M-%S').png" n=2
  while [ -e "$f" ]; do f="${f%.png}"; f="${f% (*)} ($n).png"; n=$((n + 1)); done
  echo "$f"
}

cmd="${1:-}"; shift || true
case "$cmd" in
  freeze)
    rm -rf "$FREEZE"; mkdir -p "$FREEZE"
    for name in $(niri msg --json outputs | python3 -c 'import json, sys; print(" ".join(json.load(sys.stdin)))'); do
      grim -t ppm -o "$name" "$FREEZE/$name.ppm" 2>/dev/null && echo "frozen $name $FREEZE/$name.ppm"
    done ;;
  unfreeze) rm -rf "$FREEZE" ;;
  area)
    name="$1"; x="$2"; y="$3"; w="$4"; h="$5"; out=$(target)
    read -r scale ox oy < <(output_info "$name")
    if [ -s "$FREEZE/$name.ppm" ]; then
      geo=$(awk -v s="$scale" -v x="$x" -v y="$y" -v w="$w" -v h="$h" \
            'BEGIN { printf "%dx%d+%d+%d", w * s + 0.5, h * s + 0.5, x * s + 0.5, y * s + 0.5 }')
      magick "$FREEZE/$name.ppm" -crop "$geo" +repage "$out" 2>/dev/null
    else
      grim -g "$((ox + x)),$((oy + y)) ${w}x${h}" "$out" 2>/dev/null
    fi
    [ -s "$out" ] && saved "$out" || echo "error Couldn't take the screenshot" ;;
  screen)
    name="$1"; out=$(target)
    if [ -s "$FREEZE/$name.ppm" ]; then magick "$FREEZE/$name.ppm" "$out" 2>/dev/null
    else grim -o "$name" "$out" 2>/dev/null; fi
    [ -s "$out" ] && saved "$out" || echo "error Couldn't take the screenshot" ;;
  window)
    id="$1"; out=$(target)
    niri msg action screenshot-window --id "$id" --write-to-disk true --path "$out" >/dev/null 2>&1
    for _ in $(seq 1 30); do [ -s "$out" ] && break; sleep 0.1; done
    [ -s "$out" ] && saved "$out" || echo "error niri couldn't take that window" ;;
  *) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
