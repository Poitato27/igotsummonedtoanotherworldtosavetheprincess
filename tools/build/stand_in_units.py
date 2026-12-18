"""Makes the stand-in unit frames in game/art/units/ (until every unit has its own painted frames).

Every frame is put on the same 320x320 canvas with the feet at (160, 296) and the figure about
200 px tall, so the game can draw them all with one offset.
- isolde: the 3D-guided frames in staging/unit_test/isolde/guided (back view = your side).
- maren: maren_back / maren_cast.
- raider (every enemy): raider / raider_strike / raider_hurt.
- the other 18: Isolde (knights, fighters) or Maren (archers, mages, clerics) with the tabard/robe
  recolored per unit.
    python3 tools/build/stand_in_units.py <screen_mocks/art folder>
"""
import colorsys
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "art", "units")
ART = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/screen_mocks/art"
GUIDED = os.path.join(ROOT, "staging", "unit_test", "isolde", "guided")
CANVAS = (320, 320)
FOOT = (160, 296)
FIG_H = 200.0

# Robe / tabard color per unit (hue 0..1, saturation scale, value scale). Tasteful, varied.
TINTS = {
    "agnes": (0.13, 0.9, 1.0), "astrid": (0.12, 1.0, 1.1), "celeste": (0.55, 0.5, 1.25),
    "dario": (0.30, 0.8, 0.85), "elodie": (0.78, 0.8, 0.9), "greta": (0.08, 0.8, 0.8),
    "hilde": (0.38, 0.7, 0.8), "kes": (0.10, 0.9, 0.9), "lira": (0.36, 0.8, 0.9),
    "magda": (0.0, 0.85, 0.75), "nell": (0.75, 0.7, 0.9), "roland": (0.62, 0.3, 0.8),
    "sera": (0.97, 0.8, 0.8), "thalia": (0.45, 0.7, 0.8), "tilly": (0.15, 0.25, 1.2),
    "tobin": (0.07, 0.7, 0.7), "wren": (0.60, 0.9, 1.0), "zara": (0.83, 0.75, 0.75),
}
HEAVY = {"KNIGHT", "MELEE", "ROGUE"}


def place(im, foot, fig_h):
    """Scales im so the figure is FIG_H tall and puts its feet on FOOT."""
    s = FIG_H / fig_h
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    c = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    x = round(FOOT[0] - foot[0] * s)
    y = round(FOOT[1] - foot[1] * s)
    c.paste(im, (x, y), im)
    return c


def bottom_foot(im):
    """Feet of a cut-out: middle of the opaque pixels in its lowest rows."""
    a = np.array(im)[:, :, 3]
    ys = np.where(a.max(axis=1) > 128)[0]
    y1 = ys.max()
    band = a[max(0, y1 - 12):y1 + 1]
    xs = np.where(band.max(axis=0) > 128)[0]
    return ((xs.min() + xs.max()) / 2.0, float(y1)), float(y1 - ys.min())


def recolor(im, band, tint):
    """Moves every strongly colored pixel whose hue is in band to the tint hue."""
    a = np.asarray(im).astype(np.float32) / 255.0
    rgb = a[:, :, :3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    d = mx - mn + 1e-6
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
    s = np.where(mx > 0, d / (mx + 1e-6), 0)
    v = mx
    lo, hi, smin = band
    inb = ((h >= lo) & (h <= hi)) if lo <= hi else ((h >= lo) | (h <= hi))
    w = np.clip((s - smin) / 0.15, 0, 1) * inb
    th, ts, tv = tint
    nh = np.full_like(h, th)
    ns = np.clip(s * ts, 0, 1)
    nv = np.clip(v * tv, 0, 1)
    out = hsv_to_rgb(nh, ns, nv)
    rgb2 = rgb * (1 - w[..., None]) + out * w[..., None]
    a[:, :, :3] = rgb2
    return Image.fromarray((a * 255).round().astype(np.uint8), "RGBA")


def hsv_to_rgb(h, s, v):
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    choices = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]
    out = np.zeros(h.shape + (3,), np.float32)
    for k, (cr, cg, cb) in enumerate(choices):
        m = i == k
        out[m, 0], out[m, 1], out[m, 2] = cr[m], cg[m], cb[m]
    return out


def save(frames, uid):
    d = os.path.join(OUT, uid)
    os.makedirs(d, exist_ok=True)
    for pose, im in frames.items():
        im.save(os.path.join(d, pose + ".png"), optimize=True)


def isolde_frames():
    meta = json.load(open(os.path.join(GUIDED, "frames.json")))
    fig_h = meta["fig_h"]
    out = {}
    for pose in ("idle", "strike", "hurt"):
        f = meta["facings"]["back"][pose]
        im = Image.open(os.path.join(GUIDED, f["img"])).convert("RGBA")
        out[pose] = place(im, f["foot"], fig_h)
    out["cast"] = out["strike"]
    return out


def cut(name, ref_h=None):
    im = Image.open(os.path.join(ART, name)).convert("RGBA")
    foot, h = bottom_foot(im)
    return im, foot, (ref_h if ref_h else h)


def maren_frames():
    im, foot, h = cut("maren_back.png")
    out = {"idle": place(im, foot, h)}
    c, cf, _ = cut("maren_cast.png")
    out["cast"] = place(c, cf, h)
    out["strike"] = out["cast"]
    out["hurt"] = out["idle"]
    return out


def raider_frames():
    im, foot, h = cut("raider.png")
    h *= 0.95
    out = {"idle": place(im, foot, h)}
    for pose, f in (("strike", "raider_strike.png"), ("hurt", "raider_hurt.png")):
        c, cf, _ = cut(f)
        out[pose] = place(c, cf, h)
    out["cast"] = out["strike"]
    return out


def main():
    roles = {}
    units_dir = os.path.join(ROOT, "game", "data", "units")
    names = ["MELEE", "KNIGHT", "ARCHER", "MAGE", "ROGUE", "CLERIC"]
    for f in sorted(os.listdir(units_dir)):
        if f.endswith(".tres"):
            role = 0
            for line in open(os.path.join(units_dir, f)):
                if line.startswith("role = "):
                    role = int(line.split("=")[1])
            roles[f[:-5]] = names[role]
    iso = isolde_frames()
    mar = maren_frames()
    if not os.path.exists(os.path.join(OUT, "isolde", "frames.json")):
        save(iso, "isolde")   # her painted set (frames.json) wins once it is in
    save(mar, "maren")
    save(raider_frames(), "raider")
    for uid, role in roles.items():
        if uid in ("isolde", "maren"):
            continue
        tint = TINTS.get(uid, (0.5, 0.6, 0.9))
        if role in HEAVY:
            band = (0.52, 0.70, 0.25)   # Isolde's blue tabard
            frames = {p: recolor(im, band, tint) for p, im in iso.items()}
        else:
            band = (0.955, 0.045, 0.35)  # Maren's red robe
            frames = {p: recolor(im, band, tint) for p, im in mar.items()}
        save(frames, uid)
        print(uid, role)


if __name__ == "__main__":
    main()
