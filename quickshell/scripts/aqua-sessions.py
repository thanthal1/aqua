#!/usr/bin/env python3
"""The desktops the login screen can start, as JSON.

Reads the session files every display manager uses:
  /usr/share/wayland-sessions/*.desktop   Wayland desktops (niri, GNOME, Plasma, Hyprland…)
  /usr/share/xsessions/*.desktop          X11 desktops, started through startx
                                          (only offered when startx is installed)
and prints [{"id", "name", "command", "type", "desktop"}], niri first.
A session whose TryExec isn't installed, or that's Hidden/NoDisplay, is left out.
AQUA_SESSION_DIRS (colon-separated) replaces the folders, for testing.
"""
import configparser
import glob
import json
import os
import re
import shlex
import shutil
import sys


def sessions():
    dirs = os.environ.get("AQUA_SESSION_DIRS")
    folders = ([(d, "wayland") for d in dirs.split(":")] if dirs else
               [("/usr/share/wayland-sessions", "wayland"), ("/usr/share/xsessions", "x11")])
    out, seen = [], set()
    for folder, kind in folders:
        if os.path.basename(folder.rstrip("/")) == "xsessions":
            kind = "x11"
        if kind == "x11" and not shutil.which("startx"):
            continue
        for path in sorted(glob.glob(os.path.join(folder, "*.desktop"))):
            cp = configparser.RawConfigParser(strict=False, interpolation=None)
            try:
                cp.read(path, encoding="utf-8")
                e = cp["Desktop Entry"]
            except (configparser.Error, KeyError, UnicodeDecodeError):
                continue
            if e.get("Hidden", "").lower() == "true" or e.get("NoDisplay", "").lower() == "true":
                continue
            exe = re.sub(r"\s*%[a-zA-Z]", "", e.get("Exec", "")).strip()
            if not exe:
                continue
            try_exec = e.get("TryExec", "").strip()
            if try_exec and not shutil.which(try_exec):
                continue
            sid = os.path.basename(path)[:-len(".desktop")]
            if (sid, kind) in seen:
                continue
            seen.add((sid, kind))
            command = shlex.split(exe)
            if kind == "x11":
                command = ["startx", "/usr/bin/env"] + command
            desktop = (e.get("DesktopNames", "") or sid).strip(";").split(";")[0]
            name = e.get("Name", sid) + (" (X11)" if kind == "x11" else "")
            out.append({"id": sid if kind == "wayland" else sid + "-x11", "name": name,
                        "command": command, "type": kind, "desktop": desktop})
    out.sort(key=lambda s: (s["id"] != "niri", s["type"] != "wayland", s["name"].lower()))
    return out


if __name__ == "__main__":
    json.dump(sessions(), sys.stdout)
    print()
