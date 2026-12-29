#!/usr/bin/env python3
"""Checks scripts/aqua-niri.py: every option in Settings › Windows and
Mouse & keyboard, against the niri that's installed.

    tests/niri/check.py

Each option is written to a throwaway niri config, accepted by `niri validate`
(aqua-niri.py does that itself), and read back the way niri merges files.
Your own config isn't touched.
"""
import importlib.util
import os
import shutil
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
TMP = tempfile.mkdtemp(prefix="aqua-niri-test.")
os.environ["XDG_CONFIG_HOME"] = TMP
NIRI = os.path.join(TMP, "niri")
spec = importlib.util.spec_from_file_location("aqua_niri", os.path.join(ROOT, "quickshell/scripts/aqua-niri.py"))
an = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(an)
an.system_xkb = lambda: {"layout": "de,us", "variant": "nodeadkeys,", "options": "compose:ralt"}

failed = 0


def ok(name, good, why=""):
    global failed
    failed += not good
    if not good or "-v" in sys.argv:
        print(("ok   " if good else "FAIL ") + name + ("" if good else "  " + str(why)))


def fresh(config=None):
    shutil.rmtree(NIRI, ignore_errors=True)
    os.makedirs(NIRI)
    for f in ("aqua.kdl", "shortcuts.kdl"):
        shutil.copy(os.path.join(ROOT, "niri", f), NIRI)
    for f in ("aqua-rules.kdl", "aqua-outputs.kdl"):
        open(os.path.join(NIRI, f), "w").close()
    if config is None:
        config = open(os.path.join(ROOT, "niri", "config.kdl")).read()
    write("config.kdl", config)


def write(name, text):
    with open(os.path.join(NIRI, name), "w") as fh:
        fh.write(text)


def read(name):
    with open(os.path.join(NIRI, name)) as fh:
        return fh.read()


def now():
    return an.Config(ours=True).report()["now"]


# 1. every option, one at a time and all together
VALUES = {
    "focusFollows": ["off", "any", "visible"], "warpPointer": [True, False], "backAndForth": [True, False],
    "hideTyping": [True, False], "hideIdle": [3, 0], "middlePaste": [False, True],
    "keyboardLayouts": [[{"l": "fr", "v": "bepo"}, {"l": "gb", "v": ""}]], "layoutSwitch": ["grp:alt_shift_toggle", ""],
    "capsKey": ["ctrl:nocaps", ""], "repeatDelay": [250], "repeatRate": [40], "numlock": [True, False], "layoutPerWindow": [True, False],
    "titleBars": [True, False], "frames": [True, False], "frameWidth": [7], "shadows": [False, True], "gaps": [0, 32.5],
    "newWidth": [0.333, 1], "centre": ["always", "on-overflow", "never"], "centreSingle": [True, False], "tabs": [True, False],
    "emptyAbove": [True, False], "windowMotion": [False, True], "windowSpeed": [2, 0.5], "hotCorners": [[], ["top-right", "bottom-left"]],
    "overviewZoom": [0.3],
}
for d in ("mouse", "touchpad"):
    VALUES.update({d + "Speed": [-0.5, 1], d + "Accel": [False, True], d + "Natural": [True, False], d + "Scroll": [0.5, 3],
                   d + "Left": [True, False], d + "Middle": [True, False]})
VALUES.update({"touchpadTap": [False, True], "touchpadDwt": [True, False], "touchpadDrag": [False, True],
               "touchpadDragLock": [True, False], "touchpadClick": ["clickfinger", "button-areas"], "touchpadOffWithMouse": [True, False]})

fresh()
base = now()
ok("every option is tested", set(VALUES) | {"frameColour"} == set(base), set(base) ^ set(VALUES))
ok("every option has its place", set(an.PATHS) == set(base), set(base) ^ set(an.PATHS))
for key, vals in VALUES.items():
    for v in vals:
        r = an.apply({key: v})
        got = now()
        ok(f"{key} = {v}", r["ok"] and got[key] == v, r.get("error") or got[key])
        others = {k: (base[k], got[k]) for k in base if k != key and got[k] != base[k]}
        ok(f"{key} = {v} leaves the rest alone", not others, others)
