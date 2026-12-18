r"""Paint the castle kit: the bare ground once, and each kind of piece once (the sprites from layers.py).

    E:\AI\ComfyUI\.venv\Scripts\python.exe tools\castle\paint_pieces.py LAYERS_DIR [--mode klein|zimg]
        [--seed 1] [--denoise 0.6] [--only bank_t2,keep_t0] [--style picture.png] [--out DIR] [--compose]

ComfyUI must be running (E:\AI\ComfyUI\start-comfy.bat). Writes LAYERS_DIR\painted\ground.png and
LAYERS_DIR\painted\sprites\<key>.png. --compose then runs compose.py --paint.

Each sprite is painted on a plain background, then cut out again with the render's own outline, so the painted
piece has exactly the shape of the 3D piece and lines up on the grid. Same seed and the same style words for
every piece, so the kit looks like one painting.
"""
import argparse
import json
import os
import shutil
import sys
import tempfile
import time

from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import paint as P  # noqa: E402

BG = (118, 128, 96)  # plain muted green behind a sprite while it is painted (close to the grass)

WHAT = {
    "wall": "a straight section of strong, well-kept light sandstone castle wall with clean cut blocks and "
            "stone battlements on top",
    "tower": "a round, strong, well-kept light sandstone castle tower, open at the top with a grey stone floor "
             "ringed by stone battlements",
    "gate": "a stone castle gatehouse with an arched gateway, wooden doors and a blue banner",
    "keep": "a big square stone castle keep with four round corner towers with pointed blue slate roofs and a flag",
    "house": "a small house with cream plaster walls, dark timber beams and a terracotta tiled roof",
    "bank": "a small treasury with cream walls, white columns and a smooth shining polished gold metal pyramid roof",
    "hall": "a long stone hall with a blue-grey slate roof and small windows",
    "chapel": "a small chapel with cream walls, a square bell tower with a pointed slate spire and a golden cross",
    "smithy": "a blacksmith's workshop: a stone house with a slate roof, a big chimney and an open wooden shed with a forge",
    "plot": "an empty square building plot: a low stone border around bare earth with a few loose stones and a small wooden sign",
    "well": "a round stone well with a small red roof on two wooden posts",
    "tree": "one single small leafy green tree with a brown trunk and soft round clumps of green leaves",
}
GROUND = ("Repaint this picture as a warm storybook watercolour and gouache illustration, soft golden morning "
          "sunlight, cosy fantasy strategy game art. It shows the ground of a castle from above: green grass outside, a "
          "tidy packed earth and short grass yard inside, grey cobblestone roads and a cobbled square. Keep every road "
          "and the square exactly where they are, with the same shape. Short, neat, bright green grass and clean "
          "cobblestones; no bushes, no trees, no overgrowth. Do not add buildings, walls, people or a border: fill "
          "the picture edge to edge.")


# The look Jorn picked (18 Dec): the first klein painting of the whole castle, a warm storybook watercolour, bright
# and happy so the screen reads easily. Jorn 11:10: "more castle like", NOT overgrown: no ivy, no moss, kept stone.
# No roof words here: klein then painted roof tiles on every top (trees, tower tops, battlements, the gold roof).
# Roofs are named in WHAT only for the pieces that have them.
STORYBOOK = ("a bright, cheerful storybook watercolour and gouache illustration, clear sunny morning light, crisp "
             "clean edges, fine hand-painted detail, proud well-kept medieval castle, fantasy strategy game art, "
             "no ivy, no moss, no plants growing on it")
VARIANTS = {"wall", "tower"}  # kinds that repeat a lot: paint a few versions so long walls don't show a pattern
# klein barely changes with the seed alone, so each version also gets its own small detail (kept tidy: no plants)
VARIANT_DETAIL = ["", " A few slightly darker and lighter blocks mixed in.", " One small arrow slit and a thin "
                  "stone band along the top.", " A small repaired patch of newer, paler stone blocks."]


