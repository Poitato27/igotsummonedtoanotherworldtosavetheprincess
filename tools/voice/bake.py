r"""Bakes the voice lines with Qwen3-TTS (Apache 2.0), locally, to game/audio/vo/<speaker>/<key>.ogg.

  <voice python> tools/voice/bake.py [--only KNIGHT_COMMANDER] [--keys heart_1,heart_2] [--limit N] [--redo]
                                     [--refilter] [--lines tools/voice/lines_private.csv --out DIR]

How a voice stays the same AND stays lively (the Flagship method + "method A", the standard since Jorn's pick on
2026-12-17; see docs/pipelines/voice.md):
  1. ANCHOR: each speaker's calm voice is designed once from voices.json "instruct" (VoiceDesign) and saved as
     ref/<SPEAKER>_anchor.wav. It only fixes who she is (timbre, pitch); lines are not cloned from it.
  2. LIVELY REFERENCE: 4 candidates are designed from "lively.instruct" speaking "lively.ref_text" (a sample with
     an exclamation, a question, a short laugh and a warm aside). The Base model copies the melody of its
     reference, so a flat reference gives flat lines. Kept: the candidate with the most melody (pitch range + SD)
     among those that still sound like the anchor (speaker similarity >= 0.95, median pitch within 5 semitones).
     Saved as ref/<SPEAKER>.wav + .txt, numbers in ref/<SPEAKER>_design.json. Commit ref/: it locks the voice.
  3. TAKES: every line is CLONED from that reference, 4 takes with slightly warmer sampling (temperature 0.95,
     top_p 0.9). Kept: a word-correct take (Whisper, when installed) within 4 semitones of the reference pitch,
     with the most melody. Punctuation in the "say" column directs delivery ("We held! ... Let us buy wisely.").
  4. Post-pass: trim silence, shorten long pauses, -18 LUFS, true peak under -1 dBTP, mono Ogg Vorbis.
  Tone references (warm, worried, ...: a mood clip per line, "method B") are off by default: in the 2026-12-17 test
  Jorn preferred method A. --tones turns them on (designed from the lively description + the tone's note).
     A mouth track (20 fps, open/closed) is computed for PortraitAnimator's lip flap.

Only lines whose speaker, tone or text changed since the last bake are baked (baked.json). Files whose line was
removed are deleted. --refilter re-runs only the post-pass from raw/ (no model). Runs on the GPU: close
ComfyUI's queue first (or start ComfyUI with --lowvram) so both fit in 16 GB.

Lines for the separate adult content pack stay outside the repo: --lines <private csv> --out <content pack folder>.
They are written by Jorn; the tools treat them like any other line.
"""
from __future__ import annotations

import argparse
import dataclasses
import json
import os
import sys
import zlib
from pathlib import Path
from typing import Any

import vocommon as V

sys.path.insert(0, str(V.HERE.parent))
from common.config import CFG  # noqa: E402

