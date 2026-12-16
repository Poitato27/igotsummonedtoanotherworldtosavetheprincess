"""Stand-in music, made from code: five looping tracks in a simple medieval style.

Each track is a small recipe (TRACKS below): tempo, key, mode, a chord path and which instruments play.
compose() turns a recipe into a stereo loop whose end joins its start with no click (the reverb tail and
any note that runs past the end are folded back to the start). Same recipe + seed = same file, every time.

These are placeholders with a clear, simple sound. The real score can come from the local ACE-Step
pipeline (docs/pipelines/audio.md); the game only cares about the file name.
"""
from __future__ import annotations

from dataclasses import dataclass, field

import numpy as np

from synth import (SR, bowed_bass, brass, choir, drum, flute, midi_hz, pad, place, pan, pluck, reverb,
                   rng, soft_clip, stereo)

MODES: dict[str, list[int]] = {
    "ionian": [0, 2, 4, 5, 7, 9, 11],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "aeolian": [0, 2, 3, 5, 7, 8, 10],
    "harmonic": [0, 2, 3, 5, 7, 8, 11],
}


@dataclass
class Track:
    bpm: int
    root: int                     # MIDI note of the key's home note (octave 3-ish)
    mode: str
    chords: list[int]             # scale degree (0-based) per bar; the loop is len(chords) bars
    seed: int
    beats: int = 4
    layers: set[str] = field(default_factory=set)
    drums: str = ""               # pattern name in DRUMS
    lead: str = "flute"           # flute | brass | none
    lead_density: float = 0.6     # how many 8th-note slots get a note
    arp: str = "up"               # lute pattern: up | broken | strum | none
    reverb_mix: float = 0.25
    gain: float = 1.0


# Drum patterns: one bar of 16th-note slots. Letters: T taiko, t tom, f frame drum, s snare, h shaker,
# j tambourine, '.' rest. Two rows play together.
DRUMS: dict[str, list[str]] = {
    "calm": ["f.......f...f...", "........h.......".replace("h", "h")],
    "march": ["f...f...f...f.f.", "..h...h...h...hh"],
    "jig": ["f..f..f..f..f.f.", "j.....j.....j..."],
    "heartbeat": ["T..T............", "................"],
    "battle": ["T...t.t.T...t.tt", "....s.......s..s"],
    "boss": ["T.T.t.T.T.T.tttt", "....s..s....s.ss"],
}


def _scale_note(tr: Track, degree: int, octave: int = 0) -> int:
    sc = MODES[tr.mode]
    o, d = divmod(degree, len(sc))
    return tr.root + sc[d] + 12 * (o + octave)


def _triad(tr: Track, degree: int, octave: int = 0) -> list[int]:
    return [_scale_note(tr, degree + k, octave) for k in (0, 2, 4)]


def _motif(tr: Track, r: np.random.Generator, slots: int) -> list[int | None]:
    """A melody shape over `slots` 8th notes: scale steps relative to the chord root, None = rest."""
    out: list[int | None] = []
    pos = int(r.integers(2, 5))
    for i in range(slots):
        strong = i % 4 == 0
        if r.random() > tr.lead_density and not strong:
            out.append(None)
            continue
        step = int(r.choice([-2, -1, -1, 0, 1, 1, 2, 3], p=[0.08, 0.2, 0.12, 0.1, 0.22, 0.12, 0.1, 0.06]))
        pos = int(np.clip(pos + step, 0, 9))
        if strong and pos % 2 == 1:   # chord tones on strong beats
            pos += 1 if pos < 9 else -1
        out.append(pos)
    return out


