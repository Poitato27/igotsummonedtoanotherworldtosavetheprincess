"""Makes every stand-in sound and music loop from code and writes audio/audio_manifest.json.

    python tools/audio/bake.py              # everything
    python tools/audio/bake.py hit_sword    # only these ids
    python tools/audio/bake.py --list       # show ids, bus and where each file came from

Needs: Python 3.11+, numpy, ffmpeg on PATH. Takes about a minute. Same code = same sounds.

A sound that was replaced by hand (tools/audio/add.py sets "source" to something other than "code") is
never overwritten here, so you can mix made-from-code and made-by-AI/recorded files freely.
"""
from __future__ import annotations

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from audiocommon import AUDIO, SFX_PEAK_DB, SR, TARGETS, load_manifest, save_manifest, to_target, write_ogg, write_wav  # noqa: E402
import music  # noqa: E402
import sfx  # noqa: E402
from synth import peak_normalize  # noqa: E402

# Fine volume per sound in dB (set by ear; the game adds this on top of the bus slider).
SFX_DB: dict[str, float] = {
    "ui_move": -10.0, "ui_toggle": -8.0, "ui_confirm": -6.0, "ui_back": -7.0, "ui_error": -8.0, "ui_open": -8.0,
    "swing": -12.0, "hit_sword": -9.0, "hit_heavy": -7.0, "arrow_shot": -10.0, "magic_shot": -10.0,
    "cast": -6.0, "heal": -8.0, "shield": -8.0, "death_enemy": -8.0, "death_ally": -6.0,
    "pick_up": -8.0, "place": -7.0, "buy": -5.0, "sell": -5.0, "reroll": -5.0, "lock": -6.0, "unlock": -7.0,
    "level_up": -4.0, "gold": -5.0, "combine_2": -3.0, "combine_3": -2.0, "fight_start": -3.0,
}
# Most at once of one sound, and the shortest gap between two starts (ms). Keeps a 20-unit fight readable.
SFX_LIMITS: dict[str, tuple[int, int]] = {
    "ui_move": (2, 30), "swing": (4, 40), "hit_sword": (4, 45), "hit_heavy": (2, 90), "arrow_shot": (3, 50),
    "magic_shot": (3, 60), "cast": (3, 80), "heal": (2, 120), "shield": (2, 120), "death_enemy": (3, 60),
    "death_ally": (2, 100),
}


def bake(only: set[str]) -> None:
    m = load_manifest()
    t0 = time.time()
    for sid, (fn, bus) in sfx.SOUNDS.items():
        if only and sid not in only:
            continue
        section = "sfx"
        old = m[section].get(sid, {})
        if old.get("source", "code") != "code":
            print(f"skip {sid} (source: {old['source']})")
            continue
        x = fn()
        if bus == "Music":
            st = to_target(music.stereo(x), TARGETS["stinger"])
            path = AUDIO / "music" / f"{sid}.ogg"
            write_ogg(path, st)
            rel = f"music/{sid}.ogg"
        else:
            x = peak_normalize(x, SFX_PEAK_DB)
            path = AUDIO / "sfx" / f"{sid}.wav"
            write_wav(path, x)
            rel = f"sfx/{sid}.wav"
        lim = SFX_LIMITS.get(sid, (3, 30))
        m[section][sid] = {"file": rel, "bus": bus, "db": SFX_DB.get(sid, 0.0), "max": lim[0], "gap_ms": lim[1],
                           "sec": round(x.shape[0] / SR, 3), "source": "code"}
        print(f"sfx   {sid:<12} {x.shape[0] / SR:5.2f} s  {bus}")
    for tid, tr in music.TRACKS.items():
        if only and tid not in only:
            continue
        old = m["music"].get(tid, {})
        if old.get("source", "code") != "code":
            print(f"skip {tid} (source: {old['source']})")
            continue
        x = to_target(music.compose(tid, tr), TARGETS["music"])
        write_ogg(AUDIO / "music" / f"{tid}.ogg", x)
        m["music"][tid] = {"file": f"music/{tid}.ogg", "bus": "Music", "db": 0.0, "loop": True, "bpm": tr.bpm,
                           "sec": round(x.shape[0] / SR, 3), "source": "code"}
        print(f"music {tid:<12} {x.shape[0] / SR:5.2f} s  {tr.bpm} bpm")
    for aid in music.AMBIENCE:
        if only and aid not in only:
            continue
        old = m["ambience"].get(aid, {})
        if old.get("source", "code") != "code":
            print(f"skip {aid} (source: {old['source']})")
            continue
        x = to_target(music.ambience(aid), TARGETS["ambience"])
        write_ogg(AUDIO / "ambience" / f"{aid}.ogg", x, 4)
        m["ambience"][aid] = {"file": f"ambience/{aid}.ogg", "bus": "Ambience", "db": 0.0, "loop": True,
                              "sec": round(x.shape[0] / SR, 3), "source": "code"}
        print(f"amb   {aid:<12} {x.shape[0] / SR:5.2f} s")
    save_manifest(m)
    print(f"done in {time.time() - t0:.0f} s -> {AUDIO / 'audio_manifest.json'}")


def show() -> None:
    m = load_manifest()
    for section in ("sfx", "music", "ambience"):
        for k, v in m.get(section, {}).items():
            print(f"{section:<9} {k:<12} {v['bus']:<9} {v.get('source', 'code')}")


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--list" in args:
        show()
    else:
        bake(set(args))
