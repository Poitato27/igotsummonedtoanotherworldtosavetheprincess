r"""Checks the voice lines: every bark key present and written, every written line baked and current, length,
pauses, loudness and true peak. With --speaker it also checks that each file sounds like its own speaker
(Qwen3-TTS speaker embedding vs the reference voices; needs the voice venv and GPU).

  <voice python> tools/voice/check.py [--speaker] [--unwritten]

Prints only problems. Exit code 1 when there are any (missing keys and unwritten lines are listed but only
fail with --unwritten, so the check passes while the script is still being written).
"""
from __future__ import annotations

import argparse
import json
import sys

import vocommon as V

MAX_SEC = 6.0             # a bark is at most 2 subtitle lines; longer audio outstays the bark box
SEC_PER_WORD = (0.18, 0.62)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--speaker", action="store_true")
    ap.add_argument("--unwritten", action="store_true", help="also fail on missing keys and empty text")
    o = ap.parse_args()
    import numpy as np
    import soundfile as sf

    rows = V.load_lines()
    have = {(r["speaker"], r["key"]) for r in rows}
    soft: list[str] = []
    bad: list[str] = []
    for sp, keys in V.expected_keys().items():
        for k, _ in keys:
            if (sp, k) not in have:
                soft.append(f"{sp} {k}: key missing from lines.csv (run scaffold.py)")
    for r in rows:
        if not r["text"]:
            soft.append(f"{r['speaker']} {r['key']}: not written yet")
    baked = json.loads(V.BAKED.read_text(encoding="utf-8")) if V.BAKED.exists() else {}
    manifest = json.loads(V.MANIFEST.read_text(encoding="utf-8")) if V.MANIFEST.exists() else {}
    written = [r for r in rows if r["text"]]
    for r in written:
        ident = f"{r['speaker'].lower()}/{r['key']}"
        f = V.file_of(r)
        if not f.exists():
            bad.append(f"{ident}: not baked")
            continue
        if baked.get(ident) != V.bake_key(r):
            bad.append(f"{ident}: stale (text, say or tone changed since the bake)")
        if ident not in manifest:
            bad.append(f"{ident}: not in vo_manifest.json")
        x, sr = sf.read(str(f), dtype="float32")
        x = x if x.ndim == 1 else x.mean(axis=1)
        sec = len(x) / sr
        words = max(1, len((r["say"] or r["text"]).split()))
        per = (sec - 2 * V.LEAD_S) / words
        slow = SEC_PER_WORD[1] * (1.3 if (r["tone"] in ("menace", "sad")) else 1.0)
        if sec > MAX_SEC:
            bad.append(f"{ident}: {sec:.1f} s, longer than a bark ({MAX_SEC} s): shorten the line")
        if per > slow or per < SEC_PER_WORD[0]:
            bad.append(f"{ident}: {per:.2f} s per word (garbled or dragged take? listen, then --redo)")
        db, w = V.frames_db(x, sr)
        quiet = db < db.max() - 40
        run = best = 0
        for q in quiet[2:-2]:
            run = run + 1 if q else 0
            best = max(best, run)
        if best * 0.02 > V.MAX_PAUSE_S + 0.1:
            bad.append(f"{ident}: pause {best * 0.02:.2f} s")
        lufs = V.measure_lufs(x, sr)
        if abs(lufs - V.TARGET_LUFS) > 1.5:
            bad.append(f"{ident}: {lufs:.1f} LUFS (target {V.TARGET_LUFS})")
        if V.true_peak_db(x) > V.PEAK_DBTP + 0.5:
            bad.append(f"{ident}: true peak {V.true_peak_db(x):.1f} dBTP")
    known = {f"{r['speaker'].lower()}/{r['key']}" for r in written}
    for p in V.OUT.glob("*/*.ogg"):
        if f"{p.parent.name}/{p.stem}" not in known:
            bad.append(f"{p.parent.name}/{p.stem}: file without a written line (bake.py removes it)")

    if o.speaker and written:
        import torch
        from qwen_tts import Qwen3TTSModel
        base = Qwen3TTSModel.from_pretrained("Qwen/Qwen3-TTS-12Hz-1.7B-Base", device_map="cuda:0", dtype=torch.bfloat16)

        def emb(audio: str) -> "torch.Tensor":
            return base.create_voice_clone_prompt(ref_audio=audio, ref_text=None, x_vector_only_mode=True)[0].ref_spk_embedding.float().flatten()
        refs = {s: emb(str(V.REF / f"{s}.wav")) for s in {r["speaker"] for r in written} if (V.REF / f"{s}.wav").exists()}
        for r in written:
            f = V.file_of(r)
            if not f.exists() or r["speaker"] not in refs:
                continue
            e = emb(str(f))
            sims = {s: float((e @ v) / (e.norm() * v.norm())) for s, v in refs.items()}
            top = max(sims, key=lambda s: sims[s])
            ident = f"{r['speaker'].lower()}/{r['key']}"
            if top != r["speaker"]:
                bad.append(f"{ident}: sounds like {top} ({sims[top]:.2f}) more than {r['speaker']} ({sims[r['speaker']]:.2f})")
            elif sims[top] < 0.80:
                bad.append(f"{ident}: weak match to {top} ({sims[top]:.2f})")

    for s in soft[:40]:
        print("todo ", s)
    if len(soft) > 40:
        print(f"todo  ... and {len(soft) - 40} more")
    for b in bad:
        print("FAIL ", b)
    print(f"{len(written)} written of {len(rows)} lines, {len(bad)} problems, {len(soft)} to do")
    return 1 if bad or (o.unwritten and soft) else 0


if __name__ == "__main__":
    sys.exit(main())
