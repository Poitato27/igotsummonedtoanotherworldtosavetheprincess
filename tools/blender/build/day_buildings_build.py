"""Day-castle buildings (GDD §5): Treasury, Barracks, Chapel, Market. One script, one .blend per building.

  blender -b --factory-startup -P tools/blender/build/day_buildings_build.py -- --name treasury [--template x.glb]
  blender -b --factory-startup -P tools/blender/render_sprites.py -- --blend tools/blender/models/treasury.blend --name treasury

States per building:
  plot   foundation, scaffold, stones and planks   (not bought yet)
  lv1    the building                              (level 1)
  lv2    bigger or richer version                  (level 2; Treasury and Barracks only, GDD §5)

These are first passes from the GDD text, to be checked against the picked concepts
(E:\\AI\\out\\princess\\concept\\<name>) and their TRELLIS templates.
"""
from __future__ import annotations

import argparse
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import castlelib as L  # noqa: E402
import houselib as H  # noqa: E402

NAMES = ("treasury", "barracks", "chapel", "market")
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--name", required=True, choices=NAMES)
ap.add_argument("--template")
ap.add_argument("--out")
o = ap.parse_args(argv)
out = o.out or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", f"{o.name}.blend")

L.reset()
STONE, DARK, WOOD, WOOD_D, ROOF, SLATE, IRON, GOLD = (L.mat(k) for k in (
    "stone", "stone_dark", "wood", "wood_dark", "roof_red", "roof_slate", "iron", "gold"))
PLASTER = L.mat("plaster", "#e2d6bf")
FIRE = L.mat("glow_fire", emit=4.0)
GLOW = L.mat("glow_window", "#ffcf7a", emit=1.5)
STAINED = L.mat("glow_stained", "#6f8fe0", emit=1.2)


def hall(col, sfx: str, w: float, d: float, h: float, roof_h: float, roof=ROOF, stone_base: float = 0.0,
         plaster_upper: bool = False) -> None:
    """A rectangular building: stone plinth, walls (stone, or stone base + plaster upper), gable roof (ridge along X)."""
    L.box("plinth" + sfx, (w + 0.2, d + 0.2, 0.25), (0, 0, 0), DARK, col)
    if plaster_upper:
        L.box("base" + sfx, (w, d, stone_base), (0, 0, 0.25), STONE, col)
        L.box("upper" + sfx, (w, d, h - stone_base), (0, 0, 0.25 + stone_base), PLASTER, col)
        H.timber_frame("tf" + sfx, w, h - stone_base, -d / 2, 0.25 + stone_base, col, posts=5)
    else:
        L.box("walls" + sfx, (w, d, h), (0, 0, 0.25), STONE, col)
    H.gable("roof" + sfx, w, d, roof_h, (0, 0, 0.25 + h), roof, col, overhang=0.25)
    for side, x in (("l", -w / 2), ("r", w / 2)):   # gable ends under the roof
        e = H.gable_wall(f"end_{side}{sfx}", d, roof_h, 0, 0.25 + h, PLASTER if plaster_upper else STONE, col)
        e.rotation_euler.z = math.pi / 2
        e.location.x = x


def door(col, sfx: str, x: float, d: float, w: float = 0.8, h: float = 1.4, m=WOOD) -> None:
    L.box("door" + sfx, (w, 0.1, h), (x, -d / 2 - 0.03, 0.25), m, col, bevel=0.01)
    L.box("lintel" + sfx, (w + 0.2, 0.14, 0.14), (x, -d / 2 - 0.04, 0.25 + h), DARK, col)


# ---------------------------------------------------------------- Treasury: small strong stone house, gold crown sign
def treasury(level: int) -> None:
    col = L.state(f"lv{level}")
    s = f"_{level}"
    w, d = (3.4, 2.6) if level == 1 else (4.4, 2.8)
    hall(col, s, w, d, 2.2 if level == 1 else 2.6, 1.3, roof=ROOF)
    door(col, s, 0, d, 0.9, 1.5, m=WOOD_D)
    for j, z in enumerate((0.55, 1.15)):
        L.box(f"dband{j}{s}", (0.86, 0.04, 0.08), (0, -d / 2 - 0.1, z), IRON, col, bevel=0)
    for i, x in enumerate((-w / 2 + 0.6, w / 2 - 0.6)):
        L.box(f"bars{i}{s}", (0.4, 0.06, 0.45), (x, -d / 2 - 0.02, 1.2), IRON, col, bevel=0)
        H.window(f"win{i}{s}", (x, -d / 2, 1.2), col, w=0.3, h=0.4, glow=GLOW)
    sign = L.cylinder("sign" + s, 0.32, 0.06, (0, -d / 2 - 0.1, 2.15), GOLD, col, sides=16, bevel=0)
    sign.rotation_euler.x = math.pi / 2
    L.box("chest" + s, (0.6, 0.4, 0.4), (w / 2 + 0.2, -d / 2 - 0.5, 0), WOOD, col)
    L.box("chestband" + s, (0.62, 0.42, 0.06), (w / 2 + 0.2, -d / 2 - 0.5, 0.3), GOLD, col, bevel=0)
    if level == 2:   # a strongroom tower on the left and a guard torch
        L.box("vault2", (1.3, 1.3, 3.6), (-w / 2 - 0.5, 0.3, 0.25), STONE, col)
        L.wall_merlons("vmer2", 1.3, -0.35, 3.85, (0.28, 0.2, 0.3), 0.2, STONE, col)
        L.wall_merlons("vmer2b", 1.3, 0.95, 3.85, (0.28, 0.2, 0.3), 0.2, STONE, col)
        for ob in [x for x in col.objects if x.name.startswith("vmer2")]:
            ob.location.x += -w / 2 - 0.5
        L.banner("vbn2", 0.5, 1.0, (-w / 2 - 0.5, -0.36, 3.6), "banner_blue", col)
        L.cylinder("torch2", 0.07, 0.14, (0.75, -d / 2 - 0.2, 1.7), FIRE, col, sides=6, bevel=0)


