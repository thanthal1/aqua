#!/usr/bin/env python3
"""Ask the desktop portal for a file or folder; print the chosen path.

AQUA used zenity for this, but zenity is a GTK 4 app: it spends a second or
more starting GTK (much longer on a power-saver CPU) only to hand the request
to the portal, which then opens Files' own chooser. This talks to the portal
directly, so the only GTK startup left is the chooser's.

    pick.py [--directory] [--title TITLE] [--filter NAME PATTERN...]

Prints the path and exits 0, or exits 1 if the dialog was cancelled.
"""
import argparse
import sys
import urllib.parse

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("--directory", action="store_true")
ap.add_argument("--title", default="Choose a file")
ap.add_argument("--filter", nargs="+", metavar=("NAME", "PATTERN"))
args = ap.parse_args()

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
token = "aqua%d" % GLib.random_int_range(0, 1 << 30)
sender = bus.get_unique_name()[1:].replace(".", "_")
handle = "/org/freedesktop/portal/desktop/request/%s/%s" % (sender, token)

options = {
    "handle_token": GLib.Variant("s", token),
    "modal": GLib.Variant("b", True),
    "directory": GLib.Variant("b", args.directory),
}
if args.filter and not args.directory:
    name, patterns = args.filter[0], args.filter[1:]
    flt = (name, [(0, p) for p in patterns])
    options["filters"] = GLib.Variant("a(sa(us))", [flt])
    options["current_filter"] = GLib.Variant("(sa(us))", flt)

loop = GLib.MainLoop()
result = {"code": 2, "path": ""}


def on_response(_conn, _sender, _path, _iface, _signal, params):
    code, res = params.unpack()
    uris = res.get("uris") or []
    if code == 0 and uris:
        result["path"] = urllib.parse.unquote(urllib.parse.urlparse(uris[0]).path)
    result["code"] = code
    loop.quit()


# subscribe before asking, so a fast answer can't be missed
bus.signal_subscribe(
    "org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response",
    handle, None, Gio.DBusSignalFlags.NONE, on_response)

try:
    bus.call_sync(
        "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
        "org.freedesktop.portal.FileChooser", "OpenFile",
        GLib.Variant("(ssa{sv})", ("", args.title, options)),
        None, Gio.DBusCallFlags.NONE, -1, None)
except GLib.Error as e:
    print("pick: the file chooser portal isn't available: %s" % e.message, file=sys.stderr)
    sys.exit(3)

loop.run()
if result["path"]:
    print(result["path"])
    sys.exit(0)
sys.exit(1)
