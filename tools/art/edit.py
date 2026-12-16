r"""Edit an image with FLUX.2 klein 4B (keeps the subject, changes what you ask). Variants, expressions,
time of day, damage states, studio clean-ups and LoRA dataset shots all come from here.

  <comfy python> tools/art/edit.py SOURCE.png SET [--only a,b] [--n 2] [--seed 7] [--steps 4] [--mp 1.0]
  <comfy python> tools/art/edit.py SOURCE.png --text "instruction" [--name custom]
  <comfy python> tools/art/edit.py --list

  SET    a set in tools/art/variants.toml: time_of_day, weather, damage, expressions, studio, lora_dataset
  --mp   working size in megapixels (default: the source's size, at most 2.5). The result is scaled back to
         exactly the source's size, so a variant overlays its source pixel for pixel.

Results go next to nothing in the repo: <paths.out>/edit/<source stem>/<entry>_<seed>.png, each with a sidecar
that names its parent image (and the parent's own provenance), so a shipped variant traces back to its seed.
"""
from __future__ import annotations

import argparse
import random
import sys
import time
import tomllib
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from comfy import client as C  # noqa: E402
from common.config import CFG, ROOT, out_dir  # noqa: E402
from common.provenance import record, sha256, sidecar  # noqa: E402

VARIANTS: Path = ROOT / "tools" / "art" / "variants.toml"


def image_size(path: Path) -> tuple[int, int]:
    from PIL import Image
    with Image.open(path) as im:
        return im.size


def match_size(path: Path, size: tuple[int, int]) -> None:
    """Scales the result to exactly the source's size, so variants overlay the source pixel for pixel
    (time-of-day crossfades, expression swaps)."""
    from PIL import Image
    with Image.open(path) as im:
        if im.size == size:
            return
        out = im.resize(size, Image.LANCZOS)
    out.save(path)


def build(img_name: str, text: str, seed: int, steps: int, mp: float, prefix: str) -> C.Graph:
    g = C.load_workflow("klein_edit")
    m = CFG["comfy"]["models"]
    C.set_input(g, "@unet", "unet_name", m["klein_unet"])
    C.set_input(g, "@text_encoder", "clip_name", m["klein_text"])
    C.set_input(g, "@vae", "vae_name", m["klein_vae"])
    C.set_input(g, "@image", "image", img_name)
    C.set_input(g, "@positive", "text", text)
    C.set_input(g, "@seed", "noise_seed", seed)
    C.set_input(g, "@steps", "steps", steps)
    C.set_input(g, "@ref_scale", "megapixels", mp)
    C.set_input(g, "@save", "filename_prefix", prefix)
    return g


def main() -> None:
    with open(VARIANTS, "rb") as f:
        sets: dict[str, Any] = tomllib.load(f)["sets"]
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", nargs="?")
    ap.add_argument("set", nargs="?")
    ap.add_argument("--only", help="comma list of entries in the set")
    ap.add_argument("--text", help="a one-off instruction instead of a set")
    ap.add_argument("--name", default="custom", help="entry name for --text")
    ap.add_argument("--n", type=int, default=2)
    ap.add_argument("--seed", type=int)
    ap.add_argument("--steps", type=int, default=4)
    ap.add_argument("--mp", type=float)
    ap.add_argument("--list", action="store_true")
    o = ap.parse_args()
    if o.list or not o.source:
        for k, s in sets.items():
            print(f"{k:14s} {s.get('about', '')}\n{'':14s} {', '.join(e for e in s if e not in ('about', 'keep'))}")
        return
    src = Path(o.source).resolve()
    if not src.exists():
        raise SystemExit(f"no such file: {src}")
    jobs: list[tuple[str, str]] = []
    if o.text:
        jobs.append((o.name, o.text))
    else:
        if o.set not in sets:
            raise SystemExit(f"unknown set {o.set!r}; run with --list")
        s = sets[o.set]
        keep = s.get("keep", "")
        names = [e for e in s if e not in ("about", "keep")]
        if o.only:
            want = o.only.split(",")
            bad = [w for w in want if w not in names]
            if bad:
                raise SystemExit(f"not in set {o.set}: {bad}")
            names = want
        jobs = [(e, f"{s[e]} {keep}".strip()) for e in names]
    w, h = image_size(src)
    mp = o.mp or min(2.5, round(w * h / 1e6, 2))
    parent = sidecar(src)
    dest = out_dir("edit", src.stem)
    seed = o.seed if o.seed is not None else random.randint(0, 2**31 - 1)
    up = C.upload(src)
    info = C.system_info()
    for entry, text in jobs:
        for i in range(o.n):
            s = seed + i
            t0 = time.time()
            g = build(up, text, s, o.steps, mp, f"princess/edit_{src.stem}_{entry}_{s}")
            files: list[Path] = []
            for paths in C.run(g, dest).values():
                for p in paths:
                    target = dest / f"{entry}_{s}.png"
                    p.replace(target)
                    match_size(target, (w, h))
                    files.append(target)
            record({"tool": "edit.py", "set": o.set or "text", "entry": entry, "workflow": "klein_edit",
                    "graph_sha": C.graph_hash(g), "seed": s, "steps": o.steps, "megapixels": mp,
                    "unet": CFG["comfy"]["models"]["klein_unet"], "instruction": text,
                    "parent": {"path": str(src), "sha256": sha256(src), "provenance": parent}, "comfy": info}, files)
            print(f"  {entry} seed {s}: {', '.join(f.name for f in files)}  {time.time() - t0:.1f}s", flush=True)
    if parent is None:
        print("note: the source has no provenance sidecar; the edits record its hash only.")


if __name__ == "__main__":
    main()
