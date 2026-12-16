"""Small sound toolkit for the game's stand-in sounds and music (numpy only, no other libraries).

Everything here is deterministic: the same seed gives the same samples, on any PC. Sounds are float32
arrays in -1..1, mono unless a function says stereo (shape (n, 2)). Sample rate is SR.
"""
from __future__ import annotations

import numpy as np

SR: int = 44100
TAU: float = 2.0 * np.pi


def rng(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def t_axis(sec: float) -> np.ndarray:
    return np.arange(int(sec * SR), dtype=np.float32) / SR


def silence(sec: float) -> np.ndarray:
    return np.zeros(int(sec * SR), dtype=np.float32)


def midi_hz(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69.0) / 12.0)


# ------------------------------------------------------------------ envelopes

def adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    """Attack, decay (seconds), sustain level, release (seconds). The release fits inside n samples."""
    env = np.full(n, s, dtype=np.float32)
    ia, idd, ir = int(a * SR), int(d * SR), int(r * SR)
    ia = min(ia, n)
    if ia > 0:
        env[:ia] = np.linspace(0.0, 1.0, ia, dtype=np.float32)
    end_d = min(n, ia + idd)
    if end_d > ia:
        env[ia:end_d] = np.linspace(1.0, s, end_d - ia, dtype=np.float32)
    ir = min(ir, n)
    if ir > 0:
        env[n - ir:] *= np.linspace(1.0, 0.0, ir, dtype=np.float32)
    return env


def exp_decay(n: int, sec: float) -> np.ndarray:
    """Falls to about -60 dB after `sec` seconds."""
    return np.exp(-6.9 * np.arange(n, dtype=np.float32) / (sec * SR)).astype(np.float32)


def fade(x: np.ndarray, fin: float = 0.002, fout: float = 0.01) -> np.ndarray:
    y = x.copy()
    a, b = int(fin * SR), int(fout * SR)
    if a > 0:
        y[:a] *= np.linspace(0, 1, a, dtype=np.float32)[:, None] if y.ndim == 2 else np.linspace(0, 1, a, dtype=np.float32)
    if b > 0:
        y[-b:] *= np.linspace(1, 0, b, dtype=np.float32)[:, None] if y.ndim == 2 else np.linspace(1, 0, b, dtype=np.float32)
    return y


# ------------------------------------------------------------------ oscillators

def sine(freq: float | np.ndarray, sec: float, phase: float = 0.0) -> np.ndarray:
    n = int(sec * SR)
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    ph = np.cumsum(f) / SR * TAU + phase
    return np.sin(ph).astype(np.float32)


def saw(freq: float | np.ndarray, sec: float, harmonics: int = 24) -> np.ndarray:
    """Band-limited saw built from sines (soft, no aliasing)."""
    n = int(sec * SR)
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    ph = np.cumsum(f) / SR * TAU
    out = np.zeros(n, dtype=np.float64)
    top = float(np.max(f))
    for k in range(1, harmonics + 1):
        if k * top > SR * 0.45:
            break
        out += np.sin(ph * k) / k
    return (out * 0.6).astype(np.float32)


def square(freq: float | np.ndarray, sec: float, harmonics: int = 15) -> np.ndarray:
    n = int(sec * SR)
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    ph = np.cumsum(f) / SR * TAU
    out = np.zeros(n, dtype=np.float64)
    top = float(np.max(f))
    for k in range(1, harmonics * 2, 2):
        if k * top > SR * 0.45:
            break
        out += np.sin(ph * k) / k
    return (out * 0.8).astype(np.float32)


def noise(sec: float, seed: int) -> np.ndarray:
    return rng(seed).uniform(-1.0, 1.0, int(sec * SR)).astype(np.float32)


def sweep(f0: float, f1: float, sec: float, curve: float = 1.0) -> np.ndarray:
    """Frequency path from f0 to f1 (curve > 1 = stays near f0 longer)."""
    k = np.linspace(0.0, 1.0, int(sec * SR), dtype=np.float64) ** curve
    return (f0 * (f1 / f0) ** k) if f0 > 0 and f1 > 0 else (f0 + (f1 - f0) * k)


# ------------------------------------------------------------------ filters (FFT based: fast, zero phase)

def _spectrum_filter(x: np.ndarray, gain_fn) -> np.ndarray:
    n = x.shape[0]
    size = 1 << int(np.ceil(np.log2(max(2, n))))
    X = np.fft.rfft(x, size, axis=0)
    freqs = np.fft.rfftfreq(size, 1.0 / SR)
    g = gain_fn(freqs).astype(np.float64)
    if x.ndim == 2:
        g = g[:, None]
    return np.fft.irfft(X * g, size, axis=0)[:n].astype(np.float32)


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    return _spectrum_filter(x, lambda f: 1.0 / np.sqrt(1.0 + (f / cutoff) ** (2 * order)))


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    return _spectrum_filter(x, lambda f: 1.0 / np.sqrt(1.0 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))


