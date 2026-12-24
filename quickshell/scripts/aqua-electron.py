#!/usr/bin/env python3
"""Which installed apps are Electron apps: their desktop ids, as a JSON list.

Electron picks where to save logins by the desktop's name. It doesn't know
niri, so it saves them nowhere, even with gnome-keyring running. Apps.qml
starts the apps listed here with --password-store=gnome-libsecret.

An Electron app's program sits beside chrome_100_percent.pak and a resources
folder. Some start through a script that names the program, or Electron, and
Flatpaks keep it in their files. Prints [] when no keyring is installed: the
flag would be no use.
"""
import glob
import json
import os
import re
import shlex
import shutil

HOME = os.path.expanduser("~")
DATA = [os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share"] + \
       [d for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d]
for d in (HOME + "/.local/share/flatpak/exports/share", "/var/lib/flatpak/exports/share"):
    if d not in DATA:
        DATA.append(d)


def is_electron_dir(d):
    return os.path.exists(d + "/chrome_100_percent.pak") and os.path.isdir(d + "/resources")


def is_electron(argv):
    # `env A=b program`
    while argv and (os.path.basename(argv[0]) == "env" or re.match(r"\w+=", argv[0])):
        argv = argv[1:]
    if not argv:
        return False
    if os.path.basename(argv[0]) == "flatpak":
        app = next((a for a in argv[2:] if re.fullmatch(r"[\w-]+(\.[\w-]+){2,}", a)), None)
        for root in (HOME + "/.local/share/flatpak", "/var/lib/flatpak"):
            for depth in ("", "*/", "*/*/"):
                if app and any(is_electron_dir(os.path.dirname(p)) for p in
                               glob.glob(f"{root}/app/{app}/current/active/files/{depth}chrome_100_percent.pak")):
                    return True
        return False
    prog = shutil.which(argv[0])
    if not prog:
        return False
    prog = os.path.realpath(prog)
    if is_electron_dir(os.path.dirname(prog)):
        return True
    try:
        with open(prog, "rb") as f:
            head = f.read(16384)
    except OSError:
        return False
    if not head.startswith(b"#!"):
        return False
    text = head.decode("utf-8", "replace")
    if re.search(r"^[^#\n]*\belectron\d*\b", text, re.M):
        return True
    return any(is_electron_dir(os.path.dirname(os.path.realpath(p)))
               for p in re.findall(r"/(?:opt|usr/lib|usr/share)/[\w./-]+", text))


def main():
    if not any(os.path.exists(d + "/dbus-1/services/org.freedesktop.secrets.service") for d in DATA):
        print("[]")
        return
    seen, out = set(), []
    for d in DATA:
        for path in sorted(glob.glob(d + "/applications/*.desktop")):
            app = os.path.basename(path)[:-8]
            if app in seen:
                continue            # the user's own copy wins
            seen.add(app)
            try:
                text = open(path, encoding="utf-8", errors="replace").read()
                m = re.search(r"^Exec\s*=\s*(.+)$", text, re.M)
                if m and "--password-store" not in m.group(1) and is_electron(shlex.split(m.group(1))):
                    out.append(app)
            except (OSError, ValueError):
                continue
    print(json.dumps(out))


if __name__ == "__main__":
    main()
