#!/usr/bin/env python3
"""Synthesise the retro sound effects into assets/audio/sfx/*.wav (stdlib only, deterministic).

    python3 tools/make_sfx.py

Code-made placeholder sound until we choose a final sound source. Each sound is a few
oscillators with pitch and volume envelopes, 22.05 kHz mono 16-bit.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"


def osc(kind, phase):
    p = phase % 1.0
    if kind == "sine":
        return math.sin(2 * math.pi * p)
    if kind == "square":
        return 1.0 if p < 0.5 else -1.0
    if kind == "tri":
        return 4 * abs(p - 0.5) - 1
    raise ValueError(kind)


def tone(dur, f0, f1, kind="square", vol=0.5, attack=0.004, curve=2.0):
    """Pitch glides f0 -> f1 (exponential), volume decays with (1-t)^curve."""
    n = int(dur * RATE)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 * (f1 / f0) ** t
        phase += f / RATE
        env = min(1.0, i / (attack * RATE + 1)) * (1 - t) ** curve
        out.append(vol * env * osc(kind, phase))
    return out


def noise(dur, vol=0.4, curve=3.0, lowpass=0.3, seed=1):
    rng = random.Random(seed)
    n = int(dur * RATE)
    out, y = [], 0.0
    for i in range(n):
        y += lowpass * (rng.uniform(-1, 1) - y)
        out.append(vol * (1 - i / n) ** curve * y * 2)
    return out


def mix(*parts, offsets=None):
    offsets = offsets or [0.0] * len(parts)
    n = max(int(o * RATE) + len(p) for p, o in zip(parts, offsets))
    out = [0.0] * n
    for p, o in zip(parts, offsets):
        s = int(o * RATE)
        for i, v in enumerate(p):
            out[s + i] += v
    return out


def save(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max(1e-9, max(abs(s) for s in samples))
    gain = min(1.0, 0.9 / peak)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in samples))


SOUNDS = {
    # Slingshot release: quick rising chirp plus air.
    "launch": lambda: mix(tone(0.12, 220, 880, "square", 0.35, curve=1.5), noise(0.1, 0.2, lowpass=0.6)),
    # Wall bounce: dry short tick.
    "wall": lambda: tone(0.05, 900, 600, "tri", 0.5, curve=3),
    # Monster hit: punchy blip, pitched up with the combo at runtime.
    "hit": lambda: mix(tone(0.08, 520, 300, "square", 0.4, curve=2.5), noise(0.04, 0.3, lowpass=0.8, seed=2)),
    # Kill: pop with a falling tail and a crunchy burst.
    "kill": lambda: mix(tone(0.16, 700, 160, "square", 0.4, curve=2), noise(0.14, 0.45, lowpass=0.5, seed=3)),
    # Boss kill: big low boom with a bright sparkle on top.
    "boss_kill": lambda: mix(tone(0.6, 160, 40, "square", 0.5, curve=1.5), noise(0.5, 0.5, curve=2, lowpass=0.2, seed=4),
                             tone(0.3, 1200, 2400, "tri", 0.2), offsets=[0, 0, 0.12]),
    # Monster reaches the line: low thud and a sour buzz.
    "leak": lambda: mix(tone(0.25, 140, 70, "square", 0.45, curve=1.5), tone(0.2, 180, 170, "square", 0.2)),
    # Fire spreads: soft whoosh.
    "fire": lambda: noise(0.22, 0.45, curve=1.5, lowpass=0.15, seed=5),
    # Zap: buzzy downward sweep.
    "zap": lambda: tone(0.1, 1600, 400, "square", 0.3, curve=1.2),
    # Wave start / upgrade pick: two-note chime.
    "chime": lambda: mix(tone(0.15, 660, 660, "tri", 0.4), tone(0.25, 990, 990, "tri", 0.4), offsets=[0, 0.09]),
}

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        save(name, make())
        print("wrote", OUT / f"{name}.wav")
