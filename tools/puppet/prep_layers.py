#!/usr/bin/env python3
"""Turn See-through output into a puppet folder Godot can load.

Input: a layered PSD (needs `pip install psd-tools`) or a folder of PNG layers
(See-through's Save PSD node also writes PNGs). Output folder gets:
  - one full-canvas RGBA PNG per layer (same size as the canvas)
  - puppet.json: draw order, which body part each layer moves with,
    each layer's box, and pivots (hips, neck, eye and mouth centers)

Usage:
  python tools/prep_layers.py <input.psd | png_folder> heroines/<id> [--height 1800]

--height scales the whole puppet so the canvas is this many pixels tall
(keeps files small; 1800 is enough for a 1280x800 screen at 2x).
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

# Bottom to top. Used when the input has no order of its own (PNG folder).
DEFAULT_ORDER = [
    "back hair", "wings", "tail", "legwear", "footwear", "bottomwear", "neck",
    "topwear", "handwear", "objects", "ears", "earwear", "face", "nose",
    "eyewhite", "irides", "eyelash", "eyebrow", "mouth", "eyewear",
    "front hair", "headwear",
]

# See-through tag -> puppet part. A part decides how the layer moves.
PART_OF = {
    "back hair": "hair_back", "front hair": "hair_front",
    "headwear": "head", "face": "head", "nose": "head", "ears": "head",
    "earwear": "head", "eyewear": "head",
    "eyewhite": "eye", "irides": "eye", "eyelash": "lash",
    "eyebrow": "brow", "mouth": "mouth",
}  # everything else: "body"


def norm(name: str) -> str:
    n = name.lower().replace("_", " ").replace("-", " ")
    n = re.sub(r"\.png$", "", n)
    n = re.sub(r"[^a-z ]", " ", n)
    return re.sub(r"\s+", " ", n).strip()


def tag_of(name: str) -> str:
    n = norm(name)
    for tag in sorted(DEFAULT_ORDER, key=len, reverse=True):
        if tag in n:
            return tag
    # Common short forms
    if "hair" in n and "back" in n:
        return "back hair"
    if "hair" in n:
        return "front hair"
    if "eye" in n and "brow" in n:
        return "eyebrow"
    return n


def side_of(name: str) -> str:
    n = f" {norm(name)} "  # "irides-l" -> " irides l "
    if " l " in n or " left " in n:
        return "l"
    if " r " in n or " right " in n:
        return "r"
    return ""


def load_psd(path: Path) -> tuple[tuple[int, int], list[tuple[str, Image.Image]]]:
    try:
        from psd_tools import PSDImage
    except ImportError:
        sys.exit("PSD input needs: pip install psd-tools")
    psd = PSDImage.open(path)
    size = (psd.width, psd.height)
    out: list[tuple[str, Image.Image]] = []
    for layer in psd.descendants():
        if layer.is_group() or not layer.visible:
            continue
        img = layer.composite()
        if img is None:
            continue
        canvas = Image.new("RGBA", size, (0, 0, 0, 0))
        canvas.paste(img.convert("RGBA"), (layer.left, layer.top))
        out.append((layer.name, canvas))
    return size, out  # psd-tools gives bottom to top


def load_folder(path: Path) -> tuple[tuple[int, int], list[tuple[str, Image.Image]]]:
    files = sorted(p for p in path.glob("*.png"))
    if not files:
        sys.exit(f"No PNG files in {path}")
    imgs = [(p.stem, Image.open(p).convert("RGBA")) for p in files]
    size = max((im.size for _, im in imgs), key=lambda s: s[0] * s[1])
    fixed = []
    for name, im in imgs:
        if im.size != size:  # cropped layer without position info: centre it
            c = Image.new("RGBA", size, (0, 0, 0, 0))
            c.paste(im, ((size[0] - im.size[0]) // 2, (size[1] - im.size[1]) // 2))
            im = c
        fixed.append((name, im))

    def key(item: tuple[str, Image.Image]) -> int:
        t = tag_of(item[0])
        return DEFAULT_ORDER.index(t) if t in DEFAULT_ORDER else len(DEFAULT_ORDER)

    return size, sorted(fixed, key=key)


def load_seethrough(path: Path) -> tuple[tuple[int, int], list[tuple[str, Image.Image]]]:
    """Folder with See-through's *_layers.json: cropped PNGs + left/top boxes, back to front."""
    meta = json.loads(next(path.glob("*_layers.json")).read_text())
    items = meta["layers"]
    w = max(e["right"] for e in items)
    h = max(e["bottom"] for e in items)
    side = max(w, h)  # canvas is square in See-through output
    w = h = side
    out = []
    for e in items:
        im = Image.open(path / e["filename"]).convert("RGBA")
        c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        c.paste(im, (e["left"], e["top"]))
        out.append((e["name"], c))
    # Trim empty side padding so the canvas hugs the character.
    xs0 = min(e["left"] for e in items)
    xs1 = max(e["right"] for e in items)
    pad = 20
    x0, x1 = max(0, xs0 - pad), min(w, xs1 + pad)
    return (x1 - x0, h), [(n, im.crop((x0, 0, x1, h))) for n, im in out]


