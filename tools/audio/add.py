"""Puts a better sound or track into the game in place of a made-from-code one.

    python tools/audio/add.py fight  E:/AI/out/princess/audio/fight_take3.flac  --source "ACE-Step 1.5 (turbo), see prompts.toml: fight" --licence "MIT model, own output"
    python tools/audio/add.py hit_sword  C:/sounds/hit.wav  --source "Recorded by Jorn" --licence "own work"
    python tools/audio/add.py fight --reset      # go back to the made-from-code version (then run bake.py fight)

It reads any file ffmpeg can open, sets the loudness for its kind (music -20 LUFS, ambience -27, stingers
-19, sound effects peak -3 dB), trims silence at the start of sound effects, writes the game file
(.ogg for loops and stingers, .wav for sound effects) and updates audio/audio_manifest.json with
"source" and "licence". bake.py never overwrites a file whose source is not "code".
Also add a line to CREDITS.md (Sound section) when the source is someone else's work.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))

from audiocommon import AUDIO, SFX_PEAK_DB, SR, TARGETS, load_manifest, read_any, save_manifest, to_target, write_ogg, write_wav  # noqa: E402


def _trim_start(x: np.ndarray, db: float = -50.0) -> np.ndarray:
    level = np.max(np.abs(x), axis=1) if x.ndim == 2 else np.abs(x)
    over = np.nonzero(level > 10 ** (db / 20.0))[0]
    return x[max(0, int(over[0]) - int(0.002 * SR)):] if over.size else x


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("id", help="sound id as in audio/audio_manifest.json (bake.py --list shows them)")
    ap.add_argument("file", nargs="?", help="the new sound (wav, flac, mp3, ogg ...)")
    ap.add_argument("--source", default="", help="where it came from: tool + model + prompt name, or who made it")
    ap.add_argument("--licence", default="", help="licence of the file or of the model that made it")
    ap.add_argument("--loop-seconds", type=float, default=0.0, help="music/ambience: cut to this length (bars!) and cross-fade the seam")
    ap.add_argument("--reset", action="store_true", help="mark it made-from-code again (then run bake.py <id>)")
    a = ap.parse_args()

    m = load_manifest()
    section = next((s for s in ("sfx", "music", "ambience") if a.id in m.get(s, {})), "")
    if not section:
        raise SystemExit(f"unknown id {a.id}: add it to sfx.py or music.py first, then run bake.py")
    entry = m[section][a.id]
    if a.reset:
        entry["source"] = "code"
        entry.pop("licence", None)
        save_manifest(m)
        print(f"{a.id} is made-from-code again: run  python tools/audio/bake.py {a.id}")
        return
    if not a.file or not a.source or not a.licence:
        raise SystemExit("give the file, --source and --licence (the credits list needs both)")

    x = read_any(Path(a.file))
    if section in ("music", "ambience"):
        if a.loop_seconds > 0:
            n = int(a.loop_seconds * SR)
            xf = int(0.5 * SR)
            if x.shape[0] >= n + xf:
                # Cross-fade the bit after the loop end into the loop start, so the seam doesn't click.
                ramp = np.linspace(0, 1, xf, dtype=np.float32)[:, None]
                head = x[:xf] * ramp + x[n:n + xf] * (1 - ramp)
                x = np.concatenate([head, x[xf:n]])
            else:
                x = x[:n]
        x = to_target(x, TARGETS[section])
        rel = f"{section}/{a.id}.ogg"
        write_ogg(AUDIO / rel, x)
    elif entry.get("bus") == "Music":
        x = to_target(x, TARGETS["stinger"])
        rel = f"music/{a.id}.ogg"
        write_ogg(AUDIO / rel, x)
    else:
        mono = _trim_start(x.mean(axis=1))
        p = float(np.max(np.abs(mono))) + 1e-9
        x = (mono * (10 ** (SFX_PEAK_DB / 20.0) / p)).astype(np.float32)
        rel = f"sfx/{a.id}.wav"
        write_wav(AUDIO / rel, x)
    old = AUDIO / entry["file"]
    if entry["file"] != rel and old.exists():
        old.unlink()
    entry.update({"file": rel, "sec": round(x.shape[0] / SR, 3), "source": a.source, "licence": a.licence})
    save_manifest(m)
    print(f"{a.id}: {rel}, {x.shape[0] / SR:.2f} s, source: {a.source}")
    print("Open the Godot editor once (or run godot --headless --import) so it imports the new file.")


if __name__ == "__main__":
    main()
