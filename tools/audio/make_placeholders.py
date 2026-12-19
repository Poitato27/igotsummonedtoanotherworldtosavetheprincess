"""Makes the placeholder sounds the game plays until real ones are dropped in (GDD section 9, "Sound").

Every sound in game/data/audio/sounds.json gets a small synthesized stand-in in game/audio/placeholder/<id>.ogg:
simple chord loops for the music, filtered noise for the ambience, short tones for stings and effects. They
only prove the hookup (right sound at the right moment, the right loudness); they are meant to be replaced.

A real sound goes in game/audio/<kind>/<id>.ogg (or .wav) with the same id, and the game uses it instead of the
placeholder. See docs/audio.md.

    python tools/audio/make_placeholders.py            # writes every placeholder
    python tools/audio/make_placeholders.py music_day  # only these ids

Needs numpy and ffmpeg (with libvorbis) on the PATH. Same output every run (fixed seeds).
"""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
LIST = GAME / "data" / "audio" / "sounds.json"
OUT = GAME / "audio" / "placeholder"
SR = 22050


# ---------------------------------------------------------------- building blocks

def t_of(sec: float) -> np.ndarray:
    return np.arange(int(sec * SR)) / SR


def midi(n: float) -> float:
    return 440.0 * 2 ** ((n - 69) / 12)


def env_ad(n: int, attack: float, decay: float) -> np.ndarray:
    """Fast rise, then an exponential fall (decay = seconds to fall to about 1/e)."""
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(t - attack, 0) / max(decay, 1e-4))


def pluck(freq: float, sec: float, decay: float = 0.5, bright: float = 0.5) -> np.ndarray:
    """A lute-like note: a few harmonics, higher ones fading faster."""
    t = t_of(sec)
    y = np.zeros_like(t)
    for h in range(1, 7):
        y += (bright ** (h - 1)) / h * np.sin(2 * np.pi * freq * h * t) * np.exp(-t * h / (decay * 2.5))
    return y * env_ad(len(t), 0.004, decay * 3)


def pad(freqs: list[float], sec: float, fade: float = 0.6) -> np.ndarray:
    """A soft held chord: detuned sines with a slow swell in and out."""
    t = t_of(sec)
    y = np.zeros_like(t)
    for f in freqs:
        for d in (-0.6, 0.0, 0.6):
            y += np.sin(2 * np.pi * (f + d) * t) + 0.25 * np.sin(2 * np.pi * 2 * (f + d) * t)
    e = np.minimum(1, np.minimum(t / fade, (sec - t) / fade))
    return y * np.clip(e, 0, 1) / (len(freqs) * 3)


def saw(freq: float, sec: float, harmonics: int = 12) -> np.ndarray:
    t = t_of(sec)
    y = np.zeros_like(t)
    for h in range(1, harmonics + 1):
        y += np.sin(2 * np.pi * freq * h * t) / h
    return y


def noise(sec: float, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).standard_normal(int(sec * SR))