def bbox(im: Image.Image) -> list[int] | None:
    a = np.asarray(im.getchannel("A"))
    ys, xs = np.nonzero(a > 16)
    if len(xs) == 0:
        return None
    return [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]


def union(boxes: list[list[int]]) -> list[int] | None:
    boxes = [b for b in boxes if b]
    if not boxes:
        return None
    return [min(b[0] for b in boxes), min(b[1] for b in boxes),
            max(b[2] for b in boxes), max(b[3] for b in boxes)]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--height", type=int, default=1800)
    args = ap.parse_args()

    if args.src.suffix.lower() == ".psd":
        size, layers = load_psd(args.src)
    elif args.src.is_dir() and any(args.src.glob("*_layers.json")):
        size, layers = load_seethrough(args.src)
    else:
        size, layers = load_folder(args.src)
    scale = min(1.0, args.height / size[1])
    new_size = (round(size[0] * scale), round(size[1] * scale))
    args.out.mkdir(parents=True, exist_ok=True)

    entries = []
    used: set[str] = set()
    for name, im in layers:
        if scale != 1.0:
            im = im.resize(new_size, Image.LANCZOS)
        b = bbox(im)
        if b is None:
            continue
        tag = tag_of(name)
        side = side_of(name)
        fname = re.sub(r"[^a-z0-9]+", "_", norm(name)).strip("_") or "layer"
        while fname in used:
            fname += "_x"
        used.add(fname)
        im.save(args.out / f"{fname}.png")
        entries.append({
            "name": name, "file": f"{fname}.png", "tag": tag, "side": side,
            "part": PART_OF.get(tag, "body"), "box": b,
        })

    def boxes(*tags: str) -> list[list[int]]:
        return [e["box"] for e in entries if e["tag"] in tags]

    w, h = new_size
    face = union(boxes("face")) or [w // 3, h // 10, 2 * w // 3, h // 3]
    top = union(boxes("topwear", "neck")) or [w // 4, face[3], 3 * w // 4, h]
    mouth = union(boxes("mouth"))
    pivots = {
        # Head turns around the bottom middle of the face (the chin / neck).
        "neck": [(face[0] + face[2]) / 2, face[3]],
        # Breathing scales the body from the lowest visible point.
        "hips": [(top[0] + top[2]) / 2, float(h)],
        # Hair sway is zero at this height and grows below it.
        "hair_root_y": face[1],
        "mouth": [(mouth[0] + mouth[2]) / 2, (mouth[1] + mouth[3]) / 2] if mouth else None,
        "mouth_top_y": mouth[1] if mouth else None,
    }
    data = {"canvas": [w, h], "layers": entries, "pivots": pivots,
            "source": str(args.src.name)}
    (args.out / "puppet.json").write_text(json.dumps(data, indent=2))
    print(f"{len(entries)} layers -> {args.out} ({w}x{h})")
    for e in entries:
        print(f"  {e['part']:<10} {e['tag']:<12} {e['side'] or '-'}  {e['file']}")


if __name__ == "__main__":
    main()
