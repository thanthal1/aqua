#!/usr/bin/env bash
# AQUA wallpaper processor: takes any landscape image and produces the
# time-of-day set the shell rotates through.
#
#   process.sh <image> <name> [WxH] [crop-x-offset]
#
# Output -> ~/.local/share/aqua/wallpapers/<name>/{dawn,day,golden,dusk,night}.jpg
# Edits applied (the photo stays the star; this is grading, not repainting):
#   - crop to the panel's aspect, Lanczos upscale + gentle unsharp
#   - "Aero" grade: extra vibrance, cyan-lifted shadows, soft highlight bloom
#   - dawn/golden/dusk: graded sky washes layered over the top of the frame
#   - night: deep-blue relight, bloom on remaining highlights, a starfield
#     blended into the sky only (masked by brightness so it never sits on
#     the water or foreground)
set -euo pipefail
src=${1:?image}; name=${2:?name}; size=${3:-2880x1800}; xoff=${4:-center}
out=${XDG_DATA_HOME:-$HOME/.local/share}/aqua/wallpapers/$name
mkdir -p "$out"
W=${size%x*}; H=${size#*x}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# 1. crop to target aspect, then upscale
read -r iw ih < <(magick identify -format '%w %h\n' "$src")
cw=$(( ih * W / H )); ch=$ih
if (( cw > iw )); then cw=$iw; ch=$(( iw * H / W )); fi
if [[ $xoff == center ]]; then xoff=$(( (iw - cw) / 2 )); fi
yoff=$(( (ih - ch) / 2 ))
magick "$src" -crop "${cw}x${ch}+${xoff}+${yoff}" +repage \
  -filter Lanczos -resize "${W}x${H}!" -unsharp 0x1.2+0.6+0.02 "$tmp/base.png"

# blend(in, out, op, pct, overlay-args...): composite the overlay at 100% with
# the given operator, then dissolve that back over the input at pct% — the only
# blend-strength control that behaves the same for every compose operator.
blend() {
  local in=$1 out=$2 op=$3 pct=$4; shift 4
  magick "$in" \( +clone \( "$@" \) -compose "$op" -composite \) \
    -compose dissolve -define compose:args="$pct" -composite "$out"
}
sz="${W}x${H}"

# 2. day: vibrance, cyan-lifted shadows, highlight bloom, soft blue vignette
magick "$tmp/base.png" -modulate 102,114,100 "$tmp/d0.png"
blend "$tmp/d0.png" "$tmp/d1.png" soft-light 22 -size "$sz" xc:'#00BFEA'
blend "$tmp/d1.png" "$tmp/d2.png" screen 40 "$tmp/d1.png" -colorspace gray -level 84%,100% -blur 0x$(( W / 100 )) -colorspace sRGB
blend "$tmp/d2.png" "$tmp/d3.png" multiply 45 -size "$sz" radial-gradient:white-'#3a6a95'
magick "$tmp/d3.png" -quality 93 "$out/day.jpg"

wash() { # $1 name, $2 sky colour, $3 horizon colour, $4 brightness, $5 sat, $6 tint%, $7 glow%
  magick "$tmp/d3.png" -modulate "$4,$5,100" "$tmp/w0.png"
  # light that colours the whole frame, strongest high in the sky
  blend "$tmp/w0.png" "$tmp/w1.png" multiply "$6" -size "$sz" gradient:"$2"-"$3"
  # a warm glow sitting on the horizon line
  blend "$tmp/w1.png" "$tmp/w2.png" screen "$7" -size "$sz" radial-gradient:"$3"-black -resize "${W}x$(( H * 4 / 5 ))!" -background black -gravity north -extent "$sz"
  magick "$tmp/w2.png" -quality 93 "$out/$1.jpg"
}
wash dawn   '#C9A6E8' '#FFC2C8' 100 100 70 22
wash golden '#FFC98A' '#FFD27A' 102 112 75 26
wash dusk   '#6A5AC8' '#FF8A6A' 88  108 85 30

# 3. night: relight blue, stars in the bright sky only, glowing highlights
magick "$tmp/base.png" -modulate 45,85,100 "$tmp/n0.png"
blend "$tmp/n0.png" "$tmp/n1.png" multiply 70 -size "$sz" xc:'#1A3A8A'
magick "$tmp/base.png" -colorspace gray -level 60%,85% \
  \( -size "$sz" gradient:white-black -level 0,60% \) -compose multiply -composite \
  -blur 0x6 "$tmp/skymask.png"
magick -size "$sz" xc:black -seed 42 +noise Random -channel G -separate +channel \
  -threshold 99.85% -morphology Dilate Disk:1 -blur 0x0.7 \
  "$tmp/skymask.png" -compose multiply -composite "$tmp/stars.png"
magick "$tmp/n1.png" "$tmp/stars.png" -compose screen -composite "$tmp/n2.png"
blend "$tmp/n2.png" "$tmp/n3.png" screen 55 "$tmp/base.png" -colorspace gray -level 90%,100% -blur 0x$(( W / 140 )) -colorspace sRGB -fill '#00BFEA' -tint 100
magick "$tmp/n3.png" -quality 93 "$out/night.jpg"

# 4. a small preview strip
magick "$out"/{dawn,day,golden,dusk,night}.jpg -resize 360x +append "$out/preview.jpg"
echo "wrote $out"
