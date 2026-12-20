#!/usr/bin/env python3
"""Synthesize the AQUA sound scheme.

Every sound is generated from maths (sines, FM bells, filtered noise), so the
theme ships no third-party audio. Run:  python3 generate.py <out-dir>
"""
import sys, wave, pathlib
import numpy as np

SR = 48000
OUT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).parent / "wav")
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, a=0.005, d=0.3, curve=4.0):
    x = np.arange(n) / SR
    att = np.clip(x / max(a, 1e-4), 0, 1)
    dec = np.exp(-np.maximum(x - a, 0) * curve / max(d, 1e-4))
    return att * dec


def bell(freq, sec, partials=((1, 1), (2.76, 0.45), (5.40, 0.25), (8.93, 0.12)), decay=1.2):
    x = t(sec)
    s = np.zeros_like(x)
    for ratio, amp in partials:
        s += amp * np.sin(2 * np.pi * freq * ratio * x) * np.exp(-x * decay * ratio ** 0.6)
    return s * env(len(x), 0.002, sec, 1.0)


def glass(freq, sec):
    # FM glass: a modulated sine with a bright attack that mellows out
    x = t(sec)
    idx = 2.2 * np.exp(-x * 9)
    s = np.sin(2 * np.pi * freq * x + idx * np.sin(2 * np.pi * freq * 3.5 * x))
    return s * env(len(x), 0.003, sec, 3.5)


def bubble(f0=380, f1=1100, sec=0.16):
    # a real bubble "bloop" is a sine whose pitch rises as the bubble shrinks
    x = t(sec)
    f = f0 + (f1 - f0) * (x / sec) ** 1.6
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * env(len(x), 0.004, sec, 5)


def lowpass(sig, cutoff):
    # one-pole low-pass; cutoff may be an array (sweeps)
    cutoff = np.broadcast_to(cutoff, sig.shape)
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(sig)
    acc = 0.0
    for i in range(len(sig)):
        acc = (1 - a[i]) * sig[i] + a[i] * acc
        y[i] = acc
    return y


def reverb(sig, mix=0.3, sec=1.2):
    # cheap feedback-delay "glass room"
    out = np.concatenate([sig, np.zeros(int(SR * sec))])
    for d, g in ((0.031, 0.5), (0.047, 0.42), (0.071, 0.35), (0.113, 0.28), (0.167, 0.2)):
        n = int(SR * d)
        tail = np.zeros_like(out)
        tail[n:] = out[:-n] * g
        for k in range(2):
            tail[n:] += tail[:-n] * g * 0.5
        out = out + tail * mix
    return out


def pan(sig, p=0.0):
    l = sig * np.sqrt(0.5 * (1 - p))
    r = sig * np.sqrt(0.5 * (1 + p))
    return np.stack([l, r], axis=1)


def write(name, sig, gain=0.8):
    if sig.ndim == 1:
        sig = pan(sig)
    peak = np.max(np.abs(sig)) or 1
    sig = sig / peak * gain
    fade = min(len(sig), int(SR * 0.01))
    sig[-fade:] *= np.linspace(1, 0, fade)[:, None]
    data = (sig * 32767).astype("<i2")
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wrote", OUT / f"{name}.wav", f"{len(sig) / SR:.2f}s")


def mixdown(parts, sec):
    out = np.zeros(int(SR * sec))
    for at, s in parts:
        i = int(at * SR)
        n = min(len(s), len(out) - i)
        out[i:i + n] += s[:n]
    return out


# --- the scheme ----------------------------------------------------------------
# notification: two glassy pings a fifth apart
write("notify", reverb(mixdown([(0, glass(1318.5, 0.9)), (0.09, glass(1975.5, 0.9) * 0.7)], 1.1), 0.35), 0.6)

# bubble: a little bloop (desktop clicks, small UI)
write("bubble", reverb(mixdown([(0, bubble()), (0.07, bubble(520, 1500, 0.12) * 0.5)], 0.3), 0.25), 0.55)

# workspace: a watery double bubble that rises in pitch
write("workspace", reverb(mixdown([(0, bubble(300, 900, 0.14)), (0.06, bubble(450, 1300, 0.12) * 0.7),
                                   (0.12, bubble(650, 1800, 0.1) * 0.45)], 0.35), 0.3), 0.5)

# swoosh: noise swept through a rising low-pass, for the launcher/orb
x = t(0.5)
noise = rng.standard_normal(len(x))
sweep = 300 + 5500 * np.sin(np.pi * x / 0.5) ** 2
sw = lowpass(noise, sweep) * np.sin(np.pi * x / 0.5) ** 1.5
sw += glass(2637, 0.5) * 0.08
write("swoosh", reverb(sw, 0.2), 0.45)

# toggle: a soft tick + tiny pluck
write("toggle", reverb(mixdown([(0, bell(1760, 0.25, decay=14) * 0.6), (0, bubble(900, 1300, 0.05) * 0.4)], 0.3), 0.15), 0.4)

# launch: a pop with a bright glint
write("launch", reverb(mixdown([(0, bubble(250, 700, 0.1)), (0.04, glass(2349, 0.5) * 0.35)], 0.6), 0.3), 0.5)

# close: the bubble pops (niri's close animation is a bubble pop). The launch
# sound backwards: a bright click, a falling bloop, a fading glint.
_n = int(SR * 0.014)
_click = lowpass(np.random.default_rng(7).standard_normal(_n), 5200) * env(_n, 0.0004, 0.014, 7) * 0.55
write("close", reverb(mixdown([(0, _click), (0.003, bubble(1500, 480, 0.12)), (0.035, glass(1568, 0.4) * 0.22)], 0.55), 0.28), 0.5)