everything = {k: v[0] for k, v in VALUES.items()}
r = an.apply(dict(everything, frameColour="accent", accent="#ff0000", accent2="#00ff00"))
ok("all at once", r["ok"] and all(now()[k] == v for k, v in everything.items()), r.get("error") or now())
ok("accent frame", 'from="#ff0000" to="#00ff00"' in read(an.NAME))

# 2. nothing chosen: nothing written, and config.kdl is as it was
fresh()
mine = read("config.kdl")
an.apply({"focusFollows": "off"})
ok("switched off in config.kdl", "/-focus-follows-mouse" in read("config.kdl"), read("config.kdl"))
ok("a copy of config.kdl is kept", read("config.kdl.pre-options") == mine)
an.apply({"focusFollows": "off"})
ok("only once", read("config.kdl").count(an.MARK) == 1)
an.apply({})
ok("undone", read("config.kdl") == mine and read(an.NAME) == an.HEADER, read("config.kdl"))

# 3. what's yours stays: the rest of a section, and the system's keyboard
fresh('input {\n    mouse {\n        scroll-method "on-button-down"; scroll-button 274\n        accel-speed 0.4 // mine\n    }\n    warp-mouse-to-focus mode="center-xy"\n}\ninclude "./aqua.kdl"\n')
r = an.apply({"mouseNatural": True, "capsKey": "caps:escape", "warpPointer": False})
t = read(an.NAME)
ok("the rest of the mouse section stays", r["ok"] and "scroll-button 274" in t and "accel-speed 0.4" in t, t)
ok("the system's layouts and options stay", '"de,us"' in t and '"nodeadkeys,"' in t and '"compose:ralt,caps:escape"' in t, t)
ok("warp off", not now()["warpPointer"])

# 4. set after AQUA's include: it stays there, and Settings is told
fresh('include "./aqua.kdl"\nlayout {\n    gaps 3\n}\ninput {\n    keyboard { xkb { file "/tmp/x.xkb"; }; }\n}\n')
r = an.apply({"gaps": 40, "keyboardLayouts": [{"l": "fr", "v": ""}]})
ok("locked", r["locked"].get("gaps") == "config.kdl" and r["locked"].get("keyboardLayouts") == "config.kdl", r)
ok("config.kdl wins", now()["gaps"] == 3)

# 5. an option in the middle of a line isn't cut up, and is reported
fresh('input { focus-follows-mouse; }\ninclude "./aqua.kdl"\n')
r = an.apply({"focusFollows": "off"})
ok("one-line input left alone", r["ok"] and r["locked"].get("focusFollows") == "config.kdl" and "/-" not in read("config.kdl"), r)

# 6. no AQUA include, and a config niri doesn't take
fresh("input { }\n")
ok("no include is noticed", an.apply({"gaps": 4})["included"] is False)
fresh('nonsense 1\ninclude "./aqua.kdl"\n')
r = an.apply({"gaps": 4})
ok("a rejected config changes nothing", not r["ok"] and r["error"] and not os.path.exists(os.path.join(NIRI, an.NAME)), r)

# 7. values that could break out of the file
fresh()
r = an.apply({"keyboardLayouts": [{"l": 'us"; } spawn "x', "v": ""}], "layoutSwitch": 'grp:x"', "centre": 'never"', "accent": "red", "frameColour": "accent", "gaps": 1e9})
ok("odd values are dropped or kept in range", r["ok"] and "spawn" not in read(an.NAME) and now()["gaps"] == 100, read(an.NAME))

shutil.rmtree(TMP)
print("niri options: " + (f"{failed} failed" if failed else "all good"))
sys.exit(failed > 0)