def bandpass(x: np.ndarray, center: float, q: float = 1.0) -> np.ndarray:
    def g(f: np.ndarray) -> np.ndarray:
        r = np.maximum(f, 1e-3) / center
        return 1.0 / np.sqrt(1.0 + q * q * (r - 1.0 / r) ** 2)
    return _spectrum_filter(x, g)


def moving_lowpass(x: np.ndarray, start: float, end: float, steps: int = 32) -> np.ndarray:
    """Lowpass whose cutoff moves from start to end (in blocks, cross-faded)."""
    n = x.shape[0]
    out = np.zeros_like(x)
    edges = np.linspace(0, n, steps + 1).astype(int)
    pad = int(0.01 * SR)
    for i in range(steps):
        a, b = edges[i], edges[i + 1]
        c = start * (end / start) ** (i / max(1, steps - 1))
        lo, hi = max(0, a - pad), min(n, b + pad)
        seg = lowpass(x[lo:hi], c)
        out[a:b] = seg[a - lo:a - lo + (b - a)]
    return out


# ------------------------------------------------------------------ instruments

def pluck(freq: float, sec: float, seed: int, bright: float = 0.5, decay: float = 0.996) -> np.ndarray:
    """Karplus-Strong string (lute, harp). Works a whole period at a time, so it is fast."""
    n = int(sec * SR)
    period = max(2, int(round(SR / freq)))
    burst = rng(seed).uniform(-1, 1, period).astype(np.float32)
    burst = lowpass(burst, 800 + 6000 * bright, 1)
    out = np.zeros(n + period + 1, dtype=np.float32)
    out[:period] = burst
    i = period
    while i < n:
        j = min(i + period, n)
        prev = out[i - period:j - period]
        prev2 = out[i - period + 1:j - period + 1]
        out[i:j] = decay * 0.5 * (prev + prev2)
        i = j
    y = out[:n]
    return fade(y, 0.0005, 0.02)


def flute(freq: float, sec: float, seed: int, vibrato: float = 5.0) -> np.ndarray:
    """Soft wooden flute / recorder: sine + a little 2nd and 3rd harmonic + breath noise."""
    t = t_axis(sec)
    vib = 1.0 + 0.004 * np.sin(TAU * vibrato * t) * np.clip(t * 3.0, 0, 1)
    f = freq * vib
    tone = sine(f, sec) + 0.25 * sine(f * 2, sec) + 0.08 * sine(f * 3, sec)
    breath = bandpass(noise(sec, seed), freq * 2.0, 2.0) * 0.12
    env = adsr(len(t), 0.06, 0.1, 0.8, min(0.15, sec * 0.4))
    return ((tone + breath) * env * 0.5).astype(np.float32)


def pad(freqs: list[float], sec: float, seed: int, cutoff: float = 1800.0, detune: float = 0.006) -> np.ndarray:
    """Warm string/choir pad: a few detuned saws per note, low-passed, slow attack."""
    out = silence(sec)
    r = rng(seed)
    for f in freqs:
        for d in (-detune, 0.0, detune):
            out += saw(f * (1.0 + d + r.uniform(-0.001, 0.001)), sec, 16) * 0.25
    out = lowpass(out, cutoff, 2)
    env = adsr(len(out), min(0.6, sec * 0.3), 0.2, 0.9, min(0.8, sec * 0.3))
    return out * env / max(1, len(freqs))


def choir(freqs: list[float], sec: float, seed: int) -> np.ndarray:
    """'Aah' choir: pad pushed through two vowel formants."""
    p = pad(freqs, sec, seed, cutoff=4000, detune=0.009)
    vowel = bandpass(p, 700, 3.0) * 1.2 + bandpass(p, 1150, 4.0) * 0.8 + lowpass(p, 400) * 0.6
    return vowel.astype(np.float32)


def brass(freq: float, sec: float, seed: int) -> np.ndarray:
    """Horn stab: saw with a quick filter swell."""
    n = int(sec * SR)
    s = saw(freq, sec, 20) + 0.5 * saw(freq * 1.003, sec, 20)
    s = moving_lowpass(s, 500, 2500, 8) if sec > 0.15 else lowpass(s, 1500)
    return s * adsr(n, 0.04, 0.15, 0.7, min(0.2, sec * 0.4)) * 0.6


def bowed_bass(freq: float, sec: float, seed: int) -> np.ndarray:
    n = int(sec * SR)
    s = saw(freq, sec, 18) + 0.3 * square(freq * 0.5, sec, 6)
    return lowpass(s, 900, 2) * adsr(n, 0.02, 0.1, 0.8, 0.06) * 0.7


