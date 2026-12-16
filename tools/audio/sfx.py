"""Stand-in sound effects, made from code (tools/audio/synth.py). One function per sound id.

Each function returns a mono float32 array. bake.py peak-normalizes them, writes audio/sfx/<id>.wav and
lists them in audio/audio_manifest.json. To swap in a better sound later, drop a file with the same id
into audio/sfx/ and add it to OVERRIDES in bake.py (see docs/pipelines/audio.md).
"""
from __future__ import annotations

import numpy as np

from synth import (SR, adsr, bandpass, brass, drum, exp_decay, fade, highpass, lowpass, midi_hz, noise,
                   pluck, place, silence, sine, sweep, square)


def _bell(freq: float, sec: float, seed: int = 0) -> np.ndarray:
    n = int(sec * SR)
    partials = ((1.0, 1.0), (2.76, 0.4), (5.4, 0.2), (8.93, 0.1))
    out = sum(sine(freq * k, sec) * a * exp_decay(n, sec / (1 + i * 0.7)) for i, (k, a) in enumerate(partials))
    return out.astype(np.float32)


def _coin(seed: int, pitch: float = 1.0) -> np.ndarray:
    a = _bell(2100 * pitch, 0.35, seed) * 0.5
    b = _bell(2650 * pitch, 0.3, seed + 1) * 0.4
    out = silence(0.4)
    place(out, a, 0.0)
    place(out, b, 0.045)
    return out


def _whoosh(sec: float, seed: int, f0: float, f1: float) -> np.ndarray:
    n = int(sec * SR)
    nz = noise(sec, seed)
    out = silence(sec)
    steps = 12
    for i in range(steps):
        a, b = i * n // steps, (i + 1) * n // steps
        c = f0 * (f1 / f0) ** (i / (steps - 1))
        out[a:b] = bandpass(nz[a:b], c, 1.5)
    return out * adsr(n, sec * 0.45, 0.0, 1.0, sec * 0.5)


# ------------------------------------------------------------------ UI (bus "UI")

def ui_move() -> np.ndarray:
    return (sine(1400, 0.035) * exp_decay(int(0.035 * SR), 0.03) * 0.5).astype(np.float32)


def ui_confirm() -> np.ndarray:
    out = silence(0.18)
    place(out, pluck(midi_hz(79), 0.18, 2, 0.7), 0.0, 0.6)
    place(out, pluck(midi_hz(86), 0.14, 3, 0.7), 0.04, 0.5)
    return out


def ui_back() -> np.ndarray:
    out = silence(0.18)
    place(out, pluck(midi_hz(81), 0.15, 4, 0.5), 0.0, 0.5)
    place(out, pluck(midi_hz(74), 0.15, 5, 0.5), 0.045, 0.5)
    return out


def ui_error() -> np.ndarray:
    n = int(0.22 * SR)
    s = (square(155, 0.22, 7) + square(164, 0.22, 7)) * 0.3
    return lowpass(s, 1200) * adsr(n, 0.005, 0.05, 0.6, 0.06)


def ui_toggle() -> np.ndarray:
    return (pluck(midi_hz(84), 0.1, 6, 0.8) * 0.5).astype(np.float32)


def ui_open() -> np.ndarray:
    # A page / parchment flick.
    n = int(0.25 * SR)
    return (_whoosh(0.25, 8, 1500, 5000) * 0.5 + bandpass(noise(0.25, 9), 3000, 0.5) * exp_decay(n, 0.1) * 0.3).astype(np.float32)


# ------------------------------------------------------------------ shop and bench (bus "SFX")

def buy() -> np.ndarray:
    return _coin(10)


def sell() -> np.ndarray:
    out = silence(0.55)
    for i, p in enumerate((1.0, 1.12, 0.94)):
        place(out, _coin(20 + i, p) * 0.7, i * 0.06)
    return out


def reroll() -> np.ndarray:
    # Cards shuffled: quick paper ticks plus a soft whoosh.
    out = _whoosh(0.3, 30, 900, 3500) * 0.4
    for i in range(6):
        tick = bandpass(noise(0.02, 31 + i), 2500 + i * 300, 2.0) * exp_decay(int(0.02 * SR), 0.015)
        place(out, tick, 0.03 + i * 0.035, 0.7)
    return out


def lock() -> np.ndarray:
    n = int(0.15 * SR)
    clank = bandpass(noise(0.15, 40), 1800, 3.0) * exp_decay(n, 0.08)
    return (clank * 0.8 + _bell(1200, 0.15) * 0.2).astype(np.float32)


def unlock() -> np.ndarray:
    n = int(0.12 * SR)
    return (bandpass(noise(0.12, 41), 2600, 3.0) * exp_decay(n, 0.06) * 0.7).astype(np.float32)


def level_up() -> np.ndarray:
    out = silence(0.9)
    for i, m in enumerate((67, 71, 74, 79)):
        place(out, pluck(midi_hz(m), 0.6, 50 + i, 0.8), i * 0.07, 0.5)
    place(out, _bell(midi_hz(91), 0.8) * 0.25, 0.28)
    return out


