"""Shared code for the voice tools: the line table, the key list, file paths and the audio post-pass.

lines.csv (the script, edited by hand or in a spreadsheet; UTF-8, comma separated) has the columns
  speaker   one per romance option (KNIGHT_COMMANDER ... WINTER_DUCHESS) and ENEMY_LEADER (voices.json)
  key       the bark key the game asks for (bark_keys.toml), e.g. dawn_a_1, fight_lost
  text      what the subtitle shows. Empty = not written yet (skipped by bake.py, reported by check.py)
  tone      calm, warm, teasing, determined, worried, triumphant, sad, flustered, menace (voices.json _tones)
  say       optional: how to say it when the spelling misleads the model (e.g. "Kay-lith" for a name)
  context   when it plays (filled by scaffold.py from bark_keys.toml)
Game file: game/audio/vo/<speaker lowercase>/<key>.ogg, listed in game/audio/vo/vo_manifest.json.
"""
from __future__ import annotations

import csv
import json
import sys
import tomllib
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from common.config import ROOT  # noqa: E402

LINES = HERE / "lines.csv"
VOICES = HERE / "voices.json"
KEYS = HERE / "bark_keys.toml"
REF = HERE / "ref"
RAW = HERE / "raw"
BAKED = HERE / "baked.json"
OUT = ROOT / "game" / "audio" / "vo"   # inside the Godot project, so the game loads it as res://audio/vo
MANIFEST = OUT / "vo_manifest.json"
COLUMNS = ["speaker", "key", "text", "tone", "say", "context"]

TARGET_LUFS = -18.0      # per line, integrated (ASWG-R001 portable/handheld target; the Deck is the reference device)
PEAK_DBTP = -1.0         # true-peak ceiling
LEAD_S = 0.04            # silence kept before and after the words
MAX_PAUSE_S = 0.35       # longest pause kept inside a line
MOUTH_FPS = 20           # frames per second of the mouth track used by PortraitAnimator


def load_lines(path: Path = LINES) -> list[dict[str, str]]:
    if not path.exists():
        return []
    with open(path, newline="", encoding="utf-8-sig") as f:
        rows = [{c: (r.get(c) or "").strip() for c in COLUMNS} for r in csv.DictReader(f)]
    return [r for r in rows if r["speaker"] and r["key"]]


def save_lines(rows: list[dict[str, str]], path: Path = LINES) -> None:
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNS, lineterminator="\n")
        w.writeheader()
        for r in rows:
            w.writerow({c: r.get(c, "") for c in COLUMNS})


def load_voices() -> dict[str, Any]:
    return dict(json.loads(VOICES.read_text(encoding="utf-8")))


def speakers(voices: dict[str, Any]) -> list[str]:
    return [k for k in voices if not k.startswith("_")]


def expected_keys() -> dict[str, list[tuple[str, str]]]:
    """speaker -> [(key, context)] from bark_keys.toml."""
    with open(KEYS, "rb") as f:
        k = tomllib.load(f)
    out: dict[str, list[tuple[str, str]]] = {}
    for group in ("companion", "enemy_leader"):
        g = k[group]
        ctx: dict[str, str] = g.get("context", {})
        for sp in g["speakers"]:
            rows: list[tuple[str, str]] = []
            for key in g["keys"]:
                rows.append((key, _context(ctx, key)))
            out[sp] = rows
    return out


def _context(ctx: dict[str, str], key: str) -> str:
    """Context for a key: exact match, then without its number (quiet_word_01 -> quiet_word), then its first word."""
    import re
    for cand in (key, re.sub(r"_?\d+$", "", key), re.sub(r"_[A-Z_]+$", "", key), key.split("_")[0]):
        if cand in ctx:
            return ctx[cand]
    return ""


def file_of(row: dict[str, str]) -> Path:
    return OUT / row["speaker"].lower() / f"{row['key']}.ogg"


def bake_key(row: dict[str, str]) -> str:
    """What decides the take: a change to speaker, tone or spoken text re-bakes the line."""
    return f"{row['speaker']}:{row['tone'] or 'calm'}|{row['say'] or row['text']}"


# ---------------------------------------------------------------- audio post-pass (numpy only, pyloudnorm optional)

