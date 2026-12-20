#!/usr/bin/env python3
"""Check style packs: shipped ones, plus any given on the command line.

  python3 -I tests/styles/check.py [pack.json ...]

Fails on JSON errors, unknown keys, malformed colours, glass dials out of
range, an unknown particle kind, a window palette WindowRules doesn't have,
or a sound voice generate.py doesn't make. Warns about fonts not installed
(Qt falls back, so the style still works). Also checks styles/aqua.json is
the same as the defaults in core/Style.qml, which are AQUA's own look.
"""
import glob, json, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
QS = os.path.join(ROOT, "quickshell")
KEYS = {"id", "name", "description", "order", "palette", "accent", "accent2", "glass", "shape",
        "type", "motion", "particles", "sounds", "windows", "wallpapers", "grade", "light"}
PALETTE = {"aqua", "ocean", "mint", "lime", "ice", "glass", "teal", "sky", "abyss", "deep",
           "sunGold", "coral", "text", "textDim", "textDark", "textShadow", "onAccent"}
GLASS = {"tint", "alpha", "deep", "deepAlpha", "inner", "stroke", "strokeDim", "shadow",
         "gloss", "glow", "rim", "gradient", "clarity"}
PARTICLES = {"bubbles", "embers", "leaves", "petals", "motes", "facets", "none"}
HEX = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})")

rules = open(os.path.join(QS, "services/WindowRules.qml")).read()
WINDOWS = set(json.loads(re.search(r"styleIds: (\[.*?\])", rules).group(1)))
gen = open(os.path.join(ROOT, "sounds/generate.py")).read()
VOICES = {""} | set(re.findall(r'\("(\w+)", voice_\w+\)', gen))
try:
    FONTS = subprocess.run(["fc-list", ":", "family"], capture_output=True, text=True).stdout
except FileNotFoundError:
    FONTS = None

def colour(v, n=(3, 4)):
    if isinstance(v, str):
        return bool(HEX.fullmatch(v))
    return isinstance(v, list) and len(v) in n and all(isinstance(x, (int, float)) and 0 <= x <= 1 for x in v)

def check(path):
    errs, warns = [], []
    try:
        p = json.load(open(path))
    except Exception as e:
        return [f"not JSON: {e}"], []
    errs += [f"unknown key {k!r}" for k in set(p) - KEYS]
    for k, v in p.get("palette", {}).items():
        if k not in PALETTE: errs.append(f"palette: unknown {k!r}")
        elif not colour(v): errs.append(f"palette.{k}: not a colour: {v!r}")
    for k in ("accent", "accent2"):
        if k in p and not (isinstance(p[k], str) and HEX.fullmatch(p[k])): errs.append(f"{k}: not #RRGGBB")
    g = p.get("glass", {})
    for k, v in g.items():
        if k not in GLASS: errs.append(f"glass: unknown {k!r}")
        elif k in ("tint", "deep") and not colour(v, (3,)): errs.append(f"glass.{k}: want [r, g, b] in 0..1")
        elif k in ("inner", "stroke", "strokeDim", "shadow") and not colour(v, (4,)): errs.append(f"glass.{k}: want [r, g, b, a] in 0..1")
        elif k in ("alpha", "deepAlpha", "clarity") and not (isinstance(v, (int, float)) and 0 <= v <= 1): errs.append(f"glass.{k}: want 0..1")
        elif k in ("gloss", "glow", "rim", "gradient") and not (isinstance(v, (int, float)) and 0 <= v <= 3): errs.append(f"glass.{k}: want 0..3")
    r = p.get("shape", {}).get("radius", 1)
    if not (isinstance(r, (int, float)) and 0 <= r <= 2): errs.append("shape.radius: want 0..2")
    s = p.get("motion", {}).get("speed", 1)
    if not (isinstance(s, (int, float)) and 0.25 <= s <= 3): errs.append("motion.speed: want 0.25..3")
    kind = p.get("particles", {}).get("kind", "bubbles")
    if kind not in PARTICLES: errs.append(f"particles.kind: {kind!r} is not one of {sorted(PARTICLES)}")
    if p.get("windows", "sky") not in WINDOWS: errs.append(f"windows: {p.get('windows')!r} is not one of {sorted(WINDOWS)}")
    if p.get("sounds", "") not in VOICES: errs.append(f"sounds: {p.get('sounds')!r} is not one of {sorted(VOICES)}")
    if not isinstance(p.get("wallpapers", []), list): errs.append("wallpapers: want a list of collection names")
    for k, v in p.get("grade", {}).items():
        if k not in ("tint", "tintPct", "vignette", "night", "glow", "dark"): errs.append(f"grade: unknown {k!r}")
        elif k in ("tintPct", "dark"):
            if not (isinstance(v, int) and not isinstance(v, bool) and 0 <= v <= 100): errs.append(f"grade.{k}: want a whole number 0..100")
        elif not (isinstance(v, str) and HEX.fullmatch(v)): errs.append(f"grade.{k}: want #RRGGBB")
    if FONTS is not None:
        for k, f in p.get("type", {}).items():
            if f not in FONTS: warns.append(f"type.{k}: font {f!r} isn't installed")
    return errs, warns

def defaults_match():
    # the defaults block in Style.qml is JS; quote its keys and it reads as JSON
    src = open(os.path.join(QS, "core/Style.qml")).read()
    block = src[src.index("defaults: ({") + len("defaults: ("):src.index("})", src.index("defaults: ({")) + 1]
    block = re.sub(r"//[^\n]*", "", block)
    block = re.sub(r"([{,]\s*)(\w+):", r'\1"\2":', block)
    d = json.loads(block)
    a = json.load(open(os.path.join(QS, "styles/aqua.json")))
    return [f"styles/aqua.json {k} differs from Style.qml defaults" for k in d if a.get(k) != d[k]]

paths = sys.argv[1:] or sorted(glob.glob(os.path.join(QS, "styles", "*.json")))
bad = 0
for path in paths:
    errs, warns = check(path)
    for e in errs: print(f"FAIL {os.path.basename(path)}: {e}")
    for w in warns: print(f"warn {os.path.basename(path)}: {w}")
    if not errs: print(f"ok   {os.path.basename(path)}")
    bad += bool(errs)
if not sys.argv[1:]:
    for e in defaults_match(): print("FAIL", e); bad += 1
sys.exit(1 if bad else 0)
