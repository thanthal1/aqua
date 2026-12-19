#!/usr/bin/env bash
# Builds the "Aqua" XCursor theme: glossy glass arrow, glass hand, aqua
# I-beam, and an animated spinning-orb busy cursor. Anything not drawn here
# inherits from Adwaita. Output: ~/.local/share/icons/Aqua
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=${XDG_DATA_HOME:-$HOME/.local/share}/icons/Aqua
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out/cursors"
sizes=(24 28 32 42 48 56 64)

render() { # svg name hotx hoty (hotspot in 64-unit space)
  local svg=$1 name=$2 hx=$3 hy=$4 cfg="$tmp/$2.cfg"; : > "$cfg"
  for s in "${sizes[@]}"; do
    magick -background none -density $(( 96 * s / 64 )) "$svg" -resize "${s}x${s}" "$tmp/$name-$s.png"
    echo "$s $(( hx * s / 64 )) $(( hy * s / 64 )) $tmp/$name-$s.png" >> "$cfg"
  done
  xcursorgen "$cfg" "$out/cursors/$name"
}

render "$here/arrow.svg" left_ptr 6 4
render "$here/hand.svg"  hand2 22 6
render "$here/ibeam.svg" xterm 32 32

# animated busy orb: 12 frames of a rotating highlight
cfg="$tmp/watch.cfg"; : > "$cfg"
for f in $(seq 0 11); do
  sed "s/ROT/$(( f * 30 ))/" "$here/busy.svg" > "$tmp/busy-$f.svg"
  for s in "${sizes[@]}"; do
    magick -background none -density $(( 96 * s / 64 )) "$tmp/busy-$f.svg" -resize "${s}x${s}" "$tmp/busy-$f-$s.png"
    echo "$s $(( 32 * s / 64 )) $(( 32 * s / 64 )) $tmp/busy-$f-$s.png 60" >> "$cfg"
  done
done
xcursorgen "$cfg" "$out/cursors/watch"

cd "$out/cursors"
for n in default arrow top_left_arrow left_arrow; do ln -sf left_ptr "$n"; done
for n in pointer hand hand1 pointing_hand openhand grab; do ln -sf hand2 "$n"; done
for n in text ibeam; do ln -sf xterm "$n"; done
for n in wait progress left_ptr_watch half-busy 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599; do ln -sf watch "$n"; done
cat > "$out/index.theme" <<EOF
[Icon Theme]
Name=Aqua
Comment=Project AQUA glass cursors
Inherits=Adwaita
EOF
echo "built $out"