# volume tick: a droplet
write("drop", reverb(bubble(700, 1600, 0.07), 0.2), 0.45)

# shutter: a screenshot. Two soft clicks of filtered noise (the blades
# opening and closing) and a little glint of glass between them
def _blade(sec=0.022, cut=5200):
    n = lowpass(np.random.default_rng(int(cut)).standard_normal(int(SR * sec)), cut)
    return n * env(len(n), 0.0006, sec, 6.0)
write("shutter", reverb(mixdown([(0, _blade()), (0.012, glass(2637, 0.35) * 0.18), (0.075, _blade(0.03, 3600) * 0.8)], 0.5), 0.22), 0.5)

# error: two soft descending glass tones
write("error", reverb(mixdown([(0, glass(659, 0.5)), (0.14, glass(494, 0.7))], 0.9), 0.3), 0.5)

# lock / unlock
write("lock", reverb(mixdown([(0, bell(784, 1.2, decay=2.5)), (0.1, bell(523, 1.4, decay=2.2) * 0.8)], 1.6), 0.4), 0.55)
write("unlock", reverb(mixdown([(0, bell(523, 1.0)), (0.08, bell(659, 1.0) * 0.8), (0.16, bell(784, 1.0) * 0.7),
                                (0.26, glass(1568, 1.0) * 0.4)], 1.4), 0.45), 0.6)

# startup chime: a warm pad (Cmaj9) blooming under a rising arpeggio of glass
sec = 5.5
x = t(sec)
pad = np.zeros_like(x)
for f, a in ((130.81, 0.5), (196.0, 0.4), (246.94, 0.35), (329.63, 0.3), (293.66, 0.25)):
    vib = 1 + 0.002 * np.sin(2 * np.pi * 4.5 * x)
    voice = np.sin(2 * np.pi * f * vib * x) + 0.3 * np.sin(2 * np.pi * f * 2.003 * x)
    pad += a * voice
pad *= np.clip(x / 1.6, 0, 1) * np.clip((sec - x) / 2.2, 0, 1)
pad = lowpass(pad, 1800)
arp = [(0.35, 523.25), (0.55, 659.25), (0.75, 783.99), (0.95, 987.77), (1.15, 1174.66), (1.4, 1567.98), (1.75, 2093.0)]
parts = [(0, pad * 0.5)] + [(at, glass(f, 2.6) * 0.32) for at, f in arp]
parts += [(1.9 + i * 0.11, bubble(500 + 120 * i, 1500 + 200 * i, 0.12) * 0.12) for i in range(6)]
start = reverb(mixdown(parts, sec), 0.55, 2.0)
write("startup", np.stack([start, np.roll(start, 240)], axis=1), 0.7)


# ── voices ──────────────────────────────────────────────────────────────
# A style can ask for a voice: the same sounds, transformed, in wav/<voice>/.
# A name missing from a voice falls back to the original (core/Sound.qml).
def read(path):
    with wave.open(str(path), "rb") as w:
        data = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32767
    return data.reshape(-1, 2)


def repitch(sig, ratio):
    # tape-style: ratio < 1 is lower and longer
    n = int(len(sig) / ratio)
    src = np.arange(n) * ratio
    return np.stack([np.interp(src, np.arange(len(sig)), sig[:, c]) for c in range(2)], axis=1)


def voice_deep(sig):
    # Dark Aero: a fourth lower, rounder, in a bigger darker room
    s = repitch(sig, 0.75)
    s = np.stack([lowpass(s[:, c], 2600) for c in range(2)], axis=1)
    return np.stack([reverb(s[:, c], 0.35, 1.6) for c in range(2)], axis=1)


def voice_ember(sig):
    # Frutiger Evil: lower, detuned against itself and driven warm
    a, b = repitch(sig, 0.84), repitch(sig, 0.82)
    n = min(len(a), len(b))
    s = a[:n] + 0.6 * b[:n]
    s = np.tanh(s / (np.max(np.abs(s)) or 1) * 2.2)
    return np.stack([lowpass(s[:, c], 4200) for c in range(2)], axis=1)


def voice_soft(sig):
    # Frutiger Zen: rounder and further away, a bell heard across water
    s = np.stack([lowpass(sig[:, c], 1800) for c in range(2)], axis=1)
    return np.stack([reverb(s[:, c], 0.45, 2.2) for c in range(2)], axis=1)


def voice_click(sig):
    # Frutiger Metro: only the attack, bright and dry, a tap on glass
    s = repitch(sig, 1.25)
    n = min(len(s), int(SR * 0.16))
    s = s[:n] - np.stack([lowpass(s[:n, c], 900) for c in range(2)], axis=1)
    return s * np.exp(-np.arange(n) / SR * 28)[:, None]


def voice_beep(sig):
    # DORFic: up a fourth, sampled coarse and stepped, like a 2000s console
    s = repitch(sig, 1.33)
    hold = 4                                    # 12 kHz sample-and-hold
    s = np.repeat(s[::hold], hold, axis=0)[:len(s)]
    s = np.round(s / (np.max(np.abs(s)) or 1) * 24) / 24
    return np.stack([lowpass(s[:, c], 7000) for c in range(2)], axis=1)


base = OUT
for voice, fx in (("deep", voice_deep), ("ember", voice_ember), ("soft", voice_soft), ("click", voice_click), ("beep", voice_beep)):
    OUT = base / voice
    OUT.mkdir(exist_ok=True)
    for f in sorted(base.glob("*.wav")):
        src = read(f)
        # keep each sound as loud as its original (saturation reads louder, so a bit under)
        write(f.stem, fx(src), float(np.max(np.abs(src))) * (0.8 if voice == "ember" else 1.0))
OUT = base