def band(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    """Band-pass by FFT. Circular, so a looped noise bed stays seamless."""
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    f[(hz < lo) | (hz > hi)] = 0
    return np.fft.irfft(f, len(x))


def thump(sec: float, f0: float = 90, f1: float = 40, decay: float = 0.18) -> np.ndarray:
    """A drum hit: a sine that slides down in pitch."""
    t = t_of(sec)
    f = f1 + (f0 - f1) * np.exp(-t / 0.05)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * env_ad(len(t), 0.002, decay)


def sweep(sec: float, f0: float, f1: float) -> np.ndarray:
    t = t_of(sec)
    f = f0 * (f1 / f0) ** (t / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def put(dst: np.ndarray, src: np.ndarray, at_sec: float, gain: float = 1.0, wrap: bool = False) -> None:
    """Adds src into dst at a time. wrap=True folds the tail round to the start (for seamless loops)."""
    i = int(at_sec * SR)
    n = len(src)
    if wrap:
        idx = (np.arange(n) + i) % len(dst)
        np.add.at(dst, idx, src * gain)
    else:
        end = min(len(dst), i + n)
        if end > i:
            dst[i:end] += src[: end - i] * gain


def norm(y: np.ndarray, peak: float = 0.8) -> np.ndarray:
    m = np.max(np.abs(y))
    return y if m == 0 else y * (peak / m)


# ---------------------------------------------------------------- music (loops)

def music_day() -> np.ndarray:
    """D major, 96 bpm, 8 bars: lute picking over a soft pad. Bright and calm, for planning."""
    beat = 60 / 96
    bars = [[62, 66, 69], [67, 71, 74], [69, 73, 76], [62, 66, 69], [71, 74, 78], [67, 71, 74], [69, 73, 76], [62, 66, 69]]
    sec = beat * 4 * len(bars)
    y = np.zeros(int(sec * SR))
    pattern = [0, 1, 2, 1, 0, 2, 1, 2]
    for b, chord in enumerate(bars):
        t0 = b * beat * 4
        put(y, pad([midi(n - 12) for n in chord], beat * 4 + 0.5, 0.5), t0, 0.5, wrap=True)
        for k, p in enumerate(pattern):
            put(y, pluck(midi(chord[p]), 1.2, 0.35, 0.45), t0 + k * beat / 2, 0.35, wrap=True)
        put(y, pluck(midi(chord[0] - 24), 2.0, 0.6, 0.3), t0, 0.5, wrap=True)
    return norm(y, 0.7)


NIGHT_BPM = 84
NIGHT_BARS = [[50, 53, 57], [46, 50, 53], [48, 52, 55], [45, 49, 52]]   # Dm Bb C A


def music_night_calm() -> np.ndarray:
    """D minor, 84 bpm, 4 bars: a low drone and slow harp notes. The quiet layer of the night theme."""
    beat = 60 / NIGHT_BPM
    sec = beat * 4 * len(NIGHT_BARS)
    y = np.zeros(int(sec * SR))
    for b, chord in enumerate(NIGHT_BARS):
        t0 = b * beat * 4
        put(y, pad([midi(n) for n in chord], beat * 4 + 0.8, 0.9), t0, 0.7, wrap=True)
        for k, n in enumerate([chord[0] + 12, chord[2] + 12, chord[1] + 12, chord[2] + 12]):
            put(y, pluck(midi(n), 2.0, 0.6, 0.35), t0 + k * beat, 0.22, wrap=True)
    t = t_of(sec)
    y += 0.12 * np.sin(2 * np.pi * midi(38) * t)   # D drone, whole number of cycles is not needed: quiet
    return norm(y, 0.6)


def music_night_tense() -> np.ndarray:
    """Same length and tempo as the calm layer: war drums and a low string ostinato. Faded in during fights."""
    beat = 60 / NIGHT_BPM
    sec = beat * 4 * len(NIGHT_BARS)
    y = np.zeros(int(sec * SR))
    rng = np.random.default_rng(7)
    for b, chord in enumerate(NIGHT_BARS):
        t0 = b * beat * 4
        for k in range(8):
            put(y, thump(0.5, 110, 45, 0.16), t0 + k * beat / 2, 1.0 if k % 2 == 0 else 0.5, wrap=True)
        for k in (1, 3):
            put(y, band(rng.standard_normal(int(0.15 * SR)), 900, 5000) * env_ad(int(0.15 * SR), 0.002, 0.04),
                t0 + k * beat, 0.35, wrap=True)
        for k in range(8):
            n = chord[0] - 12 + (0 if k % 2 == 0 else 7)
            s = band(saw(midi(n), beat / 2), 40, 1200) * env_ad(int(beat / 2 * SR), 0.01, 0.2)
            put(y, s, t0 + k * beat / 2, 0.3, wrap=True)
    return norm(y, 0.75)


def music_boss() -> np.ndarray:
    """D minor, 112 bpm, 4 bars: heavy drums and low brass. Plays for a boss fight."""
    beat = 60 / 112
    bars = [[50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52]]   # Dm Bb Gm A
    sec = beat * 4 * len(bars)
    y = np.zeros(int(sec * SR))
    for b, chord in enumerate(bars):
        t0 = b * beat * 4
        brass = sum(band(saw(midi(n), beat * 4, 10), 40, 1600) for n in chord)
        e = np.clip(np.minimum(t_of(beat * 4) / 0.15, (beat * 4 - t_of(beat * 4)) / 0.1), 0, 1)
        put(y, brass * e, t0, 0.18, wrap=True)
        for k in range(16):
            if k % 4 in (0, 3) or k == 10:
                put(y, thump(0.5, 120, 40, 0.2), t0 + k * beat / 4, 1.0, wrap=True)
        for k in range(4):
            put(y, band(noise(0.2, b * 10 + k), 1200, 6000) * env_ad(int(0.2 * SR), 0.002, 0.05),
                t0 + k * beat + beat / 2, 0.3, wrap=True)
    return norm(y, 0.8)


# ---------------------------------------------------------------- ambience (loops)

def amb_dawn() -> np.ndarray:
    """Wind over the wall and a few birds. 12 s loop."""
    sec = 12.0
    t = t_of(sec)
    wind = band(noise(sec, 1), 150, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * t / sec * 2) ** 2)
    y = wind * 0.5
    rng = np.random.default_rng(2)
    for _ in range(9):
        at = rng.uniform(0, sec)
        f = rng.uniform(2500, 4200)
        for k in range(rng.integers(2, 5)):
            c = sweep(0.09, f, f * rng.uniform(1.1, 1.4)) * env_ad(int(0.09 * SR), 0.005, 0.03)
            put(y, c, at + k * 0.13, 0.25, wrap=True)
    return norm(y, 0.5)


def amb_night() -> np.ndarray:
    """Torch crackle and far-off drums. 12 s loop."""
    sec = 12.0
    y = band(noise(sec, 3), 80, 400) * 0.25
    rng = np.random.default_rng(4)
    for _ in range(140):
        at = rng.uniform(0, sec)
        c = band(rng.standard_normal(int(0.01 * SR)), 1500, 7000) * env_ad(int(0.01 * SR), 0.0005, 0.002)
        put(y, c, at, rng.uniform(0.1, 0.5), wrap=True)
    for k in range(4):
        put(y, band(thump(0.8, 70, 35, 0.3), 30, 300), 1.5 + k * 3.0, 0.35, wrap=True)
        put(y, band(thump(0.8, 70, 35, 0.3), 30, 300), 2.0 + k * 3.0, 0.2, wrap=True)
    return norm(y, 0.5)


# ---------------------------------------------------------------- stings

def chord_hit(notes: list[int], sec: float, decay: float) -> np.ndarray:
    return sum(pluck(midi(n), sec, decay, 0.5) for n in notes)


def sting_win() -> np.ndarray:
    y = np.zeros(int(1.8 * SR))
    for k, n in enumerate([62, 66, 69]):
        put(y, pluck(midi(n), 1.0, 0.3), k * 0.11, 0.6)
    put(y, chord_hit([62, 66, 69, 74], 1.4, 0.5), 0.36, 0.5)
    return norm(y)


def sting_loss() -> np.ndarray:
    y = np.zeros(int(2.2 * SR))
    for k, n in enumerate([57, 53, 50]):
        put(y, pluck(midi(n), 1.4, 0.45, 0.35), k * 0.28, 0.6)
    put(y, pad([midi(38), midi(45)], 1.6, 0.4), 0.5, 0.5)
    return norm(y, 0.7)


def sting_heart() -> np.ndarray:
    y = np.zeros(int(2.4 * SR))
    for k, n in enumerate([69, 78, 81]):
        t = t_of(2.0)
        bell = (np.sin(2 * np.pi * midi(n) * t) + 0.3 * np.sin(2 * np.pi * midi(n) * 2.76 * t)) * env_ad(len(t), 0.005, 0.6)
        put(y, bell, k * 0.22, 0.5)
    return norm(y, 0.6)


def sting_boss() -> np.ndarray:
    y = np.zeros(int(2.6 * SR))
    put(y, thump(1.2, 100, 30, 0.45), 0, 1.0)
    brass = sum(band(saw(midi(n), 2.2, 10), 40, 1500) for n in [38, 45, 50, 53])
    e = np.clip(np.minimum(t_of(2.2) / 0.4, (2.2 - t_of(2.2)) / 0.6), 0, 1)
    put(y, brass * e, 0.1, 0.25)
    return norm(y, 0.85)


# ---------------------------------------------------------------- effects

def tick(sec: float, f: float, decay: float, seed: int = 0) -> np.ndarray:
    n = int(sec * SR)
    return (band(noise(sec, seed), f * 0.6, f * 1.6) + 0.5 * np.sin(2 * np.pi * f * t_of(sec))) * env_ad(n, 0.001, decay)


def coin(f: float = 2000, sec: float = 0.35) -> np.ndarray:
    t = t_of(sec)
    return (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 1.5 * t) + 0.3 * np.sin(2 * np.pi * f * 2.7 * t)) * env_ad(len(t), 0.001, 0.08)


