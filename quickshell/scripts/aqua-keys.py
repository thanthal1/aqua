#!/usr/bin/env python3
"""AQUA typing sounds: a soft bubble pop for every key you type, in any app.

Like the iPhone keyboard's clicks, but bubbly. Run by the shell while
Settings > Sound > Typing sounds is on.

Privacy: this reads key presses from the keyboard devices (your account is in
the `input` group), but it only ever looks at what *kind* of key it was —
a typing key, space, enter or delete — to pick a sound. It never records,
prints, logs or sends which key was pressed. While Ctrl, Alt or Super is held
it plays nothing, so shortcuts stay silent.

Latency: one long-running PipeWire stream (pw-cat) is fed small blocks just
ahead of real time, so a pop starts ~20 ms after the key instead of the
~100 ms it would take to start a player per keystroke. After a couple of
quiet seconds it stops writing, and the stream idles.

Settings are read from ~/.config/aqua/settings.json: sounds (master switch),
soundVolume, typingVolume.
"""
import json
import os
import select
import struct
import subprocess
import sys
import time

import numpy as np

SR = 48000
BLOCK = 240                      # 5 ms
LEAD = 0.018                     # how far ahead of real time we keep the stream
IDLE_AFTER = 2.0                 # stop feeding the stream after this much quiet
SETTINGS = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"),
                        "aqua", "settings.json")

EVENT = struct.Struct("llHHi")   # struct input_event on 64-bit Linux
EV_KEY, EV_REP_BIT, KEY_A = 1, 1 << 20, 30

# key code → kind of sound (codes from linux/input-event-codes.h)
SPACE = {57}
ENTER = {28, 96}
DELETE = {14, 111}               # backspace, delete
MODS_SILENCING = {29, 97, 56, 100, 125, 126}   # ctrl, alt, super (shift is fine)
TYPING = (set(range(2, 14)) | {15} | set(range(16, 28)) | set(range(30, 42))
          | set(range(43, 54)) | set(range(71, 84)) | {55, 74, 78, 98})


# ── the sounds ───────────────────────────────────────────────────────────
rng = np.random.default_rng()


def bloop(f0, f1, sec, curve=1.4, tick=0.25, decay=5.5):
    """A bubble: a sine whose pitch rises as it shrinks, plus a tiny wet tick."""
    n = int(SR * sec)
    x = np.arange(n) / SR
    f = f0 + (f1 - f0) * (x / sec) ** curve
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    att = np.clip(x / 0.0025, 0, 1)
    dec = np.exp(-x * decay / sec)
    s = s * att * dec
    if tick:
        k = int(SR * 0.004)
        noise = rng.standard_normal(k) * np.exp(-np.arange(k) / (SR * 0.0008))
        noise = np.convolve(noise, np.ones(6) / 6, "same")      # soften it
        s[:k] += tick * noise
    return s.astype(np.float32)


def place(*parts):
    """Mix (offset seconds, sound) pairs into one sound."""
    n = max(int(SR * o) + len(s) for o, s in parts)
    out = np.zeros(n, np.float32)
    for o, s in parts:
        i = int(SR * o)
        out[i:i + len(s)] += s
    return out


def semis(f, n):
    """f moved by n semitones."""
    return f * 2 ** (n / 12)