def gold() -> np.ndarray:
    out = silence(0.7)
    for i in range(5):
        place(out, _coin(60 + i, 0.9 + 0.05 * i) * 0.6, i * 0.07)
    return out


def combine_2() -> np.ndarray:
    out = silence(1.0)
    place(out, _whoosh(0.35, 70, 400, 4000) * 0.5, 0.0)
    for i, m in enumerate((72, 76, 79, 84)):
        place(out, _bell(midi_hz(m), 0.7, 71 + i) * 0.3, 0.25 + i * 0.05)
    return out


def combine_3() -> np.ndarray:
    out = silence(1.6)
    place(out, _whoosh(0.5, 80, 300, 6000) * 0.5, 0.0)
    for i, m in enumerate((72, 76, 79, 84, 88, 91)):
        place(out, _bell(midi_hz(m), 1.0, 81 + i) * 0.3, 0.35 + i * 0.06)
    place(out, brass(midi_hz(60), 0.8, 89) * 0.3, 0.35)
    return out


def pick_up() -> np.ndarray:
    n = int(0.1 * SR)
    s = sine(sweep(300, 520, 0.1), 0.1) * adsr(n, 0.005, 0.03, 0.4, 0.05)
    return (s * 0.45 + bandpass(noise(0.1, 90), 1200, 1.0) * exp_decay(n, 0.04) * 0.2).astype(np.float32)


def place_unit() -> np.ndarray:
    n = int(0.18 * SR)
    thud = sine(sweep(140, 70, 0.18), 0.18) * exp_decay(n, 0.12)
    tap = bandpass(noise(0.18, 91), 700, 1.2) * exp_decay(n, 0.04)
    return (thud * 0.7 + tap * 0.4).astype(np.float32)


# ------------------------------------------------------------------ fight (bus "SFX")

def fight_start() -> np.ndarray:
    out = silence(1.4)
    place(out, brass(midi_hz(50), 0.9, 100) * 0.7, 0.0)
    place(out, brass(midi_hz(57), 0.6, 101) * 0.5, 0.0)
    place(out, drum("taiko", 102) * 0.9, 0.0)
    place(out, drum("taiko", 103, 0.9) * 0.7, 0.35)
    return out


def swing() -> np.ndarray:
    return _whoosh(0.18, 110, 600, 2200) * 0.6


def hit_sword() -> np.ndarray:
    n = int(0.22 * SR)
    ring = sum(sine(f, 0.22) * exp_decay(n, d) for f, d in ((2300, 0.15), (3700, 0.1), (5200, 0.06))) * 0.15
    crack = highpass(noise(0.22, 120), 2000) * exp_decay(n, 0.03) * 0.6
    thud = sine(sweep(160, 80, 0.22), 0.22) * exp_decay(n, 0.06) * 0.6
    return (ring + crack + thud).astype(np.float32)


def hit_heavy() -> np.ndarray:
    n = int(0.4 * SR)
    thud = sine(sweep(110, 45, 0.4), 0.4) * exp_decay(n, 0.25) * 0.9
    crunch = lowpass(noise(0.4, 130), 2500) * exp_decay(n, 0.08) * 0.6
    return (thud + crunch).astype(np.float32)


def arrow_shot() -> np.ndarray:
    n = int(0.25 * SR)
    twang = pluck(110, 0.25, 140, 0.3, 0.99) * 0.5
    zip_ = _whoosh(0.2, 141, 2500, 6000) * 0.35
    out = silence(0.3)
    place(out, twang, 0.0)
    place(out, zip_, 0.03)
    return out[: n + int(0.05 * SR)]


def magic_shot() -> np.ndarray:
    sec = 0.35
    n = int(sec * SR)
    f = sweep(900, 300, sec, 0.7)
    tone = (sine(f, sec) + 0.4 * sine(f * 1.5, sec)) * exp_decay(n, 0.3) * 0.4
    sparkle = highpass(noise(sec, 150), 6000) * exp_decay(n, 0.2) * 0.2
    return (tone + sparkle).astype(np.float32)


def cast() -> np.ndarray:
    sec = 0.7
    n = int(sec * SR)
    rise = sine(sweep(300, 1200, sec, 1.5), sec) * adsr(n, 0.4, 0.1, 0.8, 0.2) * 0.3
    shimmer = sum(_bell(midi_hz(m), 0.5, 160 + i) * 0.15 for i, m in enumerate((84, 88, 91)))
    out = silence(sec)
    out += rise
    place(out, shimmer, 0.35)
    place(out, _whoosh(0.3, 165, 500, 5000) * 0.3, 0.3)
    return out


def heal() -> np.ndarray:
    out = silence(0.8)
    for i, m in enumerate((76, 81, 85, 88)):
        place(out, _bell(midi_hz(m), 0.6, 170 + i) * 0.25, i * 0.05)
    place(out, highpass(noise(0.6, 175), 7000) * adsr(int(0.6 * SR), 0.2, 0.1, 0.5, 0.3) * 0.12, 0.0)
    return out


