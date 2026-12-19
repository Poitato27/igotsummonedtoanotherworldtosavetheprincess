"""Waist-up talk plates from a full-body plate: crop at the hips, enlarge, repaint with klein image-to-image.

    PY plate_crop.py UNIT.json FULL_BODY.png OUT [--seeds 1,2,3] [--denoise 0.65] [--frac 0.54] [--dx 0] [--crop-only]
plate.py copies the framing of its reference (full body), so the framing has to come from the start picture.
Writes OUT/plate_w<seed>.png (cut-out) and _full.png. Needs tools/units/paint.py (REPO below).
"""
import argparse, json, os, sys
from PIL import Image
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "units"))
import paint  # noqa: E402
W, H = 832, 1216
TEXT = ("Repaint image 1 as a finished, detailed waist-up portrait for a visual novel: {look}. Keep the pose and the "
        "framing of image 1: head near the top, cut at the hips at the bottom edge. Same face, hair, clothes and colours "
        "as image 2, soft gouache painted anime style with clean ink lines, warm soft light. Clearly a grown woman, "
        "clear detailed face, calm friendly look at the viewer. Plain white background, no text, no frame.")


def crop(src, dst, frac, dx):
    im = Image.open(src).convert("RGBA")
    a = im.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    x0, y0, x1, y1 = a.getbbox()
    fig = y1 - y0
    xs = []
    for k in (0.08, 0.14, 0.30, 0.38):   # head and torso rows
        y = y0 + int(fig * k)
        b = a.crop((0, y, im.width, y + 4)).getbbox()
        if b:
            xs.append((b[0] + b[2]) / 2)
    cx = sum(xs) / len(xs) + dx * fig
    h = fig * frac
    w = h * W / H
    top = y0 - h * 0.05
    bg = Image.new("RGBA", im.size, (255, 255, 255, 255))
    bg.alpha_composite(im)
    out = bg.convert("RGB").transform((W, H), Image.EXTENT, (cx - w / 2, top, cx + w / 2, top + h),
                                      Image.BICUBIC, fillcolor=(255, 255, 255))
    out.save(dst)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("unit"); p.add_argument("full"); p.add_argument("out")
    p.add_argument("--seeds", default="1,2,3"); p.add_argument("--denoise", type=float, default=0.65)
    p.add_argument("--frac", type=float, default=0.54); p.add_argument("--dx", type=float, default=0.0)
    p.add_argument("--crop-only", action="store_true")
    o = p.parse_args()
    base = os.path.join(o.out, "_crop.png")
    crop(o.full, base, o.frac, o.dx)
    if o.crop_only:
        return
    unit = json.load(open(o.unit, encoding="utf8"))
    paint.PRONOUN = unit.get("pronoun", "she")
    up = os.path.join(o.out, f"_crop_{os.path.basename(os.path.normpath(o.out))}.png")
    Image.open(base).save(up)
    g = paint.upload(up)
    ref = paint.upload(paint.on_white(o.full, o.out))
    look = unit["look"].split(", holding ")[0].split(" holding ")[0]
    for s in (int(x) for x in o.seeds.split(",")):
        got = paint.run(paint.graph(g, ref, TEXT.format(look=look), s, mp=1.0, start=g, denoise=o.denoise))
        open(os.path.join(o.out, f"plate_w{s}_full.png"), "wb").write(got["save_full"])
        open(os.path.join(o.out, f"plate_w{s}.png"), "wb").write(got["save_cut"])
        print("seed", s, flush=True)


if __name__ == "__main__":
    main()
