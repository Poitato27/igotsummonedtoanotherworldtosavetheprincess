"""Shared bits for bake.py and add.py: paths, loudness targets, the manifest, ffmpeg calls."""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import wave
from pathlib import Path

import numpy as np

ROOT: Path = Path(__file__).resolve().parents[2]
AUDIO: Path = ROOT / "audio"
MANIFEST: Path = AUDIO / "audio_manifest.json"
SR: int = 44100

# Loudness targets (LUFS, integrated). Voice lines are baked at -18 (docs/pipelines/voice.md), so music
# sits a bit under them and ambience well under. Short sounds are peak-normalized instead (LUFS is not
# useful under ~0.4 s) and set by ear with "db" in the manifest.
TARGETS: dict[str, float] = {"music": -20.0, "stinger": -19.0, "ambience": -27.0}
SFX_PEAK_DB: float = -3.0
MUSIC_PEAK_DB: float = -1.0


def ffmpeg() -> str:
    exe = shutil.which("ffmpeg")
    if exe is None:
        raise SystemExit("ffmpeg is needed (Windows: winget install Gyan.FFmpeg, then open a new terminal).")
    return exe


def write_wav(path: Path, x: np.ndarray) -> None:
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767.0).astype("<i2")
    ch = 1 if pcm.ndim == 1 else pcm.shape[1]
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def read_any(path: Path) -> np.ndarray:
    """Any audio file ffmpeg can read -> float32 stereo at 44.1 kHz."""
    raw = subprocess.run([ffmpeg(), "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype="<f4").reshape(-1, 2).copy()


def loudness(x: np.ndarray) -> float:
    """Integrated loudness (LUFS) measured by ffmpeg's EBU R128 meter."""
    data = np.clip(x, -1, 1).astype("<f4")
    ch = 1 if data.ndim == 1 else 2
    res = subprocess.run([ffmpeg(), "-hide_banner", "-nostats", "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-i", "-",
                          "-af", "ebur128", "-f", "null", "-"], input=data.tobytes(), capture_output=True)
    m = re.findall(r"I:\s+(-?[\d.]+) LUFS", res.stderr.decode("utf-8", "replace"))
    return float(m[-1]) if m else -70.0


def to_target(x: np.ndarray, lufs: float, peak_db: float = MUSIC_PEAK_DB) -> np.ndarray:
    gain = 10 ** ((lufs - loudness(x)) / 20.0)
    y = x * gain
    p = float(np.max(np.abs(y))) + 1e-9
    limit = 10 ** (peak_db / 20.0)
    if p > limit:   # a soft limiter would be nicer; for these files a plain trim is enough
        y = y * (limit / p)
    return y.astype(np.float32)


def write_ogg(path: Path, x: np.ndarray, quality: int = 5) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    data = np.clip(x, -1, 1).astype("<f4")
    ch = 1 if data.ndim == 1 else 2
    subprocess.run([ffmpeg(), "-v", "error", "-y", "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", str(path)], input=data.tobytes(), check=True)


def load_manifest() -> dict:
    if MANIFEST.exists():
        return json.loads(MANIFEST.read_text(encoding="utf-8"))
    return {"sfx": {}, "music": {}, "ambience": {}}


def save_manifest(m: dict) -> None:
    for k in ("sfx", "music", "ambience"):
        m[k] = dict(sorted(m.get(k, {}).items()))
    MANIFEST.write_text(json.dumps(m, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