def compose(name: str, tr: Track) -> np.ndarray:
    r = rng(tr.seed)
    beat = 60.0 / tr.bpm
    bar = beat * tr.beats
    bars = len(tr.chords)
    total = bar * bars
    n = int(round(total * SR))
    mix = np.zeros((n, 2), dtype=np.float32)
    seed = tr.seed * 1000

    # Melody: an A A' B A' form built from two 2-bar motifs.
    slots = tr.beats * 2 * 2
    a = _motif(tr, r, slots)
    b = _motif(tr, r, slots)
    a2 = [(x if (x is None or i < slots - 3) else (x + int(r.integers(-1, 2)))) for i, x in enumerate(a)]
    form = [a, a2, b, a2]

    for bi, deg in enumerate(tr.chords):
        t0 = bi * bar
        seed += 37
        chord = _triad(tr, deg)
        # Drone / pad
        if "drone" in tr.layers and bi % 2 == 0:
            d = pad([midi_hz(_scale_note(tr, 0, -1)), midi_hz(_scale_note(tr, 4, -1))], bar * 2 + 0.6, seed, 900)
            place(mix, pan(d, 0.0), t0, 0.55, wrap=True)
        if "pad" in tr.layers:
            p = pad([midi_hz(m) for m in _triad(tr, deg, 1)], bar + 0.5, seed + 1, 1600)
            place(mix, pan(p, -0.3), t0, 0.35, wrap=True)
        if "choir" in tr.layers:
            c = choir([midi_hz(m) for m in _triad(tr, deg, 1)], bar + 0.6, seed + 2)
            place(mix, pan(c, 0.25), t0, 0.5, wrap=True)
        # Bass
        if "bass" in tr.layers:
            root = midi_hz(_scale_note(tr, deg, -1))
            for k in range(tr.beats):
                note = bowed_bass(root if k != 3 else midi_hz(_scale_note(tr, deg + 4, -1)), beat * 0.9, seed + 10 + k)
                place(mix, pan(note, 0.0), t0 + k * beat, 0.55, wrap=True)
        if "ostinato" in tr.layers:
            low = [midi_hz(_scale_note(tr, deg, -1)), midi_hz(_scale_note(tr, deg, 0))]
            for k in range(tr.beats * 2):
                note = bowed_bass(low[k % 2] if k % 4 != 3 else midi_hz(_scale_note(tr, deg + 2, -1)), beat * 0.45, seed + 20 + k)
                place(mix, pan(note, -0.15), t0 + k * beat / 2, 0.4, wrap=True)
        # Lute arpeggio
        if tr.arp != "none":
            notes = _triad(tr, deg, 0) + [_scale_note(tr, deg + 7, 0)]
            if tr.arp == "up":
                order, step = [0, 1, 2, 3, 2, 1, 0, 1], beat / 2
            elif tr.arp == "broken":
                order, step = [0, 2, 1, 3, 0, 2, 1, 2], beat / 2
            else:   # strum: chord on beats 1 and 3, short rolls
                order, step = [], beat
                for k in (0, 2) if tr.beats == 4 else (0,):
                    for j, m in enumerate(notes[:3]):
                        s = pluck(midi_hz(m + 12), beat * 1.6, seed + 30 + k * 4 + j, 0.55)
                        place(mix, pan(s, 0.35), t0 + k * beat + j * 0.018, 0.3, wrap=True)
            for k, idx in enumerate(order[: int(bar / step)]):
                s = pluck(midi_hz(notes[idx] + 12), beat * 1.2, seed + 40 + k, 0.5)
                place(mix, pan(s, 0.35 if k % 2 else 0.2), t0 + k * step, 0.33, wrap=True)
        # Lead
        if tr.lead != "none":
            motif = form[(bi // 2) % 4]
            half = (bi % 2) * (slots // 2)
            for k in range(slots // 2):
                deg_pos = motif[half + k]
                if deg_pos is None:
                    continue
                length = 1
                while half + k + length < len(motif) and motif[half + k + length] is None and length < 4:
                    length += 1
                m = _scale_note(tr, deg + deg_pos, 1)
                dur = beat / 2 * length * 0.95
                if tr.lead == "flute":
                    note = flute(midi_hz(m + 12), dur + 0.05, seed + 60 + k)
                    g = 0.42
                else:
                    note = brass(midi_hz(m), dur + 0.05, seed + 60 + k)
                    g = 0.34
                place(mix, pan(note, -0.1), t0 + k * beat / 2, g, wrap=True)
        # Drums
        if tr.drums:
            rows = DRUMS[tr.drums]
            per = bar / 16.0 if tr.beats == 4 else bar / 12.0
            for row in rows:
                for k, ch in enumerate(row[: (16 if tr.beats == 4 else 12)]):
                    if ch == ".":
                        continue
                    kind = {"T": "taiko", "t": "tom", "f": "frame", "s": "snare", "h": "shaker", "j": "tamb"}[ch]
                    pitch = 1.0 + 0.03 * float(r.uniform(-1, 1))
                    hit = drum(kind, seed + 80 + k, pitch)
                    vel = (0.9 if k % 4 == 0 else 0.65) * (0.8 + 0.2 * float(r.random()))
                    place(mix, pan(hit, 0.0 if kind in ("taiko", "frame") else 0.2), t0 + k * per, vel * 0.7, wrap=True)

    out = reverb(mix, 2.2 if tr.bpm < 110 else 1.5, tr.reverb_mix, seed=tr.seed, wrap=True)
    out = soft_clip(out * tr.gain, 1.2)
    return stereo(out)


TRACKS: dict[str, Track] = {
    # Start menu: calm and warm, a lute and a flute by the fire.
    "menu": Track(bpm=76, root=50, mode="dorian", chords=[0, 6, 3, 0, 0, 6, 4, 0, 2, 3, 6, 0, 5, 3, 4, 0], seed=11,
                  layers={"drone", "pad"}, drums="calm", lead="flute", lead_density=0.45, arp="up", reverb_mix=0.3),
    # Day in the castle: bright, busy courtyard, a dance feel.
    "day": Track(bpm=104, root=55, mode="mixolydian", chords=[0, 3, 6, 0, 0, 3, 4, 0, 3, 3, 0, 0, 6, 6, 4, 0], seed=23,
                 layers={"pad", "bass"}, drums="jig", lead="flute", lead_density=0.6, arp="broken", reverb_mix=0.2),
    # Night, before a fight: low, waiting, slow drum like a heartbeat.
    "night_prep": Track(bpm=68, root=45, mode="aeolian", chords=[0, 0, 5, 6, 0, 0, 3, 4, 5, 5, 3, 4, 0, 0, 6, 4], seed=37,
                        layers={"drone", "pad"}, drums="heartbeat", lead="flute", lead_density=0.3, arp="broken", reverb_mix=0.35),
    # Fight: driving drums and low strings, horn calls.
    "fight": Track(bpm=138, root=50, mode="aeolian", chords=[0, 0, 5, 6, 0, 0, 3, 4, 5, 5, 6, 6, 3, 3, 4, 4], seed=41,
                   layers={"ostinato", "pad"}, drums="battle", lead="brass", lead_density=0.5, arp="none", reverb_mix=0.18, gain=1.1),
    # Big fight / boss: heavier, a choir, harmonic minor.
    "boss": Track(bpm=148, root=48, mode="harmonic", chords=[0, 0, 5, 4, 0, 0, 5, 4, 3, 3, 0, 0, 1, 1, 4, 4], seed=53,
                  layers={"ostinato", "choir", "drone"}, drums="boss", lead="brass", lead_density=0.55, arp="none", reverb_mix=0.2, gain=1.15),
}

# Ambience loops (bus "Ambience"): made in ambience() below.
AMBIENCE: tuple[str, ...] = ("amb_night", "amb_day")


def ambience(name: str, sec: float = 40.0) -> np.ndarray:
    """Night: wind, crickets, a torch crackle. Day: light wind, birds, far-off courtyard knocks."""
    from synth import bandpass, exp_decay, highpass, lowpass, noise, sine, sweep
    n = int(sec * SR)
    r = rng(91 if name == "amb_night" else 92)
    out = np.zeros((n, 2), dtype=np.float32)
    # Wind: slow-moving filtered noise (made 1 s longer and wrapped so it loops).
    wind = lowpass(noise(sec, 1 if name == "amb_night" else 2), 500 if name == "amb_night" else 700)
    t = np.arange(n) / SR
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * t / sec * 3 + 1.0) * np.sin(2 * np.pi * t / sec * 2)
    out += pan(wind * swell.astype(np.float32), -0.2) * 0.5
    out += pan(lowpass(noise(sec, 3), 300) * swell[::-1].astype(np.float32), 0.3) * 0.35
    if name == "amb_night":
        # Crickets: short 4.5 kHz chirps in groups.
        for k in range(int(sec * 2.2)):
            at = float(r.uniform(0, sec))
            chirp = np.zeros(int(0.12 * SR), dtype=np.float32)
            for j in range(3):
                c = sine(4400 + float(r.uniform(-150, 150)), 0.025) * np.hanning(int(0.025 * SR)).astype(np.float32)
                chirp[int(j * 0.035 * SR): int(j * 0.035 * SR) + len(c)] += c
            place(out, pan(chirp, float(r.uniform(-0.9, 0.9))), at, 0.05, wrap=True)
        # Torch crackle.
        for k in range(int(sec * 4)):
            at = float(r.uniform(0, sec))
            pop = highpass(noise(0.01, 100 + k), 1500) * exp_decay(int(0.01 * SR), 0.006)
            place(out, pan(pop, 0.5), at, float(r.uniform(0.05, 0.18)), wrap=True)
        # A far owl now and then.
        for k in range(2):
            at = float(r.uniform(2, sec - 3))
            hoot = sine(sweep(420, 380, 0.35), 0.35) * np.hanning(int(0.35 * SR)).astype(np.float32)
            place(out, pan(lowpass(hoot, 900), -0.6), at, 0.06, wrap=True)
            place(out, pan(lowpass(hoot, 900), -0.6), at + 0.55, 0.05, wrap=True)
    else:
        # Birds: quick chirp sweeps in short phrases.
        for k in range(int(sec * 0.8)):
            at = float(r.uniform(0, sec))
            p = float(r.uniform(-0.9, 0.9))
            base = float(r.uniform(2500, 4200))
            for j in range(int(r.integers(2, 6))):
                d = float(r.uniform(0.04, 0.09))
                ch = sine(sweep(base * float(r.uniform(0.9, 1.1)), base * float(r.uniform(1.2, 1.6)), d), d)
                ch *= np.hanning(len(ch)).astype(np.float32)
                place(out, pan(ch, p), at + j * float(r.uniform(0.08, 0.14)), 0.06, wrap=True)
        # Far-off courtyard: a hammer on wood, a cart.
        for k in range(int(sec / 3)):
            at = float(r.uniform(0, sec))
            knock = bandpass(noise(0.08, 200 + k), 600, 2.0) * exp_decay(int(0.08 * SR), 0.04)
            for j in range(int(r.integers(1, 4))):
                place(out, pan(lowpass(knock, 1500), 0.6), at + j * 0.4, 0.12, wrap=True)
    return reverb(out, 1.2, 0.2, seed=93, wrap=True)