class Pops:
    """Makes every pop fresh, so no two are quite alike.

    Typing keys follow a wandering pitch: each key nudges it up or down
    (a random walk, pulled back toward the middle so it stays within about
    an octave), and adds its own small jitter. Consecutive keys sound
    related, like a stream of rising bubbles, rather than jumping about.
    Now and then a bubble comes out tiny or big. Holding delete sinks a
    little lower each repeat.
    """
    KEY_BASE, SPACE_BASE = 760.0, 400.0

    def __init__(self):
        self.drift = 0.0            # semitones from KEY_BASE
        self.sink = 0               # consecutive deletes
        self.last_delete = 0.0

    def make(self, kind):
        r = rng.uniform
        if kind == "key":
            self.drift = max(-7.0, min(7.0, self.drift * 0.82 + rng.normal(0, 1.6)))
            f = semis(self.KEY_BASE, self.drift + rng.normal(0, 0.7))
            size = rng.random()
            if size < 0.10:          # a tiny one: higher, quicker, quieter
                g = semis(f, r(4, 7))
                return bloop(g, g * r(1.9, 2.5), r(0.026, 0.034),
                             curve=r(1.0, 1.6), tick=r(0.10, 0.2)) * r(0.26, 0.34)
            if size > 0.93:          # a big one: lower and rounder
                g = semis(f, -r(4, 7))
                return bloop(g, g * r(1.8, 2.2), r(0.058, 0.07), curve=r(1.3, 1.8),
                             tick=r(0.15, 0.25), decay=4.8) * r(0.42, 0.5)
            return bloop(f, f * r(1.75, 2.5), r(0.038, 0.054), curve=r(1.1, 1.9),
                         tick=r(0.14, 0.32), decay=r(5.0, 6.2)) * r(0.36, 0.46)
        if kind == "space":
            f = semis(self.SPACE_BASE, rng.normal(0, 1.8))
            return bloop(f, f * r(1.7, 2.15), r(0.065, 0.085), curve=r(1.2, 1.7),
                         tick=r(0.12, 0.22), decay=r(4.6, 5.6)) * r(0.44, 0.52)
        if kind == "enter":
            f = semis(520.0, rng.normal(0, 1.5))
            parts = [(0.0, bloop(f, f * r(2.0, 2.4), r(0.055, 0.065)) * 0.45)]
            gap, step = r(0.036, 0.052), r(4, 8)
            g = semis(f, step)
            parts.append((gap, bloop(g, g * r(2.0, 2.4), r(0.055, 0.065)) * 0.4))
            if rng.random() < 0.25:  # sometimes a third, higher still
                h = semis(g, r(3, 6))
                parts.append((gap * 2, bloop(h, h * r(2.0, 2.4), 0.05) * 0.3))
            return place(*parts)
        if kind == "delete":
            now = time.monotonic()
            self.sink = self.sink + 1 if now - self.last_delete < 0.45 else 0
            self.last_delete = now
            f = semis(1250.0, -min(self.sink, 12) * 0.6 + rng.normal(0, 0.8))
            return bloop(f, f * r(0.5, 0.64), r(0.044, 0.056), curve=r(0.7, 1.0),
                         tick=r(0.15, 0.28)) * r(0.38, 0.45)
        return None


pops = Pops()


def kind(code, value):
    if value == 2:                                   # auto-repeat
        return "delete" if code in DELETE else None
    if code in SPACE:
        return "space"
    if code in ENTER:
        return "enter"
    if code in DELETE:
        return "delete"
    if code in TYPING:
        return "key"
    return None


# ── settings ─────────────────────────────────────────────────────────────
class Settings:
    def __init__(self):
        self.mtime = None
        self.gain = 0.5
        self.on = True

    def refresh(self):
        try:
            m = os.stat(SETTINGS).st_mtime
        except OSError:
            return
        if m == self.mtime:
            return
        self.mtime = m
        try:
            d = json.load(open(SETTINGS))
        except (OSError, ValueError):
            return
        self.on = bool(d.get("sounds", True)) and bool(d.get("typingSounds", True))
        self.gain = float(d.get("soundVolume", 0.55)) * float(d.get("typingVolume", 0.6))


# ── keyboards ────────────────────────────────────────────────────────────
def keyboards():
    """Event device paths of real keyboards: key events + auto-repeat + an A key."""
    out = []
    try:
        text = open("/proc/bus/input/devices").read()
    except OSError:
        return out
    for block in text.split("\n\n"):
        ev, keys, handlers = 0, "", ""
        for line in block.splitlines():
            if line.startswith("B: EV="):
                ev = int(line[6:], 16)
            elif line.startswith("B: KEY="):
                keys = line[7:]
            elif line.startswith("H: Handlers="):
                handlers = line[12:]
        if not (ev & (1 << EV_KEY)) or not (ev & EV_REP_BIT) or not keys:
            continue
        words = keys.split()
        if not (int(words[-1], 16) >> KEY_A) & 1:
            continue
        for h in handlers.split():
            if h.startswith("event"):
                out.append("/dev/input/" + h)
    return out


