#!/usr/bin/env python3
"""Turn an artist's frames into a desktop pet for AQUA.

    pet-sheet.py cat --height 138 --faces left idle=frames/idle run=frames/run
    pet-sheet.py frog idle=frog.gif

Each action is a folder of PNGs (played in name order) or one animated file
(GIF, APNG, WebP, video). An action can also reuse frames of an earlier one:
idle=walk:0-0. Writes assets/pets/<pet>.png and its entry in pets.json, and
keeps what the entry says about anything you leave out (fps, faces, push).
Needs ImageMagick, and ffmpeg for animated files.
"""
import argparse, json, math, re, subprocess, sys, tempfile
from pathlib import Path

PETS = Path(__file__).resolve().parent.parent / "assets" / "pets"
MAX_SIDE = 4096   # the largest texture every graphics card can hold


def run(*cmd):
    try:
        return subprocess.run([str(c) for c in cmd], check=True, capture_output=True, text=True).stdout
    except FileNotFoundError:
        sys.exit(f"{cmd[0]} is not installed")
    except subprocess.CalledProcessError as e:
        sys.exit(f"{cmd[0]} failed: {e.stderr.strip()[-400:]}")


def frames_of(src, tmp):
    src = Path(src).expanduser().resolve()
    if src.is_dir():
        found = sorted(p for p in src.iterdir() if p.suffix.lower() == ".png")
    elif src.is_file():
        run("ffmpeg", "-v", "error", "-i", src, "-pix_fmt", "rgba", tmp / "%05d.png")
        found = sorted(tmp.glob("*.png"))
    else:
        sys.exit(f"{src} doesn't exist")
    return found or sys.exit(f"no PNG frames in {src}")


def save(data):
    rows = [f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in data.items()]
    (PETS / "pets.json").write_text("{\n" + ",\n".join(rows) + "\n}\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pet")
    ap.add_argument("actions", nargs="+", metavar="action=source")
    ap.add_argument("--height", type=int, default=128, help="height of a frame in the sheet (default 128)")
    ap.add_argument("--fps", type=int)
    ap.add_argument("--faces", choices=["left", "right"], help="the way it looks; leave out if it faces you")
    a = ap.parse_args()
    if not re.fullmatch(r"[a-z][a-z0-9_]*", a.pet):
        sys.exit("a pet's name is small letters, digits and _")
    with tempfile.TemporaryDirectory() as t:
        frames, actions = [], {}
        for i, item in enumerate(a.actions):
            name, _, src = item.partition("=")
            reuse = re.fullmatch(r"(\w+):(\d+)-(\d+)", src)
            if not re.fullmatch(r"[a-z]+", name) or not src:
                sys.exit(f"write actions as name=source, not {item!r}")
            if reuse and reuse[1] in actions:
                start, end = actions[reuse[1]]
                first, last = start + int(reuse[2]), start + int(reuse[3])
                if not first <= last <= end:
                    sys.exit(f"{item}: {reuse[1]} has frames 0-{end - start}")
                actions[name] = [first, last]
                continue
            tmp = Path(t) / str(i)
            tmp.mkdir()
            new = frames_of(src, tmp)
            actions[name] = [len(frames), len(frames) + len(new) - 1]
            frames += new
        sizes = set(run("magick", "identify", "-format", "%wx%h\n", *frames).split())
        if len(sizes) != 1:
            sys.exit("every frame must have the same canvas size; found " + ", ".join(sorted(sizes)))
        # one crop for all frames, so nothing jumps between actions
        box = run("magick", *frames, "-background", "none", "-layers", "merge", "-alpha", "extract", "-threshold", "4%", "-format", "%@", "info:")
        w, h, x, y = map(int, re.findall(r"\d+", box))
        cw_full, ch_full = map(int, sizes.pop().split("x"))
        if (w, h) == (cw_full, ch_full):
            print("note: the frames fill their whole canvas. Is the background transparent?")
        x, y, w = max(0, x - 2), max(0, y - 2), min(cw_full, w + 4)   # none below: the feet touch the ground
        h += min(2, y + 2)
        ch = min(a.height, h)
        cw = round(w * ch / h)
        cols = max(1, min(len(frames), math.ceil(math.sqrt(len(frames) * ch / cw))))
        rows = math.ceil(len(frames) / cols)
        if max(cols * cw, rows * ch) > MAX_SIDE:
            sys.exit(f"{len(frames)} frames of {cw}x{ch} don't fit in one sheet; use fewer or a smaller --height")
        out = PETS / f"{a.pet}.png"
        run("magick", "montage", *frames, "-crop", f"{w}x{h}+{x}+{y}!", "-background", "none",
            "-geometry", f"{cw}x{ch}!+0+0", "-tile", f"{cols}x{rows}", Path(t) / "sheet.png")
        # 64 shades a channel look the same at this size and halve the file
        run("magick", Path(t) / "sheet.png", "-depth", "8", "-channel", "RGB", "+dither", "-posterize", "64", "+channel",
            "-background", "none", "-alpha", "background", "-strip", "-define", "png:compression-level=9",
            "-define", "png:compression-filter=5", f"PNG32:{out}")
    data = json.loads((PETS / "pets.json").read_text())
    entry = dict(data.get(a.pet, {}))
    entry.update(cell=[cw, ch], columns=cols, fps=a.fps or entry.get("fps", 24), actions=actions)
    if a.faces:
        entry["faces"] = a.faces
    data[a.pet] = entry
    save(data)
    print(f"{a.pet}: {len(frames)} frames of {cw}x{ch}, {out.stat().st_size // 1024} KB, " + ", ".join(actions))


if __name__ == "__main__":
    main()