# ---------------------------------------------------------------- Barracks: long timber-framed hall, weapon rack, dummy
def barracks(level: int) -> None:
    col = L.state(f"lv{level}")
    s = f"_{level}"
    w, d = (4.6, 2.6) if level == 1 else (5.6, 3.0)
    hall(col, s, w, d, 2.4, 1.4, roof=ROOF, stone_base=1.0, plaster_upper=True)
    door(col, s, -w / 2 + 0.9, d)
    for i in range(3 if level == 1 else 4):
        H.window(f"win{i}{s}", (-w / 2 + 2.0 + i * 0.9, -d / 2, 1.75), col, glow=GLOW)
    # weapon rack with spears, and a training dummy
    L.box("rack" + s, (1.2, 0.1, 0.08), (w / 2 - 0.9, -d / 2 - 0.7, 1.0), WOOD, col, bevel=0)
    for i in range(4):
        L.box(f"spear{i}{s}", (0.04, 0.04, 1.7), (w / 2 - 1.35 + i * 0.3, -d / 2 - 0.75, 0), WOOD_D, col, bevel=0)
        L.cone(f"tip{i}{s}", 0.05, 0.0, 0.18, (w / 2 - 1.35 + i * 0.3, -d / 2 - 0.75, 1.7), IRON, col, sides=4)
    L.cylinder("dummypost" + s, 0.05, 1.2, (-w / 2 - 0.6, -d / 2 - 0.6, 0), WOOD, col, sides=6, bevel=0)
    L.cylinder("dummy" + s, 0.22, 0.55, (-w / 2 - 0.6, -d / 2 - 0.6, 0.8), L.mat("straw", "#c9a45a"), col, sides=8)
    L.box("dummyarm" + s, (0.8, 0.06, 0.06), (-w / 2 - 0.6, -d / 2 - 0.6, 1.15), WOOD, col, bevel=0)
    L.banner("bn" + s, 0.5, 1.0, (0.6, -d / 2 - 0.05, 2.6), "banner_blue", col)
    if level == 2:   # a second storey wing and a drill yard fence
        L.box("wing2", (1.6, 1.6, 3.4), (w / 2 + 0.6, 0.4, 0.25), STONE, col)
        H.gable("wingroof2", 1.6, 1.6, 1.0, (w / 2 + 0.6, 0.4, 3.65), ROOF, col, ridge_along_x=False)
        H.window("wwin2", (w / 2 + 0.6, -0.4, 2.5), col, glow=GLOW)
        for i in range(6):
            L.box(f"fence{i}2", (0.08, 0.08, 0.7), (-w / 2 + 0.3 + i * 0.5, -d / 2 - 1.4, 0), WOOD, col, bevel=0)
        L.box("fencerail2", (2.6, 0.06, 0.08), (-w / 2 + 1.55, -d / 2 - 1.4, 0.55), WOOD, col, bevel=0)