def ui_click() -> np.ndarray:
    return norm(tick(0.06, 1800, 0.012), 0.5)


def buy() -> np.ndarray:
    y = np.zeros(int(0.4 * SR))
    put(y, coin(1900), 0)
    put(y, coin(2500), 0.07)
    return norm(y, 0.6)


def sell() -> np.ndarray:
    y = np.zeros(int(0.45 * SR))
    put(y, coin(2500), 0)
    put(y, coin(1700), 0.08)
    return norm(y, 0.6)


def reroll() -> np.ndarray:
    y = np.zeros(int(0.3 * SR))
    for k in range(5):
        put(y, tick(0.05, 1200 + k * 200, 0.015, k), k * 0.045, 0.7)
    return norm(y, 0.6)


def lock() -> np.ndarray:
    y = tick(0.12, 700, 0.03, 5) + 0.4 * coin(1100, 0.12)
    return norm(y, 0.6)


def star_up() -> np.ndarray:
    y = np.zeros(int(0.9 * SR))
    for k, n in enumerate([74, 78, 81, 86]):
        put(y, pluck(midi(n), 0.6, 0.15, 0.6), k * 0.07, 0.5)
    put(y, sweep(0.5, 800, 2400) * env_ad(int(0.5 * SR), 0.2, 0.15), 0, 0.15)
    return norm(y, 0.65)