DESIGN = "Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign"
BASE = "Qwen/Qwen3-TTS-12Hz-1.7B-Base"
LANG = "English"
# Slightly warmer than the model default (0.9 / 1.0): more varied delivery between takes (2026-12-17 test).
SAMPLING = dict(temperature=0.95, top_p=0.9, subtalker_temperature=0.95, subtalker_top_p=0.9)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", help="one speaker")
    ap.add_argument("--keys", help="comma list of keys")
    ap.add_argument("--limit", type=int, default=0, help="bake at most N lines (a test run)")
    ap.add_argument("--redo", action="store_true", help="bake again even if unchanged")
    ap.add_argument("--refilter", action="store_true", help="only re-run the post-pass from raw/")
    ap.add_argument("--lines", help="another line file (e.g. a private one for the content pack)")
    ap.add_argument("--out", help="output folder instead of game/audio/vo (with --lines)")
    ap.add_argument("--device", default=CFG.get("voice", {}).get("device", "cuda:0"))
    ap.add_argument("--takes", type=int, default=4, help="takes per line; the liveliest good one is kept")
    ap.add_argument("--tones", action="store_true", help="use per-tone reference clips (method B, off by default)")
    o = ap.parse_args()
    if CFG.get("voice", {}).get("hf_home"):
        os.environ.setdefault("HF_HOME", CFG["voice"]["hf_home"])

    import numpy as np
    import soundfile as sf

    voices = V.load_voices()
    all_rows = V.load_lines(Path(o.lines)) if o.lines else V.load_lines()
    out_root = Path(o.out) if o.out else V.OUT
    baked_path = (out_root / "baked.json") if o.out else V.BAKED
    baked: dict[str, str] = json.loads(baked_path.read_text(encoding="utf-8")) if baked_path.exists() else {}
    manifest_path = out_root / "vo_manifest.json"
    manifest: dict[str, Any] = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}

    def fname(r: dict[str, str]) -> Path:
        return out_root / r["speaker"].lower() / f"{r['key']}.ogg"

    def ident(r: dict[str, str]) -> str:
        return f"{r['speaker'].lower()}/{r['key']}"

    rows = [r for r in all_rows if r["text"]]
    unknown = sorted({r["speaker"] for r in rows if r["speaker"] not in voices})
    if unknown:
        raise SystemExit(f"speakers missing from voices.json: {unknown}")

    # Remove files whose line is gone or emptied (whole-table runs only).
    if not (o.only or o.keys or o.limit):
        keep = {ident(r) for r in rows}
        for p in out_root.glob("*/*.ogg"):
            i = f"{p.parent.name}/{p.stem}"
            if i not in keep:
                for q in (p, Path(str(p) + ".import")):
                    q.unlink(missing_ok=True)
                baked.pop(i, None)
                manifest.pop(i, None)
                print("removed", i)

    if o.only:
        rows = [r for r in rows if r["speaker"] == o.only]
    if o.keys:
        want = set(o.keys.split(","))
        rows = [r for r in rows if r["key"] in want]
    V.RAW.mkdir(exist_ok=True)
    V.REF.mkdir(exist_ok=True)

    def write(r: dict[str, str], wav: Any, sr: int) -> None:
        y = V.normalise(V.tidy(wav, sr), sr)
        dst = fname(r)
        dst.parent.mkdir(parents=True, exist_ok=True)
        sf.write(str(dst), y, sr, format="OGG", subtype="VORBIS")
        manifest[ident(r)] = {"speaker": r["speaker"], "key": r["key"], "text": r["text"], "tone": r["tone"] or "calm",
                              "file": dst.relative_to(out_root).as_posix(), "sec": round(len(y) / sr, 2),
                              "mouth_fps": V.MOUTH_FPS, "mouth": V.mouth_track(y, sr)}

    def save_state() -> None:
        baked_path.parent.mkdir(parents=True, exist_ok=True)
        baked_path.write_text(json.dumps(dict(sorted(baked.items())), indent=1, ensure_ascii=False), encoding="utf-8")
        manifest_path.parent.mkdir(parents=True, exist_ok=True)
        manifest_path.write_text(json.dumps(dict(sorted(manifest.items())), indent=1, ensure_ascii=False), encoding="utf-8")

    if o.refilter:
        n = 0
        for r in rows:
            raw = V.RAW / r["speaker"].lower() / f"{r['key']}.wav"
            if raw.exists():
                wav, sr = sf.read(str(raw), dtype="float32")
                write(r, wav if wav.ndim == 1 else wav.mean(axis=1), sr)
                n += 1
        save_state()
        print("refiltered", n)
        return

    todo = [r for r in rows if o.redo or not fname(r).exists() or baked.get(ident(r)) != V.bake_key(r)]
    if o.limit:
        todo = todo[:o.limit]
    if not todo:
        save_state()
        print("nothing to bake")
        return

    import torch
    from qwen_tts import Qwen3TTSModel
    dtype = torch.bfloat16 if o.device.startswith("cuda") else torch.float32
    tones_all: dict[str, str] = voices.get("_tones", {})

    def tone_of(r: dict[str, str]) -> str:
        return (r["tone"] or "calm") if o.tones else "calm"

    def spec(sp: str, tone: str) -> dict[str, str]:
        v = voices[sp]
        if tone in v.get("tones", {}):
            return dict(v["tones"][tone])
        note = tones_all.get(tone, "")
        sample = [r["text"] for r in all_rows if r["speaker"] == sp and tone_of(r) == tone and r["text"]][:2]
        lively = v.get("lively", v)
        return {"instruct": (lively["instruct"] + " " + note).strip(), "ref_text": " ".join(sample) or lively["ref_text"]}

    speakers = sorted({r["speaker"] for r in todo})
    tones = sorted({(r["speaker"], tone_of(r)) for r in todo if tone_of(r) != "calm"})

    # 1. Design missing voices: the calm anchor first, then the lively reference the lines are cloned from.
    missing = [s for s in speakers if not (V.REF / f"{s}.wav").exists()]
    design = None
    base = Qwen3TTSModel.from_pretrained(BASE, device_map=o.device, dtype=dtype)

    def cos(a: Any, b: Any) -> float:
        a = a.float().flatten()
        b = b.float().flatten()
        return float((a @ b) / (a.norm() * b.norm() + 1e-9))

    def embed(wav: Any, sr: int, text: str) -> Any:
        return base.create_voice_clone_prompt(ref_audio=(wav, sr), ref_text=text)[0].ref_spk_embedding

    if missing:
        design = Qwen3TTSModel.from_pretrained(DESIGN, device_map=o.device, dtype=dtype)
        for s in missing:
            v = voices[s]
            anchor = V.REF / f"{s}_anchor.wav"
            if not anchor.exists():
                torch.manual_seed(zlib.crc32(f"{s}/anchor".encode()))
                wavs, sr = design.generate_voice_design(text=v["ref_text"], language=LANG, instruct=v["instruct"])
                sf.write(str(anchor), wavs[0], sr)
                (V.REF / f"{s}_anchor.txt").write_text(v["ref_text"], encoding="utf-8")
            aw, asr = sf.read(str(anchor), dtype="float32")
            a_emb = embed(aw, asr, (V.REF / f"{s}_anchor.txt").read_text(encoding="utf-8"))
            a_f0 = V.pitch_stats(aw, asr)["f0"]
            lively = v.get("lively", {"instruct": v["instruct"], "ref_text": v["ref_text"]})
            cands = []
            for k in range(4):
                torch.manual_seed(zlib.crc32(f"{s}/lively/{k}".encode()))
                wavs, sr = design.generate_voice_design(text=lively["ref_text"], language=LANG,
                                                        instruct=lively["instruct"], **SAMPLING)
                m = V.pitch_stats(wavs[0], sr)
                m.update(take=k + 1, sim=round(cos(embed(wavs[0], sr, lively["ref_text"]), a_emb), 3),
                         shift=round(V.shift_st(m["f0"], a_f0), 1))
                print(f"  {s} lively ref {k + 1}: {m}")
                cands.append((m, wavs[0], sr))
            ok = [c for c in cands if c[0]["sim"] >= 0.95 and abs(c[0]["shift"]) <= 5] or \
                 sorted(cands, key=lambda c: abs(c[0]["shift"]))[:1]
            best = max(ok, key=lambda c: c[0]["range_st"] + c[0]["sd_st"])
            sf.write(str(V.REF / f"{s}.wav"), best[1], best[2])
            (V.REF / f"{s}.txt").write_text(lively["ref_text"], encoding="utf-8")
            (V.REF / f"{s}_design.json").write_text(json.dumps(
                {"anchor_f0": a_f0, "picked": best[0]["take"], "candidates": [c[0] for c in cands]}, indent=1),
                encoding="utf-8")
            print("designed", s, best[0])

    def prompt_of(name: str) -> Any:
        return base.create_voice_clone_prompt(ref_audio=str(V.REF / f"{name}.wav"),
                                              ref_text=(V.REF / f"{name}.txt").read_text(encoding="utf-8"))

    prompts: dict[str, Any] = {s: prompt_of(s) for s in speakers}
    ref_f0 = {s: V.pitch_stats(*sf.read(str(V.REF / f"{s}.wav"), dtype="float32"))["f0"] for s in speakers}

    # 2. Design missing tone references, keep the take closest to the calm voice.
    need = [(s, t) for s, t in tones if not (V.REF / f"{s}_{t}.wav").exists()]
    if need:
        if design is None:
            design = Qwen3TTSModel.from_pretrained(DESIGN, device_map=o.device, dtype=dtype)
        for s, t in need:
            u = spec(s, t)
            calm = prompts[s][0].ref_spk_embedding
            best: tuple[float, Any, int] | None = None
            for take in range(5):
                wavs, sr = design.generate_voice_design(text=u["ref_text"], language=LANG, instruct=u["instruct"])
                emb = base.create_voice_clone_prompt(ref_audio=(wavs[0], sr), ref_text=u["ref_text"])[0].ref_spk_embedding
                sim = cos(emb, calm)
                print(f"  {s} {t} take {take + 1}: similarity {sim:.3f}")
                if best is None or sim > best[0]:
                    best = (sim, wavs[0], sr)
            assert best is not None
            sf.write(str(V.REF / f"{s}_{t}.wav"), best[1], best[2])
            (V.REF / f"{s}_{t}.txt").write_text(u["ref_text"], encoding="utf-8")
            print(f"designed {s} {t} (similarity {best[0]:.3f})")
    if design is not None:
        del design
        if o.device.startswith("cuda"):
            torch.cuda.empty_cache()
    for s, t in tones:
        item = prompt_of(f"{s}_{t}")[0]
        prompts[f"{s}:{t}"] = [dataclasses.replace(item, ref_spk_embedding=prompts[s][0].ref_spk_embedding)]

    # 3. Clone every changed line: several takes, keep the liveliest good one.
    asr = None
    try:
        from transformers import pipeline
        asr = pipeline("automatic-speech-recognition", model="openai/whisper-small",
                       device=0 if o.device.startswith("cuda") else -1)
    except Exception as e:  # noqa: BLE001 - the word check is a bonus, never a blocker
        print("no Whisper word check:", e)

    def words(t: str) -> list[str]:
        import re
        same = {"by": "buy", "bye": "buy", "ill": "i will", "im": "i am"}
        t = t.lower().replace("'", "")
        return " ".join(same.get(w, w) for w in re.findall(r"[a-z0-9]+", t)).split()

    def word_ok(wav: Any, sr: int, text: str) -> bool:
        if asr is None:
            return True
        import librosa
        x = librosa.resample(np.asarray(wav, dtype=np.float32), orig_sr=sr, target_sr=16000)
        heard = asr({"raw": x, "sampling_rate": 16000}, generate_kwargs={"language": "english"})["text"]
        return words(heard) == words(text)

    for n, r in enumerate(todo, 1):
        key = f"{r['speaker']}:{tone_of(r)}"
        pr = prompts.get(key, prompts[r["speaker"]])
        spoken = r["say"] or r["text"]
        takes = []
        for k in range(max(1, o.takes)):
            torch.manual_seed(zlib.crc32(f"{ident(r)}/{k}".encode()))
            wavs, sr = base.generate_voice_clone(text=spoken, language=LANG, voice_clone_prompt=pr, **SAMPLING)
            wav = np.asarray(wavs[0], dtype=np.float32)
            m = V.pitch_stats(wav, sr)
            m.update(take=k + 1, ok=word_ok(wav, sr, r["text"]), shift=round(V.shift_st(m["f0"], ref_f0[r["speaker"]]), 1))
            takes.append((m, wav, sr))
        good = [t for t in takes if t[0]["ok"] and abs(t[0]["shift"]) <= 4] or [t for t in takes if t[0]["ok"]] or takes
        m, wav, sr = max(good, key=lambda t: t[0]["range_st"] + t[0]["sd_st"])
        raw = V.RAW / r["speaker"].lower() / f"{r['key']}.wav"
        raw.parent.mkdir(parents=True, exist_ok=True)
        sf.write(str(raw), wav, sr)
        write(r, wav, sr)
        baked[ident(r)] = V.bake_key(r)
        save_state()
        print(f"{n:4d}/{len(todo)} {ident(r)} take {m['take']} (range {m['range_st']} st, "
              f"{'words ok' if m['ok'] else 'WORDS?'}): {r['text']}", flush=True)
    print("baked", len(todo), "-> run check.py, then transcribe.py")


if __name__ == "__main__":
    main()
