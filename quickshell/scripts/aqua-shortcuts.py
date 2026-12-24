#!/usr/bin/env python3
"""AQUA shortcuts: every keyboard shortcut, AQUA's and niri's, in one file.

The file is ~/.config/niri/shortcuts.kdl, a plain niri `binds { }` block in
groups, included from config.kdl. Settings › Shortcuts reads and writes it
through this script, and it's just as fine to edit by hand.

usage:
  aqua-shortcuts.py list          the shortcuts as JSON (moving config.kdl's own
                                  binds into shortcuts.kdl the first time)
  aqua-shortcuts.py save JSON     rewrite shortcuts.kdl from JSON ({"groups": [...]}),
                                  only if niri accepts the result
  aqua-shortcuts.py reset         back to AQUA's defaults (the old file is kept)
  aqua-shortcuts.py speed-up      once: point AQUA's shortcuts at aqua-do.sh, which
                                  answers faster than `qs ipc call`, and share one
                                  kitty between windows (the old file is kept)
  aqua-shortcuts.py path          where the file is

Every write is checked first: the whole niri config is copied to a scratch
folder with the new file in place and run through `niri validate`. If niri
says no, nothing changes and the error comes back. niri reloads the file by
itself once it's saved.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

NIRI = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "niri")
CONFIG = os.path.join(NIRI, "config.kdl")
FILE = os.path.join(NIRI, "shortcuts.kdl")
INCLUDE = 'include "./shortcuts.kdl"'
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
DEFAULTS = os.path.join(REPO, "niri", "shortcuts.kdl")

STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "aqua")
# how shortcuts.kdl reaches the shell. niri expands the ~
DO = "~/.config/quickshell/aqua/scripts/aqua-do.sh"
DO_HERE = os.path.join(os.path.dirname(NIRI), "quickshell", "aqua", "scripts", "aqua-do.sh")


def localise(text):
    """The same text, with aqua-do.sh where this config folder has it."""
    if os.path.realpath(DO_HERE) == os.path.realpath(os.path.expanduser(DO)):
        return text
    return text.replace(quote(DO), quote(DO_HERE))


HEADER = """\
// Keyboard shortcuts: AQUA's and niri's, all in one place.
//
// Edit them here or in AQUA Settings › Shortcuts (which rewrites this file,
// after checking it with `niri validate`). niri picks changes up on save.
//
//   Mod is the Super (Windows) key. Key names are XKB names: Return, Escape,
//   Page_Down, Slash, Print, XF86AudioMute… A line starting /- is switched off.
//   `// ── name ──` starts a group. hotkey-overlay-title names a shortcut in
//   niri's own list (Mod+Shift+/) as well as in Settings.
"""


# ---------------------------------------------------------------- KDL, enough of it
class Tok:
    __slots__ = ("kind", "text", "start", "end")

    def __init__(self, kind, text, start, end):
        self.kind, self.text, self.start, self.end = kind, text, start, end

    def __repr__(self):
        return f"{self.kind}:{self.text!r}"


SPECIAL = set('{};="')


def tokenize(s):
    """Tokens of a KDL document: words, strings, braces, ';', '=', newlines,
    comments (kept, they carry the groups) and slashdash."""
    out, i, n = [], 0, len(s)
    while i < n:
        c = s[i]
        if c == "\n":
            out.append(Tok("nl", "\n", i, i + 1)); i += 1
        elif c in " \t\r\ufeff":
            i += 1
        elif c == "\\" and s[i + 1:i + 2] in ("\n", "\r"):      # line continuation
            i = s.index("\n", i) + 1
        elif s.startswith("//", i):
            j = s.find("\n", i); j = n if j < 0 else j
            out.append(Tok("comment", s[i:j], i, j)); i = j
        elif s.startswith("/*", i):
            depth, j = 1, i + 2
            while j < n and depth:
                if s.startswith("/*", j): depth += 1; j += 2
                elif s.startswith("*/", j): depth -= 1; j += 2
                else: j += 1
            out.append(Tok("bcomment", s[i:j], i, j)); i = j
        elif s.startswith("/-", i):
            out.append(Tok("slashdash", "/-", i, i + 2)); i += 2
        elif c == '"':
            j = i + 1
            while j < n and s[j] != '"':
                j += 2 if s[j] == "\\" else 1
            out.append(Tok("str", s[i:j + 1], i, j + 1)); i = j + 1
        elif c == "r" and re.match(r'r#*"', s[i:]):
            hashes = re.match(r"r(#*)\"", s[i:]).group(1)
            close = '"' + hashes
            j = s.index(close, i + 2 + len(hashes))
            out.append(Tok("str", s[i:j + len(close)], i, j + len(close))); i = j + len(close)
        elif c in "{};=":
            out.append(Tok(c, c, i, i + 1)); i += 1
        else:
            j = i
            while j < n and not s[j].isspace() and s[j] not in SPECIAL and not s.startswith("//", j) and not s.startswith("/*", j):
                j += 1
            out.append(Tok("word", s[i:j], i, j)); i = j
    return out


def unquote(raw):
    if raw.startswith("r"):
        h = re.match(r"r(#*)\"", raw).group(1)
        return raw[2 + len(h):-(1 + len(h))]
    body, out, i = raw[1:-1], [], 0
    esc = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "\\": "\\", "/": "/", "b": "\b", "f": "\f"}
    while i < len(body):
        if body[i] == "\\" and i + 1 < len(body):
            nx = body[i + 1]
            if nx == "u" and body[i + 2:i + 3] == "{":
                j = body.index("}", i); out.append(chr(int(body[i + 3:j], 16))); i = j + 1; continue
            out.append(esc.get(nx, nx)); i += 2
        else:
            out.append(body[i]); i += 1
    return "".join(out)


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def find_block(toks, name="binds"):
    """(index of the `name` word, index of its closing brace) for each top-level
    `name { }` node, skipping slashdashed ones."""
    found, depth, i = [], 0, 0
    while i < len(toks):
        t = toks[i]
        if t.kind == "{": depth += 1
        elif t.kind == "}": depth -= 1
        elif depth == 0 and t.kind == "word" and t.text == name and not (i and toks[i - 1].kind == "slashdash"):
            j = i + 1
            while j < len(toks) and toks[j].kind not in ("{", ";", "nl"): j += 1
            if j < len(toks) and toks[j].kind == "{":
                d, k = 0, j
                while k < len(toks):
                    if toks[k].kind == "{": d += 1
                    elif toks[k].kind == "}":
                        d -= 1
                        if d == 0: break
                    k += 1
                found.append((i, k))
                i = k
        i += 1
    return found


GROUP = re.compile(r"^//\s*──+\s*(.*?)\s*─*\s*$")


def join_tokens(toks):
    """Action text from its tokens: `spawn "a" "b";`, one line."""
    out = ""
    for t in toks:
        if t.kind in ("nl", "comment", "bcomment"): continue
        if t.kind == ";": out = out.rstrip() + "; "; continue
        if t.kind == "=": out = out.rstrip() + "="; continue
        if out.endswith("="): out += t.text; continue
        if t.kind == "{": out += "{ "; continue
        if t.kind == "}": out = out.rstrip() + " } "; continue
        out += t.text + " "
    out = out.strip()
    if out and not out.endswith(";") and not out.endswith("}"):
        out += ";"
    return out


def parse_binds(toks, a, b):
    """The groups of shortcuts between toks[a] (`binds`) and toks[b] (its `}`)."""
    i = a + 1
    while toks[i].kind != "{": i += 1
    i += 1
    groups = [{"name": "", "binds": []}]
    note, disabled = [], False
    while i < b:
        t = toks[i]
        if t.kind == "nl":
            i += 1; continue
        if t.kind == "comment":
            m = GROUP.match(t.text.strip())
            if m:
                groups.append({"name": m.group(1), "binds": []}); note = []
            else:
                note.append(t.text.strip()[2:].strip())
            i += 1; continue
        if t.kind == "bcomment":
            i += 1; continue
        if t.kind == "slashdash":
            disabled = True; i += 1; continue
        if t.kind in ("word", "str"):
            keys = unquote(t.text) if t.kind == "str" else t.text
            props, title = [], ""
            j = i + 1
            while j < b and toks[j].kind not in ("{", ";", "nl"):
                if toks[j].kind == "word" and j + 2 < b and toks[j + 1].kind == "=":
                    k, v = toks[j].text, toks[j + 2].text
                    if k == "hotkey-overlay-title" and toks[j + 2].kind == "str":
                        title = unquote(v)
                    else:
                        props.append([k, v])
                    j += 3
                else:
                    j += 1
            action = ""
            if j < b and toks[j].kind == "{":
                d, k = 0, j
                while k < b:
                    if toks[k].kind == "{": d += 1
                    elif toks[k].kind == "}":
                        d -= 1
                        if d == 0: break
                    k += 1
                action = join_tokens(toks[j + 1:k])
                j = k + 1
            groups[-1]["binds"].append({"keys": keys, "title": title, "props": props, "action": action,
                                        "disabled": disabled, "note": " ".join(note)})
            note, disabled = [], False
            i = j; continue
        i += 1
    return [g for g in groups if g["binds"] or g["name"]]


def render(groups):
    lines = [HEADER, "binds {"]
    allkeys = [b["keys"] for g in groups for b in g["binds"]]
    pad = min(max([len(k) for k in allkeys] + [10]) + 1, 22)
    first = True
    for g in groups:
        if not first or g.get("name"):
            if not first: lines.append("")
        if g.get("name"):
            lines.append(f"    // ── {g['name']} ──")
        first = False
        for b in g["binds"]:
            if b.get("note"):
                lines.append(f"    // {b['note']}")
            keys = b["keys"].strip()
            head = ("/-" if b.get("disabled") else "") + keys.ljust(pad)
            props = ""
            if b.get("title"):
                props += f" hotkey-overlay-title={quote(b['title'])}"
            for k, v in b.get("props", []):
                props += f" {k}={v}"
            action = (b.get("action") or "").strip()
            if action and not action.endswith(";") and not action.endswith("}"):
                action += ";"
            lines.append(f"    {head}{props} {{ {action} }}".rstrip())
    lines.append("}")
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------- checking with niri
ANSI = re.compile(r"\x1b\[[0-9;]*m")


def validate(shortcuts_text, config_text=None):
    """None if niri accepts the config with these shortcuts (and, optionally, this
    config.kdl), else niri's complaint, cleaned up."""
    with tempfile.TemporaryDirectory(prefix="aqua-shortcuts.") as tmp:
        for f in os.listdir(NIRI):
            if f.endswith(".kdl"):
                shutil.copy(os.path.join(NIRI, f), tmp)
        with open(os.path.join(tmp, "shortcuts.kdl"), "w") as fh:
            fh.write(shortcuts_text)
        if config_text is not None:
            with open(os.path.join(tmp, "config.kdl"), "w") as fh:
                fh.write(config_text)
        r = subprocess.run(["niri", "validate", "-c", os.path.join(tmp, "config.kdl")],
                           capture_output=True, text=True)
        if r.returncode == 0:
            return None
        text = ANSI.sub("", r.stderr + r.stdout)
        keep = [ln for ln in text.splitlines() if ln.strip() and " DEBUG " not in ln and " INFO " not in ln]
        msg = "\n".join(keep[-14:]).replace(tmp + "/", "")
        return msg or "niri didn't accept the change"