def piece_text(what, style_ref=False):
    if style_ref:
        return (f"Repaint image 1, a 3D render of {what}, in the painting style of image 2: {STORYBOOK}. Keep the "
                "exact shape, size, outline, angle and colours of image 1. Keep the plain background plain. "
                "Do not add other objects.")
    return (f"Repaint this 3D render of {what} as {STORYBOOK}. Keep its exact shape, size, outline, angle and colours. "
            "Every surface keeps its material: stone stays stone, leaves stay leaves, metal stays metal, and only "
            "sloped roofs get roof tiles. Add clean hand-painted texture. Keep the plain background plain. "
            "Do not add other objects.")


def paint_one(src, text, mode, seed, denoise, dst, tmp, style=None):
    img = P.upload(src)
    w, h = Image.open(src).size
    mp = max(0.4, min(1.6, w * h / 1e6))
    if mode == "klein":
        g = P.klein_graph(img, style, text, seed, mp)
    else:
        g = P.zimg_graph(img, text, seed, denoise, mp)
    got = P.run(g, tmp, os.path.splitext(os.path.basename(dst))[0])
    shutil.move(got, dst)          # not os.replace: the temp folder can be on another drive
    return dst


def main():
    a = argparse.ArgumentParser()
    a.add_argument("layers")
    a.add_argument("--mode", default="klein")
    a.add_argument("--seed", type=int, default=1)
    a.add_argument("--denoise", type=float, default=0.6)
    a.add_argument("--only", help="comma list of sprite keys (and/or 'ground') to paint")
    a.add_argument("--out", help="default LAYERS_DIR/painted")
    a.add_argument("--variants", type=int, default=3, help="versions to paint of each wall and tower sprite")
    a.add_argument("--style", help="a picture whose painting style klein copies onto each piece (not the ground)")
    a.add_argument("--compose", action="store_true")
    o = a.parse_args()
    meta = json.load(open(os.path.join(o.layers, "layers.json"), encoding="utf8"))
    out = o.out or os.path.join(o.layers, "painted")
    os.makedirs(os.path.join(out, "sprites"), exist_ok=True)
    only = set(o.only.split(",")) if o.only else None
    tmp = tempfile.mkdtemp(prefix="castle_paint_")
    style = P.upload(o.style) if o.style else None

    if not only or "ground" in only:
        t = time.time()
        paint_one(os.path.join(o.layers, "ground.png"), GROUND, o.mode, o.seed, o.denoise,
                  os.path.join(out, "ground.png"), tmp)
        print("ground", f"{time.time() - t:.1f}s", flush=True)

    for k, s in meta["sprites"].items():
        if only and k not in only:
            continue
        raw = Image.open(os.path.join(o.layers, "sprites", k + ".png")).convert("RGBA")
        flat = Image.new("RGB", raw.size, BG)
        flat.paste(raw, mask=raw.getchannel("A"))
        src = os.path.join(tmp, k + "_in.png")
        flat.save(src)
        alpha = raw.getchannel("A").filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
        n = o.variants if s["piece"] in VARIANTS else 1
        for v in range(1, n + 1):
            t = time.time()
            name = k if v == 1 else f"{k}.v{v}"
            dst = os.path.join(out, "sprites", name + ".png")
            text = piece_text(WHAT[s["piece"]], bool(style)) + (VARIANT_DETAIL[(v - 1) % len(VARIANT_DETAIL)]
                                                                 if n > 1 else "")
            paint_one(src, text, o.mode, o.seed + v - 1, o.denoise, dst, tmp, style)
            painted = Image.open(dst).convert("RGB").resize(raw.size, Image.LANCZOS)
            painted.putalpha(alpha)
            painted.save(dst)
            print(name, f"{time.time() - t:.1f}s", flush=True)

    if o.compose:
        import compose
        dst = os.path.join(o.layers, f"castle_{os.path.basename(os.path.normpath(out))}.png")
        compose.compose(o.layers, paint=out).save(dst)
        print(dst)


if __name__ == "__main__":
    main()