def drum(kind: str, seed: int, pitch: float = 1.0) -> np.ndarray:
    """kind: 'taiko' (big low), 'tom', 'frame' (hand drum), 'snare', 'shaker', 'tamb'."""
    if kind == "taiko":
        sec = 0.9
        body = sine(sweep(110 * pitch, 45 * pitch, sec, 0.4), sec) * exp_decay(int(sec * SR), 0.8)
        hit = lowpass(noise(0.05, seed), 1500) * exp_decay(int(0.05 * SR), 0.05)
        out = body * 0.9
        out[: len(hit)] += hit * 0.6
        return out
    if kind == "tom":
        sec = 0.45
        body = sine(sweep(180 * pitch, 90 * pitch, sec, 0.5), sec) * exp_decay(int(sec * SR), 0.4)
        out = body * 0.8
        h = lowpass(noise(0.03, seed), 3000) * exp_decay(int(0.03 * SR), 0.03)
        out[: len(h)] += h * 0.4
        return out
    if kind == "frame":
        sec = 0.35
        body = sine(sweep(150 * pitch, 110 * pitch, sec, 0.5), sec) * exp_decay(int(sec * SR), 0.3)
        slap = bandpass(noise(0.06, seed), 900, 1.0) * exp_decay(int(0.06 * SR), 0.05)
        out = body * 0.6
        out[: len(slap)] += slap * 0.5
        return out
    if kind == "snare":
        sec = 0.25
        nz = bandpass(noise(sec, seed), 2500, 0.7) * exp_decay(int(sec * SR), 0.2)
        body = sine(200 * pitch, sec) * exp_decay(int(sec * SR), 0.08)
        return (nz * 0.6 + body * 0.4).astype(np.float32)
    if kind == "shaker":
        sec = 0.09
        return (highpass(noise(sec, seed), 5000) * adsr(int(sec * SR), 0.015, 0.02, 0.3, 0.05) * 0.35).astype(np.float32)
    if kind == "tamb":
        sec = 0.22
        jing = sum(bandpass(noise(sec, seed + k), f, 8.0) for k, f in enumerate((6500, 8200, 9700)))
        return (jing * exp_decay(int(sec * SR), 0.18) * 0.5).astype(np.float32)
    raise ValueError(kind)


# ------------------------------------------------------------------ mixing helpers

def place(dst: np.ndarray, src: np.ndarray, at: float, gain: float = 1.0, wrap: bool = False) -> None:
    """Adds src into dst starting at `at` seconds. wrap=True folds overflow back to the start (loops)."""
    i = int(at * SR)
    n = dst.shape[0]
    if i >= n and not wrap:
        return
    i %= n
    end = i + src.shape[0]
    if end <= n:
        dst[i:end] += src * gain
    else:
        k = n - i
        dst[i:] += src[:k] * gain
        if wrap:
            rest = src[k:]
            while rest.shape[0] > 0:
                m = min(n, rest.shape[0])
                dst[:m] += rest[:m] * gain
                rest = rest[m:]


def pan(x: np.ndarray, p: float) -> np.ndarray:
    """Mono to stereo, p = -1 (left) .. 1 (right), constant power."""
    a = (p + 1.0) * np.pi / 4.0
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1).astype(np.float32)


def stereo(x: np.ndarray) -> np.ndarray:
    return x if x.ndim == 2 else pan(x, 0.0)


def reverb(x: np.ndarray, sec: float = 1.8, mix: float = 0.25, seed: int = 7, wrap: bool = False) -> np.ndarray:
    """Stereo hall made from decaying filtered noise (FFT convolution). wrap=True loops the tail."""
    x = stereo(x)
    n = int(sec * SR)
    r = rng(seed)
    out = np.zeros_like(x)
    for ch in range(2):
        ir = r.standard_normal(n).astype(np.float32) * exp_decay(n, sec)
        ir = lowpass(ir, 5000, 1)
        ir[: int(0.012 * SR)] = 0.0   # pre-delay
        ir /= np.sqrt(np.sum(ir * ir)) + 1e-9
        total = x.shape[0] + n
        size = 1 << int(np.ceil(np.log2(total)))
        wet = np.fft.irfft(np.fft.rfft(x[:, ch], size) * np.fft.rfft(ir, size), size)[:total]
        if wrap:
            body = wet[: x.shape[0]].copy()
            tail = wet[x.shape[0]:]
            while tail.shape[0] > 0:
                m = min(x.shape[0], tail.shape[0])
                body[:m] += tail[:m]
                tail = tail[m:]
            out[:, ch] = body
        else:
            out[:, ch] = wet[: x.shape[0]]
    return (x * (1.0 - mix) + out * mix * 1.4).astype(np.float32)


def soft_clip(x: np.ndarray, drive: float = 1.0) -> np.ndarray:
    return (np.tanh(x * drive) / np.tanh(drive)).astype(np.float32)


def peak_normalize(x: np.ndarray, db: float = -1.0) -> np.ndarray:
    p = float(np.max(np.abs(x))) + 1e-9
    return (x * (10 ** (db / 20.0) / p)).astype(np.float32)