def write_atomic(path, text):
    tmp = path + ".tmp"
    with open(tmp, "w") as fh:
        fh.write(text)
    os.replace(tmp, path)


def backup(path):
    if os.path.exists(path):
        shutil.copy(path, path + ".bak")


# ---------------------------------------------------------------- moving in
def ensure():
    """Make sure shortcuts.kdl exists and config.kdl includes it. The first
    time, config.kdl's own binds block moves over, comments and all."""
    if not os.path.exists(CONFIG):
        return "no niri config at " + CONFIG
    cfg = open(CONFIG).read()
    has_include = INCLUDE in cfg
    if os.path.exists(FILE) and has_include:
        return None
    toks = tokenize(cfg)
    blocks = find_block(toks)
    if not os.path.exists(FILE):
        if blocks:
            a, b = blocks[0]
            shortcuts = render(parse_binds(toks, a, b))
        elif os.path.exists(DEFAULTS):
            shortcuts = localise(open(DEFAULTS).read())
        else:
            shortcuts = render([])
    else:
        shortcuts = open(FILE).read()
    if blocks and not os.path.exists(FILE):
        a, b = blocks[0]
        start, end = toks[a].start, toks[b].end
        new_cfg = cfg[:start] + ("// Keyboard shortcuts live in shortcuts.kdl (AQUA Settings › Shortcuts).\n" + INCLUDE) + cfg[end:]
    elif not has_include:
        new_cfg = cfg.rstrip("\n") + "\n\n// Keyboard shortcuts (AQUA Settings › Shortcuts)\n" + INCLUDE + "\n"
    else:
        new_cfg = cfg
    err = validate(shortcuts, new_cfg)
    if err:
        return "couldn't move the shortcuts into shortcuts.kdl: " + err
    if new_cfg != cfg:
        shutil.copy(CONFIG, CONFIG + ".pre-shortcuts")
    if not os.path.exists(FILE):
        write_atomic(FILE, shortcuts)
    if new_cfg != cfg:
        write_atomic(CONFIG, new_cfg)
    return None