def frames_db(x: Any, sr: int, win: float = 0.02) -> tuple[Any, int]:
    import numpy as np
    w = max(1, int(sr * win))
    k = max(1, len(x) // w)
    fr = np.sqrt((x[:k * w].reshape(k, w) ** 2).mean(axis=1)) if len(x) >= w else np.array([np.sqrt((x ** 2).mean())])
    return 20 * np.log10(fr + 1e-9), w


def tidy(x: Any, sr: int) -> Any:
    """Trims silence to LEAD_S before and after the words and shortens inner pauses to MAX_PAUSE_S."""
    import numpy as np
    db, w = frames_db(x, sr)
    voiced = db > db.max() - 40
    if not voiced.any():
        return x
    idx = np.nonzero(voiced)[0]
    a = max(0, idx[0] * w - int(LEAD_S * sr))
    b = min(len(x), (idx[-1] + 1) * w + int(LEAD_S * sr))
    x = x[a:b]
    db, w = frames_db(x, sr)
    quiet = db < db.max() - 40
    keep = int(MAX_PAUSE_S / 0.02)
    out, i, n = [], 0, len(quiet)
    while i < n:
        if quiet[i]:
            j = i
            while j < n and quiet[j]:
                j += 1
            if j - i > keep:
                out.append(x[i * w:(i + keep // 2) * w])
                out.append(x[(j - (keep - keep // 2)) * w:j * w])
            else:
                out.append(x[i * w:j * w])
            i = j
        else:
            out.append(x[i * w:(i + 1) * w])
            i += 1
    out.append(x[n * w:])
    y = np.concatenate(out)
    f = min(len(y) // 4, int(0.01 * sr))   # 10 ms fades: no clicks
    if f > 0:
        y[:f] *= np.linspace(0, 1, f)
        y[-f:] *= np.linspace(1, 0, f)
    return y


def measure_lufs(x: Any, sr: int) -> float:
    """Integrated loudness (ITU-R BS.1770). Short lines are measured with silence padding to one 400 ms block."""
    import numpy as np
    try:
        import pyloudnorm as pyln
    except ImportError:   # gated RMS fallback (close to LUFS for speech)
        db, _ = frames_db(x, sr)
        act = db[db > db.max() - 30]
        return float(10 * np.log10(np.mean(10 ** (act / 10)) + 1e-12)) - 0.7
    pad = max(0, int(0.45 * sr) - len(x))
    xx = np.concatenate([x, np.zeros(pad, dtype=x.dtype)]) if pad else x
    return float(pyln.Meter(sr).integrated_loudness(xx))


def true_peak_db(x: Any) -> float:
    import numpy as np
    try:
        from scipy.signal import resample_poly
        up = resample_poly(x, 4, 1)
    except ImportError:
        up = x
    return float(20 * np.log10(np.abs(up).max() + 1e-9))


def normalise(x: Any, sr: int) -> Any:
    import numpy as np
    y = x * 10 ** ((TARGET_LUFS - measure_lufs(x, sr)) / 20)
    tp = true_peak_db(y)
    if tp > PEAK_DBTP:   # soft limit the few peaks above the ceiling (speech rarely needs more than 1-2 dB)
        c = 10 ** (PEAK_DBTP / 20) * 0.98
        y = np.tanh(y / c) * c
    return y.astype(np.float32)


def mouth_track(x: Any, sr: int) -> str:
    """'0'/'1' per 1/MOUTH_FPS s: mouth open when the voice is within 18 dB of its loudest frames."""
    import numpy as np
    db, w = frames_db(x, sr, 1 / MOUTH_FPS)
    top = np.percentile(db, 95)
    return "".join("1" if d > top - 18 else "0" for d in db)


# ---------------------------------------------------------------- liveliness (Jorn 2026-12-17: voices must not sound flat)

def pitch_stats(x: Any, sr: int) -> dict[str, float]:
    """Melody of a take: pitch range (10th-90th percentile, semitones), pitch SD (semitones) and median pitch (Hz).
    A flat, robotic take has a small range; a take far above or below the voice's own pitch sounds like someone else.
    Needs librosa (pyin)."""
    import numpy as np
    import librosa
    y = tidy(np.asarray(x, dtype=np.float64), sr).astype(np.float32)
    f0, voiced, _ = librosa.pyin(y, fmin=70, fmax=500, sr=sr, frame_length=1024)
    f0 = f0[voiced & ~np.isnan(f0)]
    if len(f0) < 5:
        return {"range_st": 0.0, "sd_st": 0.0, "f0": 0.0}
    st = 12 * np.log2(f0 / np.median(f0))
    return {"range_st": round(float(np.percentile(st, 90) - np.percentile(st, 10)), 2),
            "sd_st": round(float(np.std(st)), 2), "f0": round(float(np.median(f0)), 1)}


def shift_st(f0: float, ref_f0: float) -> float:
    """Semitones between two median pitches."""
    import math
    return 0.0 if f0 <= 0 or ref_f0 <= 0 else 12 * math.log2(f0 / ref_f0)
