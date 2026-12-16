r"""Generate images from a recipe in tools/art/style.toml through the local ComfyUI.

  <comfy python> tools/art/gen.py RECIPE NAME "subject tags" [--n 8] [--seed 123] [--lora file.safetensors[:0.8]]
                 [--size 832x1216] [--steps 28] [--cfg 5.5] [--dry]

  RECIPE   concept, character_concept, portrait, companion, background, cg, card, studio_ref (see style.toml,
           or run with --list)
  NAME     short slug for this asset, e.g. knight_commander or castle_courtyard. Files go to
           <paths.out>/<recipe>/<NAME>/<NAME>_<seed>.png (+ _cutout.png, _final.png), each with a .json sidecar.

Every run appends to tools/art/log/generations.jsonl: prompt, negative, workflow and its graph hash, models,
LoRA, seed, size and the hash of every file. Same seed + same graph hash = the same image.
Make a contact sheet to pick from:  tools/art/contact_sheet.py <folder>
"""
from __future__ import annotations

import argparse
import random
import re
import sys
import time
import tomllib
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from comfy import client as C  # noqa: E402
from common.config import CFG, ROOT, out_dir  # noqa: E402
from common.provenance import record  # noqa: E402

STYLE_FILE: Path = ROOT / "tools" / "art" / "style.toml"


def load_style() -> dict[str, Any]:
    with open(STYLE_FILE, "rb") as f:
        return tomllib.load(f)


def join(*parts: str) -> str:
    return ", ".join(p.strip().strip(",") for p in parts if p and p.strip())


def guard(style: dict[str, Any], recipe: dict[str, Any], subject: str) -> None:
    """Adult-only rule. Raises SystemExit with the reason instead of generating."""
    g = style["guard"]
    low = subject.lower()
    for word in g["refuse"]:
        if re.search(r"(?<![a-z])" + re.escape(word.lower()) + r"(?![a-z])", low):
            raise SystemExit(f"Refused: the prompt contains {word!r}. Every character must read as an adult (GDD §7).")
    if recipe.get("person") and not any(t in low for t in g["require_one_of"]):
        raise SystemExit(f"Refused: a character prompt must say one of {g['require_one_of']} (GDD §7, §9).")


def build_prompts(style: dict[str, Any], recipe: dict[str, Any], subject: str) -> tuple[str, str]:
    if recipe.get("plain"):   # sentence models (Z-Image): no tag soup, no negative
        return (recipe.get("prefix", "") + " " + subject).strip(), ""
    s, g = style["style"], style["guard"]
    pos = join(s["quality"], s["house"], g["adult_tags"] if recipe.get("person") else "", recipe.get("prefix", ""),
               subject, recipe.get("suffix", ""))
    neg = join(s["negative"], g["negative"], g["sfw_negative"], recipe.get("negative", ""))
    return pos, neg


def drop_lora(g: C.Graph) -> None:
    lid = C.node_id(g, "@lora")
    ck = C.node(g, "@lora")["inputs"]
    C.rewire(g, [lid, 0], ck["model"])
    C.rewire(g, [lid, 1], ck["clip"])
    del g[lid]


def build_graph(recipe: dict[str, Any], pos: str, neg: str, seed: int, w: int, h: int, steps: int, cfg: float | None,
                lora: tuple[str, float] | None, prefix: str) -> C.Graph:
    g = C.load_workflow(recipe["workflow"])
    models = CFG["comfy"]["models"]
    if C.has(g, "@checkpoint"):
        C.set_input(g, "@checkpoint", "ckpt_name", models["checkpoint"])
    if recipe["workflow"] == "zimage_turbo":
        C.set_input(g, "@unet", "unet_name", models["zimage_unet"])
        C.set_input(g, "@vae", "vae_name", models["zimage_vae"])
        C.set_input(g, "@text_encoder", "clip_name", models["klein_text"])
    C.set_input(g, "@positive", "text", pos)
    if C.has(g, "@negative"):
        C.set_input(g, "@negative", "text", neg)
    C.set_input(g, "@size", "width", w)
    C.set_input(g, "@size", "height", h)
    C.set_input(g, "@base", "seed", seed)
    C.set_input(g, "@base", "steps", steps)
    if cfg is not None:
        C.set_input(g, "@base", "cfg", cfg)
    if C.has(g, "@lora"):
        if lora:
            C.set_input(g, "@lora", "lora_name", lora[0])
            C.set_input(g, "@lora", "strength_model", lora[1])
            C.set_input(g, "@lora", "strength_clip", lora[1])
        else:
            drop_lora(g)
    hires = float(recipe.get("hires", 0) or 0)
    if C.has(g, "@hires"):
        if hires > 0:
            C.set_input(g, "@hires_scale", "scale_by", hires)
            C.set_input(g, "@hires", "seed", seed + 1)
            if cfg is not None:
                C.set_input(g, "@hires", "cfg", cfg)
        else:   # decode the first pass directly
            C.rewire(g, [C.node_id(g, "@hires"), 0], [C.node_id(g, "@base"), 0])
            C.remove(g, "@hires")
            C.remove(g, "@hires_scale")
    if C.has(g, "@save_cutout"):
        if recipe.get("cutout"):
            C.set_input(g, "@bg_model", "bg_removal_name", models["background_removal"])
            C.set_input(g, "@save_cutout", "filename_prefix", prefix + "_cutout")
        else:
            C.remove(g, "@save_cutout")
    if C.has(g, "@save_final"):
        final = recipe.get("final")
        if final:
            C.set_input(g, "@upscaler", "model_name", models["upscaler"])
            C.set_input(g, "@final_size", "width", int(final[0]))
            C.set_input(g, "@final_size", "height", int(final[1]))
            C.set_input(g, "@save_final", "filename_prefix", prefix + "_final")
        else:
            C.remove(g, "@save_final")
    C.set_input(g, "@save", "filename_prefix", prefix)
    C.prune(g)
    return g