def other_binds():
    """Binds still defined outside shortcuts.kdl (another binds block in
    config.kdl or an include), read-only here: so conflicts show."""
    out = []
    for f in sorted(os.listdir(NIRI)):
        if not f.endswith(".kdl") or f == "shortcuts.kdl":
            continue
        try:
            text = open(os.path.join(NIRI, f)).read()
        except OSError:
            continue
        toks = tokenize(text)
        for a, b in find_block(toks):
            for g in parse_binds(toks, a, b):
                for bd in g["binds"]:
                    bd["file"] = f
                    out.append(bd)
    return out


def listing():
    err = ensure()
    groups = []
    if os.path.exists(FILE):
        text = open(FILE).read()
        toks = tokenize(text)
        blocks = find_block(toks)
        for a, b in blocks:
            groups += parse_binds(toks, a, b)
    return {"file": FILE, "config": CONFIG, "defaults": os.path.exists(DEFAULTS),
            "groups": groups, "elsewhere": other_binds(), "error": err,
            "mtime": os.path.getmtime(FILE) if os.path.exists(FILE) else 0}


def save(data):
    err = ensure()
    if err:
        return {"ok": False, "error": err}
    groups = data.get("groups", [])
    seen = {}
    for g in groups:
        for b in g.get("binds", []):
            k = b.get("keys", "").strip()
            if not k:
                return {"ok": False, "error": "A shortcut has no keys"}
            if not (b.get("action") or "").strip():
                return {"ok": False, "error": f"{k} doesn't do anything yet"}
            if b.get("disabled"):
                continue
            norm = "+".join(sorted(p.lower() for p in k.replace("Super", "Mod").split("+")))
            if norm in seen:
                return {"ok": False, "error": f"{k} is used twice"}
            seen[norm] = True
    text = localise(render(groups))
    err = validate(text)
    if err:
        return {"ok": False, "error": err}
    backup(FILE)
    write_atomic(FILE, text)
    return {"ok": True, "file": FILE}


