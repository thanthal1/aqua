#!/usr/bin/env python3
"""The colours of a wallpaper, for "Colours from the wallpaper".

    aqua-wallcolours.py <image>  ->  {"accent", "accent2", "hue"}  or  {"none": true}

Quantises a small copy to ten colours (ImageMagick) and picks the strongest:
the most of the picture, weighted towards saturated, mid-light colours.
accent2 is the strongest one at least 35° of hue away, else the accent turned
40° towards green. Both are then pulled into the Aero range (saturated, not
too dark, not too pale), so the glass stays bright whatever the picture is.
A grey picture has no colour worth taking: {"none": true}.
"""
import colorsys
import json
import re
import subprocess
import sys


def histogram(path):
    out = subprocess.run(["magick", path + "[0]", "-resize", "96x96", "-colors", "10",
                          "-format", "%c", "histogram:info:-"],
                         capture_output=True, text=True, timeout=30).stdout
    for line in out.splitlines():
        m = re.match(r"\s*(\d+):.*#([0-9A-Fa-f]{6})", line)
        if m:
            n, hx = int(m.group(1)), m.group(2)
            r, g, b = (int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4))
            h, l, s = colorsys.rgb_to_hls(r, g, b)
            yield n, h * 360, l, s


def aero(h, l, s):
    """the colour, kept vivid and light enough for glass"""
    s = max(0.62, min(0.95, s))
    l = max(0.46, min(0.62, l))
    r, g, b = colorsys.hls_to_rgb(h / 360, l, s)
    return "#%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))


def hue_gap(a, b):
    d = abs(a - b) % 360
    return min(d, 360 - d)


def main():
    if len(sys.argv) < 2:
        sys.exit("usage: aqua-wallcolours.py <image>")
    cols = [(n * (s ** 1.5) * max(0.0, 1 - abs(l - 0.5) * 1.4), h, l, s)
            for n, h, l, s in histogram(sys.argv[1]) if s >= 0.15 and 0.12 <= l <= 0.9]
    cols.sort(reverse=True)
    if not cols or cols[0][0] <= 0:
        print(json.dumps({"none": True}))
        return
    _, h1, l1, s1 = cols[0]
    second = next((c for c in cols[1:] if hue_gap(c[1], h1) >= 35 and c[0] > 0), None)
    if second:
        _, h2, l2, s2 = second
    else:
        # towards green: blues turn down the wheel, warm colours up
        h2, l2, s2 = (h1 - 40) % 360 if 150 < h1 < 300 else (h1 + 40) % 360, l1, s1
    print(json.dumps({"accent": aero(h1, l1, s1), "accent2": aero(h2, l2, s2), "hue": round(h1, 1)}))


if __name__ == "__main__":
    main()