def tie_to_parent():
    """Exit when the shell that started us goes away (a crash or a restart
    must not leave a second player behind, doubling every pop)."""
    try:
        import ctypes
        import signal
        ctypes.CDLL("libc.so.6", use_errno=True).prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG
    except (OSError, AttributeError):
        pass
    return os.getppid()


def main(demo=False):
    parent = tie_to_parent()
    settings = Settings()
    settings.refresh()
    player = subprocess.Popen(
        ["pw-cat", "--playback", "--raw", "--format=f32", "--rate=%d" % SR, "--channels=1",
         "--latency=10ms", "--media-role=Notification",
         "-P", "media.name=AQUA typing sounds,node.name=aqua-typing", "-"],
        stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    fds = {}                       # fd → path
    held = set()                   # silencing modifiers held right now
    voices = []                    # [sound, position]
    play_head = 0.0                # monotonic time the next written sample plays at
    last_sound = 0.0
    next_scan = 0.0
    # --demo: "type" a short phrase through the same path, for testing
    script = []
    if demo:
        t0 = time.monotonic() + 0.3
        for i, c in enumerate("the quick fish blows bubbles\b\b\b\b\b\b\bbubbles\n"):
            script.append((t0 + i * 0.11, {" ": "space", "\n": "enter", "\b": "delete"}.get(c, "key")))

    while True:
        if demo and not script and not voices and time.monotonic() - last_sound > 0.4:
            player.stdin.close()
            player.wait()
            return
        while script and script[0][0] <= time.monotonic():
            voices.append([pops.make(script.pop(0)[1]) * settings.gain, 0])
            last_sound = time.monotonic()
        now = time.monotonic()
        if now >= next_scan:
            next_scan = now + 3
            if os.getppid() != parent:               # belt and braces for the above
                return
            settings.refresh()
            want = set(keyboards())
            for fd, p in list(fds.items()):
                if p not in want:
                    os.close(fd)
                    del fds[fd]
            for p in want - set(fds.values()):
                try:
                    fds[os.open(p, os.O_RDONLY | os.O_NONBLOCK)] = p
                except OSError:
                    pass

        feeding = bool(voices) or now - last_sound < IDLE_AFTER
        if feeding:
            timeout = max(0.0, play_head - LEAD - now)
        else:
            timeout = max(0.0, next_scan - now)
        if script:
            timeout = min(timeout, max(0.0, script[0][0] - now))
        ready, _, _ = select.select(list(fds), [], [], timeout)

        for fd in ready:
            try:
                data = os.read(fd, EVENT.size * 64)
            except OSError:
                os.close(fd)
                fds.pop(fd, None)
                continue
            for i in range(0, len(data) - EVENT.size + 1, EVENT.size):
                _, _, etype, code, value = EVENT.unpack_from(data, i)
                if etype != EV_KEY:
                    continue
                if code in MODS_SILENCING:
                    (held.add if value else held.discard)(code)
                    continue
                if value == 0 or held or not settings.on:
                    continue
                k = kind(code, value)
                if k:
                    voices.append([pops.make(k) * settings.gain, 0])
                    last_sound = time.monotonic()

        # keep the stream LEAD ahead of now while there's anything to play
        now = time.monotonic()
        if voices or now - last_sound < IDLE_AFTER:
            if play_head < now:                      # coming back from idle
                play_head = now
            while play_head - now < LEAD:
                block = np.zeros(BLOCK, np.float32)
                for v in voices:
                    snd, pos = v
                    part = snd[pos:pos + BLOCK]
                    block[:len(part)] += part
                    v[1] += BLOCK
                voices = [v for v in voices if v[1] < len(v[0])]
                np.clip(block, -1, 1, out=block)
                try:
                    player.stdin.write(block.tobytes())
                    player.stdin.flush()
                except BrokenPipeError:
                    sys.exit("aqua-keys: the audio stream closed")
                play_head += BLOCK / SR


if __name__ == "__main__":
    import signal
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        main(demo="--demo" in sys.argv)
    except KeyboardInterrupt:
        pass