def reset():
    if not os.path.exists(DEFAULTS):
        return {"ok": False, "error": "AQUA's default shortcuts aren't installed (" + DEFAULTS + ")"}
    text = localise(open(DEFAULTS).read())
    err = ensure()
    if err:
        return {"ok": False, "error": err}
    err = validate(text)
    if err:
        return {"ok": False, "error": err}
    if os.path.exists(FILE):
        shutil.copy(FILE, FILE + ".before-reset-" + time.strftime("%Y%m%d-%H%M%S"))
    write_atomic(FILE, text)
    return {"ok": True, "file": FILE}


def speed_up():
    """Only the words that start the command change; keys, titles, comments and
    layout stay as they are. Done once, so changing them back sticks."""
    mark = os.path.join(STATE, "shortcuts-direct")
    if os.path.exists(mark):
        return {"ok": True, "changed": 0}
    if not os.path.exists(FILE) or not os.access(DO_HERE, os.X_OK):
        return {"ok": False, "error": "no shortcuts.kdl, or no aqua-do.sh, yet"}
    old = open(FILE).read()
    new, a = re.subn(r'"qs"[ \t]+"-c"[ \t]+"aqua"[ \t]+"ipc"[ \t]+"call"(?=[ \t]+"(?:aqua|lock)")', lambda m: quote(DO), old)
    new, b = re.subn(r'spawn[ \t]+"kitty"[ \t]*;', 'spawn "kitty" "-1" "--instance-group" "aqua";', new)
    new = localise(new)
    if new != old:
        err = validate(new)
        if err:
            return {"ok": False, "error": err}
        shutil.copy(FILE, FILE + ".pre-direct")
        write_atomic(FILE, new)
    os.makedirs(STATE, exist_ok=True)
    open(mark, "w").close()
    return {"ok": True, "changed": a + b}


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    if cmd == "list":
        print(json.dumps(listing()))
    elif cmd == "save":
        raw = argv[2] if len(argv) > 2 else sys.stdin.read()
        print(json.dumps(save(json.loads(raw))))
    elif cmd == "reset":
        print(json.dumps(reset()))
    elif cmd == "speed-up":
        print(json.dumps(speed_up()))
    elif cmd == "path":
        print(FILE)
    elif cmd == "render-config":       # used to make AQUA's defaults from a config.kdl
        text = open(argv[2]).read()
        toks = tokenize(text)
        groups = []
        for a, b in find_block(toks):
            groups += parse_binds(toks, a, b)
        sys.stdout.write(render(groups))
    else:
        print(__doc__.strip())
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
