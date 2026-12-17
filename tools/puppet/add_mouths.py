#!/usr/bin/env python3
"""Cut 3 mouth frames (closed, half, open) out of patched portraits and add
them to a puppet folder as full-canvas layers.

The portraits must be the same size and pixel-aligned with the picture that
See-through split (picked.png). Usage:
  python tools/add_mouths.py <seethrough_layers_dir> <closed.png> <step1.png> ... --puppet heroines/<id> [--box x0 y0 x1 y1]
--box is the mouth area in portrait pixels (default: found from the differences).
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("st_dir", type=Path)
    ap.add_argument("frames", type=Path, nargs="+", help="closed first, then more and more open")
    ap.add_argument("--puppet", type=Path, required=True)
    ap.add_argument("--box", type=int, nargs=4)
    ap.add_argument("--margin", type=int, default=12)
    ap.add_argument("--side", type=int, default=1280, help="See-through resolution (square canvas side)")
    a = ap.parse_args()

    frames = [Image.open(p).convert("RGBA") for p in a.frames]
    pw, ph = frames[0].size
    if a.box:
        x0, y0, x1, y1 = a.box
    else:
        arr = [np.asarray(f.convert("RGB")).astype(int) for f in frames]
        diff = np.zeros(arr[0].shape[:2], bool)
        for o in arr[1:]:
            diff |= np.abs(o - arr[0]).sum(2) > 30
        ys, xs = np.nonzero(diff)
        x0, x1, y0, y1 = int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1
    x0, y0 = max(0, x0 - a.margin), max(0, y0 - a.margin)
    x1, y1 = min(pw, x1 + a.margin), min(ph, y1 + a.margin)

    # Soft oval mask so the patch melts into the face.
    mw, mh = x1 - x0, y1 - y0
    mask = Image.new("L", (mw * 4, mh * 4), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, mw * 4 - 1, mh * 4 - 1), fill=255)
    mask = mask.resize((mw, mh), Image.LANCZOS).filter(ImageFilter.GaussianBlur(min(mw, mh) * 0.08))

    # Portrait -> See-through canvas (scaled to square side, centred) -> puppet canvas (side crop).
    meta = json.loads(next(a.st_dir.glob("*_layers.json")).read_text())
    items = meta["layers"]
    side = a.side
    s = side / ph
    padx = (side - pw * s) / 2
    crop_x0 = max(0, min(e["left"] for e in items) - 20)  # same as prep_layers.load_seethrough

    pj = a.puppet / "puppet.json"
    data = json.loads(pj.read_text())
    cw, ch = data["canvas"]
    layers = data["layers"]
    layers = [e for e in layers if not e["part"].startswith("mouth_")]  # re-run safe
    for old_png in a.puppet.glob("mouth_*.png"):
        old_png.unlink()
    old = next(i for i, e in enumerate(layers) if e["tag"] == "mouth")
    insert_at = old
    layers[old]["part"] = "hidden"  # See-through mouth stays in the file but is not drawn

    names = [f"mouth_{i}" for i in range(len(frames))]
    new = []
    for name, f in zip(names, frames):
        patch = f.crop((x0, y0, x1, y1))
        patch.putalpha(mask)
        w2, h2 = round(mw * s), round(mh * s)
        patch = patch.resize((w2, h2), Image.LANCZOS)
        px, py = round(x0 * s + padx - crop_x0), round(y0 * s)
        canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        canvas.paste(patch, (px, py))
        canvas.save(a.puppet / f"{name}.png")
        new.append({"name": name, "file": f"{name}.png", "tag": "mouth", "side": "",
                    "part": name, "box": [px, py, px + w2, py + h2]})
    layers[insert_at + 1:insert_at + 1] = new
    data["layers"] = layers
    pj.write_text(json.dumps(data, indent=2))
    print(f"mouth box portrait {x0},{y0}-{x1},{y1} -> puppet {new[0]['box']}")


if __name__ == "__main__":
    main()