def shield() -> np.ndarray:
    sec = 0.5
    n = int(sec * SR)
    hum = (sine(220, sec) + 0.5 * sine(331, sec) + 0.3 * sine(442, sec)) * adsr(n, 0.02, 0.1, 0.5, 0.3) * 0.3
    clang = _bell(1100, 0.4) * 0.3
    out = silence(sec)
    out += hum
    place(out, clang, 0.0)
    return out


def death_enemy() -> np.ndarray:
    sec = 0.6
    n = int(sec * SR)
    fall = lowpass(noise(sec, 180), 900) * exp_decay(n, 0.25) * 0.6
    groan = square(sweep(140, 70, sec), sec, 6)
    groan = lowpass(groan, 600) * adsr(n, 0.02, 0.2, 0.3, 0.3) * 0.35
    return (fall + groan).astype(np.float32)


def death_ally() -> np.ndarray:
    out = silence(0.9)
    place(out, death_enemy() * 0.6, 0.0)
    for i, m in enumerate((69, 65, 62)):
        place(out, pluck(midi_hz(m), 0.5, 190 + i, 0.4) * 0.35, 0.05 + i * 0.12)
    return out


# ------------------------------------------------------------------ stingers (bus "Music", one-shot)

def win() -> np.ndarray:
    out = silence(2.2)
    notes = ((62, 0.0, 0.18), (66, 0.18, 0.18), (69, 0.36, 0.18), (74, 0.54, 1.2))
    for i, (m, at, d) in enumerate(notes):
        place(out, brass(midi_hz(m), d + 0.2, 200 + i) * 0.6, at)
    place(out, brass(midi_hz(62), 1.2, 210) * 0.4, 0.54)
    place(out, drum("taiko", 211) * 0.6, 0.54)
    return out


def lose() -> np.ndarray:
    out = silence(2.4)
    for i, (m, at) in enumerate(((62, 0.0), (61, 0.35), (58, 0.7))):
        place(out, brass(midi_hz(m - 12), 0.6 if i < 2 else 1.4, 220 + i) * 0.5, at)
    place(out, drum("taiko", 230, 0.8) * 0.6, 0.7)
    return out


def night_won() -> np.ndarray:
    out = silence(4.0)
    seq = ((62, 0.0), (66, 0.2), (69, 0.4), (74, 0.6), (71, 0.9), (74, 1.1), (78, 1.4))
    for i, (m, at) in enumerate(seq):
        place(out, brass(midi_hz(m), 0.5 if i < 6 else 2.0, 240 + i) * 0.5, at)
    for i, m in enumerate((50, 57, 62, 66)):
        place(out, brass(midi_hz(m), 2.2, 250 + i) * 0.25, 1.4)
    for k in range(4):
        place(out, drum("taiko", 260 + k) * 0.5, 1.4 + k * 0.0)
    return out


def night_lost() -> np.ndarray:
    out = silence(4.0)
    for i, (m, at) in enumerate(((57, 0.0), (56, 0.5), (53, 1.0), (50, 1.6))):
        place(out, brass(midi_hz(m), 0.7 if i < 3 else 2.2, 270 + i) * 0.45, at)
    for k in range(3):
        place(out, drum("taiko", 280 + k, 0.75) * 0.5, 1.6 + k * 0.6)
    return out


def night_card() -> np.ndarray:
    # A distant horn call: the night begins.
    out = silence(3.0)
    place(out, brass(midi_hz(50), 1.0, 290) * 0.5, 0.0)
    place(out, brass(midi_hz(57), 1.6, 291) * 0.45, 0.6)
    return lowpass(out, 2500)


# id -> (function, bus)
SOUNDS: dict[str, tuple] = {
    "ui_move": (ui_move, "UI"), "ui_confirm": (ui_confirm, "UI"), "ui_back": (ui_back, "UI"),
    "ui_error": (ui_error, "UI"), "ui_toggle": (ui_toggle, "UI"), "ui_open": (ui_open, "UI"),
    "buy": (buy, "SFX"), "sell": (sell, "SFX"), "reroll": (reroll, "SFX"), "lock": (lock, "SFX"),
    "unlock": (unlock, "SFX"), "level_up": (level_up, "SFX"), "gold": (gold, "SFX"),
    "combine_2": (combine_2, "SFX"), "combine_3": (combine_3, "SFX"), "pick_up": (pick_up, "SFX"),
    "place": (place_unit, "SFX"),
    "fight_start": (fight_start, "SFX"), "swing": (swing, "SFX"), "hit_sword": (hit_sword, "SFX"),
    "hit_heavy": (hit_heavy, "SFX"), "arrow_shot": (arrow_shot, "SFX"), "magic_shot": (magic_shot, "SFX"),
    "cast": (cast, "SFX"), "heal": (heal, "SFX"), "shield": (shield, "SFX"),
    "death_enemy": (death_enemy, "SFX"), "death_ally": (death_ally, "SFX"),
    "win": (win, "Music"), "lose": (lose, "Music"), "night_won": (night_won, "Music"),
    "night_lost": (night_lost, "Music"), "night_card": (night_card, "Music"),
}