# ---------------------------------------------------------------- Chapel: stone nave, bell tower, stained glass (1 level)
def chapel(level: int) -> None:
    col = L.state("lv1")
    s = "_1"
    w, d = 2.6, 4.0          # nave runs front to back: gable end faces the camera
    L.box("plinth" + s, (w + 0.2, d + 0.2, 0.25), (0, 0, 0), DARK, col)
    L.box("nave" + s, (w, d, 2.6), (0, 0, 0.25), STONE, col)
    H.gable("roof" + s, w, d, 1.6, (0, 0, 2.85), ROOF, col, overhang=0.2, ridge_along_x=False)
    H.gable_wall("front" + s, w, 1.6, -d / 2, 2.85, STONE, col)
    L.box("door" + s, (0.8, 0.1, 1.4), (0, -d / 2 - 0.03, 0.25), WOOD, col, bevel=0.01)
    top = L.cylinder("doorarch" + s, 0.4, 0.1, (0, -d / 2 - 0.08, 1.65), WOOD, col, sides=16, bevel=0)
    top.rotation_euler.x = math.pi / 2
    rose = L.cylinder("rose" + s, 0.4, 0.08, (0, -d / 2 - 0.1, 2.75), STAINED, col, sides=16, bevel=0)
    rose.rotation_euler.x = math.pi / 2
    for i, y in enumerate((-0.8, 0.6)):
        H.window(f"side{i}{s}", (-w / 2, y, 1.4), col, w=0.35, h=0.9, glow=STAINED, facing="-x")
    # bell tower on the right front corner
    bx, by = w / 2 + 0.55, -d / 2 + 0.6
    L.box("bt" + s, (1.1, 1.1, 4.6), (bx, by, 0.25), STONE, col)
    L.box("btopen" + s, (0.6, 0.08, 0.7), (bx, by - 0.56, 3.9), L.mat("gate_shadow", "#1d1a18"), col, bevel=0)
    L.cylinder("bell" + s, 0.18, 0.3, (bx, by - 0.4, 4.05), GOLD, col, sides=10)
    L.cone("btroof" + s, 0.85, 0.02, 1.6, (bx, by, 4.85), SLATE, col, sides=4)
    L.cylinder("cross" + s, 0.04, 0.35, (bx, by, 6.45), GOLD, col, sides=6, bevel=0)
    for i, x in enumerate((-0.6, 0.6)):     # candles at the door
        L.cylinder(f"candle{i}{s}", 0.05, 0.25, (x, -d / 2 - 0.35, 0), PLASTER, col, sides=6, bevel=0)
        L.cylinder(f"flame{i}{s}", 0.035, 0.08, (x, -d / 2 - 0.35, 0.25), FIRE, col, sides=6, bevel=0)


# ---------------------------------------------------------------- Market: stalls with striped awnings (1 level)
def market(level: int) -> None:
    col = L.state("lv1")
    s = "_1"
    stripes = (L.mat("awning_red", "#a8473a"), L.mat("awning_cream", "#e9dfc8"), L.mat("awning_blue", "#2f4f9e"))
    L.box("square" + s, (5.4, 3.6, 0.12), (0, 0, 0), STONE, col, bevel=0)
    for k, (x, y) in enumerate(((-1.6, -0.6), (1.6, -0.6), (0, 0.9))):
        L.box(f"counter{k}{s}", (1.6, 0.7, 0.9), (x, y, 0.12), WOOD, col)
        for i, (px, py) in enumerate(((-0.75, -0.3), (0.75, -0.3), (-0.75, 0.6), (0.75, 0.6))):
            L.box(f"pole{k}{i}{s}", (0.07, 0.07, 1.9), (x + px, y + py, 0.12), WOOD_D, col, bevel=0)
        for i in range(5):   # striped awning, tilted toward the camera
            a = L.box(f"awn{k}{i}{s}", (0.36, 1.3, 0.04), (x - 0.72 + i * 0.36, y + 0.1, 1.95), stripes[(i + k) % 2 * (1 + k % 2)], col, bevel=0)
            a.rotation_euler.x = 0.3
        for i in range(3):   # goods: crates, barrels, a sack
            L.box(f"crate{k}{i}{s}", (0.3, 0.3, 0.25), (x - 0.5 + i * 0.5, y - 0.15, 1.02), L.mat("crate", "#9a7148"), col)
    for i, (x, y) in enumerate(((-2.5, -1.3), (2.5, -1.2), (2.4, 1.3))):
        L.cylinder(f"barrel{i}{s}", 0.25, 0.6, (x, y, 0.12), WOOD, col, sides=10)
        L.cylinder(f"hoop{i}{s}", 0.26, 0.05, (x, y, 0.45), IRON, col, sides=10, bevel=0)
    L.cylinder("lamp" + s, 0.06, 2.2, (0, -1.6, 0.12), IRON, col, sides=6, bevel=0)
    L.cylinder("lampf" + s, 0.12, 0.2, (0, -1.6, 2.32), FIRE, col, sides=6, bevel=0)


BUILD = {"treasury": (treasury, (2.8, 3.0, 2)), "barracks": (barracks, (4.8, 3.0, 2)),
         "chapel": (chapel, (3.2, 4.2, 1)), "market": (market, (5.4, 3.6, 1))}
fn, (pw, pd, levels) = BUILD[o.name]
H.plot("plot", pw, pd, L.state("plot"))
for lv in range(1, levels + 1):
    fn(lv)
if o.template:
    L.import_template(o.template, height=5.0)
L.save(out)