def gold() -> np.ndarray:
    y = np.zeros(int(0.6 * SR))
    rng = np.random.default_rng(9)
    for k in range(6):
        put(y, coin(rng.uniform(1700, 2800), 0.3), k * 0.05 + rng.uniform(0, 0.02), rng.uniform(0.4, 0.8))
    return norm(y, 0.6)


def build() -> np.ndarray:
    y = np.zeros(int(0.7 * SR))
    for k in range(3):
        put(y, thump(0.25, 260, 160, 0.05), k * 0.18, 0.8)
        put(y, tick(0.1, 600, 0.02, k), k * 0.18, 0.32)
    return norm(y, 0.7)


def hit_melee() -> np.ndarray:
    y = band(noise(0.15, 11), 300, 4000) * env_ad(int(0.15 * SR), 0.001, 0.03)
    put(y, thump(0.15, 160, 70, 0.04), 0, 0.8)
    return norm(y, 0.55)


def hit_shot() -> np.ndarray:
    y = np.zeros(int(0.25 * SR))
    put(y, band(noise(0.12, 12), 1500, 6000) * env_ad(int(0.12 * SR), 0.06, 0.02), 0, 0.4)
    put(y, tick(0.08, 900, 0.015, 13), 0.1, 0.8)
    return norm(y, 0.5)


def cast() -> np.ndarray:
    t = t_of(0.5)
    y = sweep(0.5, 300, 1200) * (1 + 0.3 * np.sin(2 * np.pi * 18 * t)) * env_ad(len(t), 0.05, 0.15)
    y += 0.3 * band(noise(0.5, 14), 2000, 8000) * env_ad(len(t), 0.1, 0.1)
    return norm(y, 0.5)


def heal() -> np.ndarray:
    y = np.zeros(int(0.8 * SR))
    for k, n in enumerate([81, 85, 88]):
        t = t_of(0.6)
        put(y, np.sin(2 * np.pi * midi(n) * t) * env_ad(len(t), 0.01, 0.15), k * 0.08, 0.5)
    return norm(y, 0.45)


def fall() -> np.ndarray:
    y = np.zeros(int(0.6 * SR))
    put(y, thump(0.5, 120, 45, 0.12), 0, 1.0)
    put(y, band(noise(0.3, 15), 100, 1200) * env_ad(int(0.3 * SR), 0.005, 0.06), 0.02, 0.5)
    return norm(y, 0.6)


def wall_hit() -> np.ndarray:
    y = np.zeros(int(1.2 * SR))
    put(y, thump(1.0, 80, 28, 0.35), 0, 1.0)
    put(y, band(noise(1.0, 16), 60, 1500) * env_ad(int(1.0 * SR), 0.005, 0.25), 0, 0.6)
    return norm(y, 0.8)


MAKERS = {name: fn for name, fn in globals().items() if callable(fn) and (
    name.startswith(("music_", "amb_", "sting_")) or name in (
        "ui_click", "buy", "sell", "reroll", "lock", "star_up", "gold", "build",
        "hit_melee", "hit_shot", "cast", "heal", "fall", "wall_hit"))}


def write_ogg(y: np.ndarray, dst: Path) -> None:
    pcm = (np.clip(y, -1, 1) * 32767).astype(np.int16)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "x.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "2",
                        "-map_metadata", "-1", "-fflags", "+bitexact", str(dst)], check=True)


def main(argv: list[str]) -> int:
    ids = list(json.loads(LIST.read_text(encoding="utf-8"))["sounds"].keys())
    want = argv or ids
    missing = [i for i in ids if i not in MAKERS]
    if missing:
        print("no placeholder maker for:", ", ".join(missing))
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    for i in want:
        write_ogg(MAKERS[i](), OUT / f"{i}.ogg")
        print("wrote", (OUT / f"{i}.ogg").relative_to(ROOT).as_posix())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
