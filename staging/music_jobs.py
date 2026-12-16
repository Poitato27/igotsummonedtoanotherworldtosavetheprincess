r"""Real music takes with ACE-Step 1.5 turbo AIO in the local ComfyUI (docs/pipelines/audio.md, step 4).
Unreviewed: Jorn picks a take per track, then tools/audio/add.py puts it in the game.

  PY staging\music_jobs.py [track ...] [--takes 6]

Prompts, tempo, key and length come from tools/audio/prompts.toml. ACE-Step's key list has only major and
minor, so modes map to their nearest: D dorian -> D minor, G mixolydian -> G major, C harmonic minor -> C minor.
Loops get loop_seconds + 4 s (add.py cuts and cross-fades the loop); stingers get seconds + 1 s.
Output: E:\AI\out\princess\audio\<track>\<track>_<seed>.flac + a .json sidecar, and a line in the provenance log.
"""
from __future__ import annotations

import argparse
import json
import sys
import time
import tomllib
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from common.provenance import record  # noqa: E402

HOST = "http://127.0.0.1:8188"
OUT = Path(r"E:\AI\out\princess\audio")
CKPT = "ace_step_1.5_turbo_aio.safetensors"
KEYMAP = {"D dorian": "D minor", "G mixolydian": "G major", "C harmonic minor": "C minor"}


def graph(tags: str, seconds: float, bpm: int, key: str, seed: int, prefix: str) -> dict:
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CKPT}},
        "2": {"class_type": "TextEncodeAceStepAudio1.5", "inputs": {
            "clip": ["1", 1], "tags": tags, "lyrics": "[instrumental]", "seed": seed, "bpm": bpm, "duration": seconds,
            "timesignature": "4", "language": "en", "keyscale": key, "generate_audio_codes": True, "cfg_scale": 2.0,
            "temperature": 0.85, "top_p": 0.9, "top_k": 0, "min_p": 0.0}},
        "3": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["2", 0]}},
        "4": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["1", 0], "shift": 3}},
        "5": {"class_type": "EmptyAceStep1.5LatentAudio", "inputs": {"seconds": seconds, "batch_size": 1}},
        "6": {"class_type": "KSampler", "inputs": {"model": ["4", 0], "positive": ["2", 0], "negative": ["3", 0],
                                                   "latent_image": ["5", 0], "seed": seed, "steps": 8, "cfg": 1,
                                                   "sampler_name": "euler", "scheduler": "simple", "denoise": 1}},
        "7": {"class_type": "VAEDecodeAudio", "inputs": {"samples": ["6", 0], "vae": ["1", 2]}},
        "8": {"class_type": "SaveAudio", "inputs": {"audio": ["7", 0], "filename_prefix": prefix}},
    }


def call(path: str, data: dict | None = None) -> bytes:
    req = urllib.request.Request(HOST + path, data=json.dumps(data).encode() if data else None,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req) as r:
        return r.read()


def run(g: dict, dest: Path) -> Path:
    pid = json.loads(call("/prompt", {"prompt": g}))["prompt_id"]
    while True:
        hist = json.loads(call(f"/history/{pid}"))
        if pid in hist:
            break
        time.sleep(1)
    e = hist[pid]
    if e.get("status", {}).get("status_str") == "error":
        raise RuntimeError(json.dumps(e["status"])[:1500])
    for node in e["outputs"].values():
        for a in node.get("audio", []):
            q = urllib.parse.urlencode({"filename": a["filename"], "subfolder": a["subfolder"], "type": a["type"]})
            dest.write_bytes(call(f"/view?{q}"))
            return dest
    raise RuntimeError("no audio output")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("tracks", nargs="*")
    ap.add_argument("--takes", type=int, default=0, help="default 6 for loops, 4 for stingers")
    o = ap.parse_args()
    with open(ROOT / "tools/audio/prompts.toml", "rb") as f:
        P = tomllib.load(f)
    for i, (track, t) in enumerate(P.items()):
        if o.tracks and track not in o.tracks:
            continue
        loop = "loop_seconds" in t
        seconds = round(t["loop_seconds"] + 4, 2) if loop else float(t["seconds"]) + 1
        bpm = int(t.get("bpm", 100))
        key = KEYMAP.get(t.get("key", ""), t.get("key", "D major"))
        if key not in KEYMAP.values() and key.split()[-1] not in ("major", "minor"):
            key = "D major"
        takes = o.takes or (6 if loop else 4)
        d = OUT / track
        d.mkdir(parents=True, exist_ok=True)
        for k in range(takes):
            seed = 800000 + i * 1000 + k
            t0 = time.time()
            g = graph(t["prompt"], seconds, bpm, key, seed, f"princess/audio/{track}_{seed}")
            dst = run(g, d / f"{track}_{seed}.flac")
            record({"tool": "music_jobs.py", "recipe": "ace_step_1.5_turbo_aio", "name": track, "workflow": "inline",
                    "seed": seed, "checkpoint": CKPT, "subject": t["prompt"], "positive": t["prompt"], "bpm": bpm,
                    "key": key, "seconds": seconds, "note": "unreviewed take"}, [dst])
            print(f"{time.strftime('%H:%M:%S')} music {track} take {k + 1}/{takes} seed {seed} {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
