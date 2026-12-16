r"""Paint over an image with WAI-Illustrious (img2img) so a Blender render matches the anime art.

  <comfy python> tools/art/paintover.py RENDER.png NAME "subject tags" [--denoise 0.35] [--n 4] [--seed 1] [--lora f[:0.8]]

Low denoise (0.25 to 0.4) keeps Blender's shape, angle and silhouette and adds the house style's painting,
lineart and light. Above about 0.5 the model starts redrawing the building. A transparent render (Blender
sprite) is flattened onto mid grey for the model and gets its own alpha back afterwards, so the sprite outline
stays exactly the render's and every state of a building (levels, damage) keeps the same footprint.

Output: <paths.out>/paintover/<NAME>/<NAME>_<seed>.png (+ sidecar with the render's provenance as parent).
"""
from __future__ import annotations

import argparse
import random
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from comfy import client as C  # noqa: E402
from common.config import CFG, out_dir  # noqa: E402
from common.provenance import record, sha256, sidecar  # noqa: E402
from art.gen import build_prompts, drop_lora, guard, load_style, parse_lora  # noqa: E402

GREY = (128, 128, 128)


def main() -> None:
    from PIL import Image
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("render")
    ap.add_argument("name")
    ap.add_argument("subject")
    ap.add_argument("--denoise", type=float, default=0.35)
    ap.add_argument("--n", type=int, default=4)
    ap.add_argument("--seed", type=int)
    ap.add_argument("--steps", type=int, default=28)
    ap.add_argument("--lora")
    ap.add_argument("--keep-alpha", action=argparse.BooleanOptionalAction, default=True,
                    help="put the render's alpha back on the result (default on)")
    o = ap.parse_args()
    style = load_style()
    recipe = {"person": False, "prefix": "", "negative": ""}
    guard(style, recipe, o.subject)
    pos, neg = build_prompts(style, recipe, o.subject)
    src = Path(o.render).resolve()
    im = Image.open(src)
    alpha = im.getchannel("A") if im.mode in ("RGBA", "LA") else None
    flat = Image.new("RGB", im.size, GREY)
    flat.paste(im.convert("RGBA"), mask=alpha) if alpha else flat.paste(im.convert("RGB"))
    tmp = Path(tempfile.gettempdir()) / f"paintover_{src.stem}.png"
    flat.save(tmp)
    up = C.upload(tmp)
    lora = parse_lora(o.lora)
    dest = out_dir("paintover", o.name)
    seed = o.seed if o.seed is not None else random.randint(0, 2**31 - 1)
    parent = sidecar(src)
    info = C.system_info()
    for i in range(o.n):
        s = seed + i
        t0 = time.time()
        g = C.load_workflow("illustrious_img2img")
        C.set_input(g, "@checkpoint", "ckpt_name", CFG["comfy"]["models"]["checkpoint"])
        C.set_input(g, "@positive", "text", pos)
        C.set_input(g, "@negative", "text", neg)
        C.set_input(g, "@image", "image", up)
        C.set_input(g, "@base", "seed", s)
        C.set_input(g, "@base", "steps", o.steps)
        C.set_input(g, "@base", "denoise", o.denoise)
        if lora:
            C.set_input(g, "@lora", "lora_name", lora[0])
            C.set_input(g, "@lora", "strength_model", lora[1])
            C.set_input(g, "@lora", "strength_clip", lora[1])
        else:
            drop_lora(g)
        C.set_input(g, "@save", "filename_prefix", f"princess/paintover_{o.name}_{s}")
        files: list[Path] = []
        for paths in C.run(g, dest).values():
            for p in paths:
                target = dest / f"{o.name}_{s}.png"
                out = Image.open(p).convert("RGB")
                if alpha is not None and o.keep_alpha:
                    out = out.resize(im.size, Image.LANCZOS)
                    out.putalpha(alpha)
                out.save(target)
                p.unlink()
                files.append(target)
        record({"tool": "paintover.py", "name": o.name, "workflow": "illustrious_img2img", "graph_sha": C.graph_hash(g),
                "seed": s, "steps": o.steps, "denoise": o.denoise, "checkpoint": CFG["comfy"]["models"]["checkpoint"],
                "lora": list(lora) if lora else None, "subject": o.subject, "positive": pos, "negative": neg,
                "parent": {"path": str(src), "sha256": sha256(src), "provenance": parent}, "comfy": info}, files)
        print(f"  seed {s}: {', '.join(f.name for f in files)}  {time.time() - t0:.1f}s", flush=True)


if __name__ == "__main__":
    main()
