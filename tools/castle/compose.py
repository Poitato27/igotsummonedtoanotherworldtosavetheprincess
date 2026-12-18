"""Put the castle together from its layers: ground, shadows, then every piece's sprite from back to front.

    python tools/castle/compose.py LAYERS_DIR [--layout castle/layouts/test.toml] [--paint] [--out castle.png]

LAYERS_DIR is what layers.py wrote. Needs Pillow and numpy (ComfyUI's venv has both).

  --paint    use the painted ground and sprites (LAYERS_DIR/painted/, made by paint_pieces.py, or the folder
             given) instead of the plain renders
  --layout   place the pieces from this layout file instead of the one layers.py read. This is how you move a
             building without Blender and without repainting: change its `at`, compose again. Each piece
             brings its own shadow along. A piece kind (or turn) that was never rendered needs layers.py first.
  --soft     blur the shadows a little, in pixels (default 1.5), so they look painted
"""
import argparse
import json
import os
import sys
import zlib

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from layout import load  # noqa: E402
from pieces import centre  # noqa: E402


def key(p):
    k = f"{p['piece']}_t{p['turn']}"
    return k + (f"_{p['state']}" if p.get("state", "built") != "built" else "")


def placements(meta, layout_path):
    if not layout_path:
        return meta["placed"]
    g = meta["grid"]
    fwd = g["forward"]
    out = []
    for p in load(layout_path)["pieces"]:
        if p["piece"] in ("road", "square"):
            continue
        x, y = centre(p)
        out.append({"id": p["id"], "sprite": key(p),
                    "anchor": [g["origin"][i] + x * g["x"][i] + y * g["y"][i] for i in (0, 1)],
                    "depth": -(x * fwd[0] + y * fwd[1])})
    return out


def _paste(canvas, im, x, y):
    cx, cy = max(0, -x), max(0, -y)                         # Pillow can't paste at negative positions: crop instead
    if cx < im.width and cy < im.height:
        canvas.alpha_composite(im.crop((cx, cy, im.width, im.height)), (x + cx, y + cy))


def variant(src, k, pid):
    """A sprite can have painted variants (<key>.v2.png, .v3...); each piece picks one by its name, always the same."""
    vs = [os.path.join(src, "sprites", k + ".png")]
    n = 2
    while os.path.exists(os.path.join(src, "sprites", f"{k}.v{n}.png")):
        vs.append(os.path.join(src, "sprites", f"{k}.v{n}.png"))
        n += 1
    return vs[zlib.crc32(pid.encode()) % len(vs)]


def compose(d, paint=None, layout_path=None, soft=1.5):
    """paint: None for the plain renders, or the folder with the painted ground.png and sprites/."""
    meta = json.load(open(os.path.join(d, "layers.json"), encoding="utf8"))
    src = paint or d
    W, H = meta["size"]
    scale = meta["ppm"]
    placed = sorted(placements(meta, layout_path), key=lambda p: p["depth"])

    # shadows: every piece lays its own shadow sprite where it stands (the darkest one wins where they overlap)
    shadow = np.ones((H, W), dtype=np.float32)
    shadows = {}
    for p in placed:
        k = p["sprite"]
        s = meta["sprites"].get(k)
        if not s or "shadow" not in s:
            continue
        if k not in shadows:
            on = np.asarray(Image.open(os.path.join(d, "sprites", k + ".shadow_on.png")).convert("L"), np.float32)
            off = np.asarray(Image.open(os.path.join(d, "sprites", k + ".shadow_off.png")).convert("L"), np.float32)
            r = np.clip(on / np.maximum(off, 1.0), 0, 1)
            f = scale / s["shadow"]["ppm"]
            im = Image.fromarray((r * 255).astype(np.uint8)).resize(
                (max(1, round(r.shape[1] * f)), max(1, round(r.shape[0] * f))), Image.BILINEAR)
            shadows[k] = (np.asarray(im, np.float32) / 255, s["shadow"]["anchor"][0] * f, s["shadow"]["anchor"][1] * f)
        r, ax, ay = shadows[k]
        x, y = round(p["anchor"][0] - ax), round(p["anchor"][1] - ay)
        x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + r.shape[1]), min(H, y + r.shape[0])
        if x0 < x1 and y0 < y1:
            np.minimum(shadow[y0:y1, x0:x1], r[y0 - y:y1 - y, x0 - x:x1 - x], out=shadow[y0:y1, x0:x1])
    if soft:
        shadow = np.asarray(Image.fromarray((shadow * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(soft)),
                            dtype=np.float32) / 255
    ground = Image.open(os.path.join(src, "ground.png")).convert("RGB").resize((W, H), Image.LANCZOS)
    g = np.asarray(ground, dtype=np.float32) * shadow[..., None]
    canvas = Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).convert("RGBA")

    cache = {}
    missing = set()
    for p in placed:
        k = p["sprite"]
        if k not in meta["sprites"]:
            missing.add(k)
            continue
        path = variant(src, k, p["id"])
        if path not in cache:
            s = meta["sprites"][k]
            im = Image.open(path).convert("RGBA")
            f = scale / s["ppm"] * (s["size"][0] / im.width)          # painted sprites may come back at another size
            im = im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS)
            cache[path] = (im, s["anchor"][0] * scale / s["ppm"], s["anchor"][1] * scale / s["ppm"])
        im, ax, ay = cache[path]
        _paste(canvas, im, round(p["anchor"][0] - ax), round(p["anchor"][1] - ay))
    if missing:
        print("no sprite yet for:", ", ".join(sorted(missing)), "(run layers.py again to render them)")
    return canvas.convert("RGB")


def main():
    a = argparse.ArgumentParser()
    a.add_argument("layers")
    a.add_argument("--paint", nargs="?", const="painted", help="painted folder (default LAYERS_DIR/painted)")
    a.add_argument("--layout")
    a.add_argument("--soft", type=float, default=1.5)
    a.add_argument("--out")
    o = a.parse_args()
    out = o.out or os.path.join(o.layers, "castle_painted.png" if o.paint else "castle.png")
    paint = os.path.join(o.layers, o.paint) if o.paint and not os.path.isabs(o.paint) else o.paint
    compose(o.layers, paint, o.layout, o.soft).save(out)
    print(out)


if __name__ == "__main__":
    main()
