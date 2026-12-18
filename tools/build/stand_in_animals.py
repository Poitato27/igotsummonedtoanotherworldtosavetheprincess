"""Stand-in frames for night 0's wild animals (Wolf, Boar, Bear) in game/art/units/<id>/.

Until the animals have painted sets, this draws a simple shaded side view of each one (facing screen
right, like the painted sets): 512x640 frames, feet on the shared pixel (256, 431). fig_h is 220 (the
heroines use 260), so the animals read a little larger than life on the board: a wolf about half a
person's height, a bear about as tall as her shoulder.
Poses: idle, windup (crouch), strike (lunge) and hurt (recoil). These are stand-ins, not final art.
    python3 tools/build/stand_in_animals.py
"""
import json
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "art", "units")
W, H = 512, 640
FOOT = (256, 431)
FIG_H = 220
SS = 2  # draw at 2x, then scale down (soft edges)
OUTLINE = (34, 24, 20)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def ellipse_pts(cx, cy, rx, ry, rot=0.0, n=48):
    c, s = math.cos(rot), math.sin(rot)
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


class Painter:
    """Shapes in figure space (feet line y = 0, x = 0 at the body middle, up is negative)."""

    def __init__(self, seed):
        self.img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
        self.rng = random.Random(seed)

    def _xy(self, pts):
        return [((FOOT[0] + x) * SS, (FOOT[1] + y) * SS) for x, y in pts]

    def part(self, pts, base, fur=0, light=0.35):
        """One shaded part: lit from the upper left, darker underneath, short fur strokes."""
        pts = self._xy(pts)
        mask = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(mask).polygon(pts, fill=255)
        bbox = mask.getbbox()
        if bbox is None:
            return
        x0, y0, x1, y1 = bbox
        layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        hi = lerp(base, (255, 240, 215), light)
        lo = lerp(base, (10, 8, 12), 0.45)
        for y in range(y0, y1 + 1):
            t = (y - y0) / max(1, y1 - y0)
            d.line([(x0, y), (x1, y)], fill=lerp(hi, lo, t ** 0.8) + (255,))
        # fur strokes
        for _ in range(fur):
            x = self.rng.uniform(x0, x1)
            y = self.rng.uniform(y0, y1)
            ln = self.rng.uniform(6, 14) * SS
            ang = self.rng.uniform(1.9, 2.5)
            t = (y - y0) / max(1, y1 - y0)
            col = lerp(lerp(hi, lo, t), (0, 0, 0) if self.rng.random() < 0.6 else (255, 245, 225), 0.22)
            d.line([(x, y), (x + math.cos(ang) * ln, y + math.sin(ang) * ln)], fill=col + (255,), width=SS)
        layer.putalpha(mask)
        self.img.alpha_composite(layer)

    def blob(self, cx, cy, rx, ry, base, rot=0.0, fur=0, light=0.35):
        self.part(ellipse_pts(cx, cy, rx, ry, rot), base, fur, light)

    def limb(self, top, bottom, w_top, w_bot, base, fur=0, light=0.2):
        (x0, y0), (x1, y1) = top, bottom
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy) or 1
        nx, ny = -dy / ln, dx / ln
        pts = [(x0 + nx * w_top, y0 + ny * w_top), (x1 + nx * w_bot, y1 + ny * w_bot),
               (x1 + dx / ln * w_bot * 0.6, y1 + dy / ln * w_bot * 0.6),
               (x1 - nx * w_bot, y1 - ny * w_bot), (x0 - nx * w_top, y0 - ny * w_top)]
        self.part(pts, base, fur, light)

    def dot(self, x, y, r, col):
        (px, py), = self._xy([(x, y)])
        ImageDraw.Draw(self.img).ellipse([px - r * SS, py - r * SS, px + r * SS, py + r * SS], fill=col)

    def stroke(self, pts, col, w):
        ImageDraw.Draw(self.img).line(self._xy(pts), fill=col, width=int(w * SS), joint="curve")

    def finish(self, angle=0.0, shift=(0, 0), tint=None):
        im = self.img
        # dark painted outline around the whole figure
        a = im.getchannel("A")
        grown = a.filter(ImageFilter.MaxFilter(2 * SS + 1))
        edge = Image.new("RGBA", im.size, OUTLINE + (255,))
        edge.putalpha(grown)
        edge.alpha_composite(im)
        im = edge
        if tint is not None:
            over = Image.new("RGBA", im.size, tint[:3] + (0,))
            over.putalpha(im.getchannel("A").point(lambda v: v * tint[3] // 255))
            im.alpha_composite(over)
        if angle:
            im = im.rotate(angle, resample=Image.BICUBIC, center=(FOOT[0] * SS, FOOT[1] * SS))
        if shift != (0, 0):
            im = ImageChops.offset(im, shift[0] * SS, shift[1] * SS)
        im = im.resize((W, H), Image.LANCZOS)
        # soft ground shadow under the feet
        sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        return im


# ---------------------------------------------------------------- the animals
# pose: dict with lean (body forward), crouch (body lower), jaw (mouth open), head (head drop)

def wolf(p, pose):
    fur = (112, 112, 118)
    dark = (70, 68, 74)
    belly = (170, 165, 158)
    lean, crouch, jaw, hd = pose["lean"], pose["crouch"], pose["jaw"], pose["head"]
    by = -62 + crouch
    # far legs (a bit higher: they stand further back)
    p.limb((-42 + lean * 0.3, by + 4), (-50 + lean * 0.1, -6), 9, 5, dark)
    p.limb((40 + lean, by + 6), (52 + lean * 1.6, -6), 8, 5, dark)
    # tail
    p.part([(-62 + lean * 0.5, by - 10), (-98, by - 2 - crouch * 0.5), (-112, by + 22), (-92, by + 14), (-66 + lean * 0.5, by + 6)], dark, 25)
    # body
    p.blob(lean * 0.5, by, 66, 25, fur, rot=-0.06 + lean * 0.004, fur=90)
    p.blob(lean * 0.5 + 6, by + 12, 48, 12, belly, light=0.2)
    # neck and head
    hx, hy = 64 + lean * 1.3, by - 18 + hd
    p.blob(hx - 14, hy + 10, 22, 24, fur, rot=0.6, fur=30)
    p.blob(hx, hy, 19, 16, fur, fur=20)
    p.part([(hx + 8, hy - 8), (hx + 38, hy + 2 + jaw * 0.3), (hx + 36, hy + 8), (hx + 8, hy + 8)], fur, 8)  # snout
    p.part([(hx + 8, hy + 8), (hx + 34, hy + 9 + jaw), (hx + 8, hy + 14 + jaw * 0.5)], dark)  # jaw
    if jaw > 3:
        p.stroke([(hx + 14, hy + 9), (hx + 32, hy + 9 + jaw * 0.6)], (240, 230, 210), 2)
    p.part([(hx - 10, hy - 10), (hx - 6, hy - 34), (hx + 4, hy - 12)], dark)  # ears
    p.part([(hx - 2, hy - 12), (hx + 4, hy - 32), (hx + 12, hy - 10)], fur)
    p.dot(hx + 38, hy + 3 + jaw * 0.3, 3, (20, 16, 16, 255))  # nose
    p.dot(hx + 10, hy - 3, 2.6, (230, 190, 80, 255))  # eye
    # near legs
    p.limb((-36 + lean * 0.3, by + 8), (-44 + lean * 0.1, 0), 11, 6, fur, fur=10)
    p.limb((44 + lean, by + 10), (58 + lean * 1.6, 0), 10, 6, fur, fur=10)


def boar(p, pose):
    hide = (104, 74, 52)
    dark = (64, 44, 32)
    lean, crouch, jaw, hd = pose["lean"], pose["crouch"], pose["jaw"], pose["head"]
    by = -58 + crouch
    p.limb((-38 + lean * 0.3, by + 10), (-44, -6), 11, 7, dark)
    p.limb((34 + lean, by + 12), (42 + lean * 1.4, -6), 11, 7, dark)
    p.part([(-66, by - 6), (-82, by - 14), (-80, by - 4)], dark)  # tail
    p.blob(lean * 0.5, by, 70, 36, hide, rot=0.08, fur=140)
    # bristly ridge along the back
    for i in range(14):
        x = -50 + i * 8 + lean * 0.5
        top = by - 34 + abs(i - 7) * 1.3
        p.stroke([(x, top + 6), (x + 3, top - 8)], dark, 3)
    hx, hy = 70 + lean * 1.3, by + 4 + hd
    p.blob(hx - 10, hy - 2, 28, 28, hide, rot=0.4, fur=40)
    p.part([(hx + 4, hy - 16), (hx + 40, hy + 2), (hx + 42, hy + 14), (hx + 6, hy + 20)], hide, 10)  # snout
    p.blob(hx + 42, hy + 8, 6, 8, (150, 100, 90))  # nose disc
    p.stroke([(hx + 22, hy + 14 + jaw * 0.3), (hx + 30, hy - 2 - jaw * 0.2)], (238, 228, 200), 4)  # tusk
    p.part([(hx - 18, hy - 22), (hx - 10, hy - 44), (hx - 2, hy - 20)], dark)  # ear
    p.dot(hx + 6, hy - 6, 2.6, (30, 18, 12, 255))
    p.limb((-34 + lean * 0.3, by + 14), (-40, 0), 13, 8, hide, fur=8)
    p.limb((38 + lean, by + 14), (48 + lean * 1.4, 0), 13, 8, hide, fur=8)


def bear(p, pose):
    fur = (88, 60, 40)
    dark = (52, 36, 26)
    lean, crouch, jaw, hd = pose["lean"], pose["crouch"], pose["jaw"], pose["head"]
    by = -104 + crouch
    p.limb((-56 + lean * 0.3, by + 20), (-62, -8), 22, 15, dark, fur=10)
    p.limb((50 + lean, by + 22), (60 + lean * 1.5, -8), 20, 15, dark, fur=10)
    p.blob(lean * 0.5, by, 98, 56, fur, rot=-0.05, fur=260)
    p.blob(-40 + lean * 0.4, by - 24, 50, 40, fur, fur=60)  # shoulder hump at the back? (rump)
    p.blob(36 + lean * 0.6, by - 30, 46, 36, fur, fur=60)  # shoulder hump
    hx, hy = 98 + lean * 1.3, by - 20 + hd
    p.blob(hx - 8, hy, 36, 32, fur, fur=60)
    p.part([(hx + 12, hy - 10), (hx + 50, hy + 4 + jaw * 0.2), (hx + 48, hy + 16), (hx + 12, hy + 20)], (120, 88, 62), 12)  # muzzle
    p.part([(hx + 12, hy + 18), (hx + 44, hy + 18 + jaw), (hx + 12, hy + 26 + jaw * 0.5)], dark)  # jaw
    if jaw > 3:
        p.stroke([(hx + 18, hy + 18), (hx + 40, hy + 18 + jaw * 0.7)], (235, 225, 205), 3)
    p.blob(hx - 22, hy - 30, 10, 10, dark)  # ears
    p.blob(hx - 4, hy - 32, 10, 10, fur)
    p.dot(hx + 50, hy + 8 + jaw * 0.2, 5, (18, 12, 10, 255))
    p.dot(hx + 12, hy - 8, 3.2, (20, 14, 10, 255))
    p.limb((-50 + lean * 0.3, by + 26), (-56, 0), 25, 17, fur, fur=16)
    p.limb((56 + lean, by + 26), (68 + lean * 1.5, 0), 23, 17, fur, fur=16)
    # claws
    for x in (-50, 78 + lean * 1.5):
        for k in range(3):
            p.stroke([(x + k * 6, -2), (x + k * 6 + 5, 4)], (220, 210, 190), 2)


POSES = {
    "idle": dict(lean=0, crouch=0, jaw=0, head=0, angle=0, shift=(0, 0), tint=None),
    "windup": dict(lean=-10, crouch=8, jaw=2, head=6, angle=2, shift=(-6, 0), tint=None),
    "strike": dict(lean=18, crouch=2, jaw=12, head=4, angle=-4, shift=(14, 0), tint=None),
    "hurt": dict(lean=-6, crouch=4, jaw=6, head=-6, angle=6, shift=(-8, 0), tint=(200, 40, 30, 28)),
}
ANIMALS = {"wolf": wolf, "boar": boar, "bear": bear}


def main():
    for name, fn in ANIMALS.items():
        d = os.path.join(OUT, name)
        os.makedirs(d, exist_ok=True)
        poses = {}
        for pose, pz in POSES.items():
            p = Painter(hash(name) & 0xFFFF)
            p.rng.seed(sum(map(ord, name)) * 31 + len(pose))
            fn(p, pz)
            im = p.finish(pz["angle"], pz["shift"], pz["tint"])
            im.save(os.path.join(d, "front_%s.png" % pose))
            poses[pose] = {"img": "front_%s.png" % pose, "foot": list(FOOT), "flip": False}
        meta = {
            "about": "STAND-IN: drawn by tools/build/stand_in_animals.py until the painted set is in",
            "fig_h": FIG_H,
            "facings": {"front": poses},
            "anim": {"idle": "idle", "attack": ["windup", "strike", "strike"], "hurt": "hurt"},
        }
        with open(os.path.join(d, "frames.json"), "w") as f:
            json.dump(meta, f, indent=1)
        print("wrote", d)


if __name__ == "__main__":
    main()