def parse_lora(s: str | None) -> tuple[str, float] | None:
    if not s:
        return None
    name, _, strength = s.partition(":")
    return name, float(strength) if strength else 0.8


def main() -> None:
    style = load_style()
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("recipe", nargs="?")
    ap.add_argument("name", nargs="?")
    ap.add_argument("subject", nargs="?", default="")
    ap.add_argument("--n", type=int)
    ap.add_argument("--seed", type=int)
    ap.add_argument("--lora", help="file in models/loras, optional :strength (default 0.8)")
    ap.add_argument("--size", help="WxH of the first pass, e.g. 832x1216")
    ap.add_argument("--steps", type=int)
    ap.add_argument("--cfg", type=float)
    ap.add_argument("--note", default="", help="free text stored in the log")
    ap.add_argument("--dry", action="store_true", help="print the prompt and graph, send nothing")
    ap.add_argument("--list", action="store_true", help="list the recipes")
    o = ap.parse_args()

    if o.list or not o.recipe:
        for k, r in style["recipes"].items():
            print(f"{k:18s} {r.get('about', '')}")
        return
    if o.recipe not in style["recipes"]:
        raise SystemExit(f"unknown recipe {o.recipe!r}; run with --list")
    if not o.name or not re.fullmatch(r"[a-z0-9_]+", o.name):
        raise SystemExit("NAME must be a lowercase slug (a-z, 0-9, _), e.g. knight_commander")
    r = style["recipes"][o.recipe]
    lora = parse_lora(o.lora)
    if r.get("lora") == "required" and not lora:
        raise SystemExit(f"recipe {o.recipe} needs --lora <companion>.safetensors")
    if r.get("lora") == "none" and lora:
        raise SystemExit(f"recipe {o.recipe} takes no LoRA")
    guard(style, r, o.subject)
    pos, neg = build_prompts(style, r, o.subject)
    w, h = (map(int, o.size.lower().split("x")) if o.size else r["size"])
    w, h = int(w), int(h)
    steps = o.steps or int(r.get("steps", 28))
    n = o.n or int(r.get("n", 4))
    seed = o.seed if o.seed is not None else random.randint(0, 2**31 - 1)
    dest = out_dir(o.recipe, o.name)

    print(f"positive: {pos}\nnegative: {neg or '-'}\n{n} image(s) at {w}x{h}, seeds {seed}..{seed + n - 1} -> {dest}")
    if o.dry:
        import json
        print(json.dumps(build_graph(r, pos, neg, seed, w, h, steps, o.cfg, lora, f"princess/{o.name}"), indent=1))
        return
    info = C.system_info()
    for i in range(n):
        s = seed + i
        t0 = time.time()
        g = build_graph(r, pos, neg, s, w, h, steps, o.cfg, lora, f"princess/{o.name}_{s}")
        saved = C.run(g, dest)
        files: list[Path] = []
        for title, paths in saved.items():
            kind = {"@save": "", "@save_cutout": "_cutout", "@save_final": "_final"}.get(title, "_" + title.strip("@"))
            for p in paths:
                target = dest / f"{o.name}_{s}{kind}.png"
                p.replace(target)
                files.append(target)
        record({"tool": "gen.py", "recipe": o.recipe, "name": o.name, "workflow": r["workflow"],
                "graph_sha": C.graph_hash(g), "seed": s, "size": [w, h], "steps": steps, "cfg": o.cfg,
                "hires": r.get("hires", 0), "checkpoint": CFG["comfy"]["models"]["checkpoint"] if not r.get("plain") else
                CFG["comfy"]["models"]["zimage_unet"], "lora": list(lora) if lora else None,
                "subject": o.subject, "positive": pos, "negative": neg, "note": o.note, "comfy": info}, files)
        print(f"  seed {s}: {', '.join(f.name for f in files)}  {time.time() - t0:.1f}s", flush=True)


if __name__ == "__main__":
    main()
