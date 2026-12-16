r"""Listens to every baked line with Whisper small (MIT) and compares it with the script: word error rate, and
the game's names (voices.json _names) heard or not. Catches skipped words, mumbled names and garbled takes
that the level checks cannot hear.

  <voice python> tools/voice/transcribe.py [--max-wer 0.25] [--only knight_commander/heart_1,...] [--json out.json]

Prints failing lines and, last, the keys to re-bake:  bake.py --redo --only SPEAKER --keys k1,k2
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

import vocommon as V

sys.path.insert(0, str(V.HERE.parent))
from common.config import CFG  # noqa: E402

NUM = {"one": "1", "two": "2", "three": "3", "four": "4", "five": "5", "six": "6", "seven": "7", "eight": "8", "ten": "10"}


def words(t: str) -> list[str]:
    t = t.lower().replace("'", "").replace("’", "")
    return [NUM.get(w, w) for w in re.findall(r"[a-z0-9]+", t)]


def wer(ref: str, hyp: str) -> float:
    import numpy as np
    r, h = words(ref), words(hyp)
    d = np.arange(len(h) + 1)
    for i in range(1, len(r) + 1):
        prev, d[0] = d.copy(), i
        for j in range(1, len(h) + 1):
            d[j] = min(prev[j] + 1, d[j - 1] + 1, prev[j - 1] + (r[i - 1] != h[j - 1]))
    return float(d[len(h)]) / max(1, len(r))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--max-wer", type=float, default=0.25)
    ap.add_argument("--only")
    ap.add_argument("--json")
    o = ap.parse_args()
    if CFG.get("voice", {}).get("hf_home"):
        os.environ.setdefault("HF_HOME", CFG["voice"]["hf_home"])
    import numpy as np
    import soundfile as sf
    import torch
    from transformers import pipeline
    asr = pipeline("automatic-speech-recognition", model="openai/whisper-small", device=0 if torch.cuda.is_available() else -1,
                   torch_dtype=torch.float16 if torch.cuda.is_available() else torch.float32)
    names = [n.lower() for n in V.load_voices().get("_names", [])]
    rows = [r for r in V.load_lines() if r["text"] and V.file_of(r).exists()]
    if o.only:
        want = set(o.only.split(","))
        rows = [r for r in rows if f"{r['speaker'].lower()}/{r['key']}" in want]
    out, fails = [], []
    for r in rows:
        x, sr = sf.read(str(V.file_of(r)), dtype="float32")
        x = x if x.ndim == 1 else x.mean(axis=1)
        if sr != 16000:
            x = np.interp(np.arange(int(len(x) * 16000 / sr)) * sr / 16000, np.arange(len(x)), x).astype(np.float32)
        heard = asr({"raw": x, "sampling_rate": 16000}, generate_kwargs={"language": "english", "task": "transcribe"})["text"].strip()
        e = wer(r["text"], heard)
        hw = " ".join(words(heard))
        missing = [n for n in names if " ".join(words(n)) in " ".join(words(r["text"])) and " ".join(words(n)) not in hw]
        ident = f"{r['speaker'].lower()}/{r['key']}"
        out.append({"line": ident, "text": r["text"], "heard": heard, "wer": round(e, 3), "names_missing": missing})
        if e > o.max_wer or missing:
            fails.append(r)
            print(f"{ident}  wer {e:.2f}{'  names: ' + ', '.join(missing) if missing else ''}\n   said: {r['text']}\n  heard: {heard}")
    print(f"{len(rows)} lines, {len(fails)} fail")
    by: dict[str, list[str]] = {}
    for r in fails:
        by.setdefault(r["speaker"], []).append(r["key"])
    for sp, ks in by.items():
        print(f"re-bake: bake.py --redo --only {sp} --keys {','.join(ks)}")
    if o.json:
        with open(o.json, "w", encoding="utf-8") as f:
            json.dump(out, f, indent=1, ensure_ascii=False)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
