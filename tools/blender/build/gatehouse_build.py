"""Gatehouse (GDD §4: the gate on the back-row middle hex; §5 Gate building levels). Spans GATE_HEXES hexes.

  blender -b --factory-startup -P tools/blender/build/gatehouse_build.py -- [--template path/to/trellis.glb]
  blender -b --factory-startup -P tools/blender/render_sprites.py -- --blend tools/blender/models/gatehouse.blend --name gatehouse

States:
  base     two round towers, wall with a wooden gate and portcullis        (no Gate building)
  lv1      iron-banded doors, red cone roofs, more banners                 (Gate level 1: +500 health)
  lv2      lv1 plus iron spikes and burning braziers in front of the gate  (Gate level 2: 15 damage/s next to it)
  damaged  base with missing merlons, scorch, torn banners, rubble         (health below 50%)
  broken   doors smashed, a tower top fallen, rubble                       (gate at 0: the fight is lost)
"""
from __future__ import annotations

import argparse
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import castlelib as L  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--template")
ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "gatehouse.blend"))
o = ap.parse_args(argv)

L.reset()
STONE, DARK, WOOD, WOOD_D, ROOF, IRON, GOLD = (L.mat(k) for k in ("stone", "stone_dark", "wood", "wood_dark", "roof_red", "iron", "gold"))
FIRE = L.mat("glow_fire", emit=4.0)
SCORCH = L.mat("scorch", "#3b3631")
SHADOW = L.mat("gate_shadow", "#1d1a18")

SPAN = L.HEX * L.GATE_HEXES          # 6 m
TR = 0.95                            # tower radius
TX = SPAN / 2 - TR                   # tower centre x
TH = 4.6                             # tower height
WH = 3.6                             # wall height
WD = 1.8                             # wall depth
ARCH_W, ARCH_H = 1.6, 2.2


def towers(col, sfx: str, skip_l=(), skip_r=(), short_r: float = 0.0) -> None:
    for side, x, skip in (("l", -TX, skip_l), ("r", TX, skip_r)):
        h = TH - (short_r if side == "r" else 0)
        L.cylinder(f"tplinth_{side}{sfx}", TR * 1.1, 0.4, (x, 0, 0), DARK, col, sides=14)
        L.cylinder(f"tower_{side}{sfx}", TR, h, (x, 0, 0.4), STONE, col, sides=14)
        L.cylinder(f"tband_{side}{sfx}", TR * 1.04, 0.12, (x, 0, 0.4 + h * 0.6), DARK, col, sides=14)
        L.box(f"tslit_{side}{sfx}", (0.08, 0.1, 0.5), (x, -TR + 0.02, 0.4 + h * 0.45), L.mat("iron"), col, bevel=0)
        if short_r and side == "r":
            continue
        L.cylinder(f"tdeck_{side}{sfx}", TR * 1.15, 0.18, (x, 0, 0.4 + h), DARK, col, sides=14)
        for m in L.crenellations(f"tmer_{side}{sfx}", TR * 1.05, 0.58 + h, 10, (0.34, 0.24, 0.38), STONE, col, skip=skip):
            m.location.x += x


def wall(col, sfx: str, skip=()) -> None:
    w = SPAN - 2 * TX
    L.box(f"wall{sfx}", (w + 0.2, WD, WH), (0, 0, 0), STONE, col)
    L.box(f"wallband{sfx}", (w + 0.25, WD + 0.05, 0.14), (0, 0, WH - 0.5), DARK, col)
    L.box(f"walkway{sfx}", (w + 0.3, WD + 0.2, 0.16), (0, 0, WH), DARK, col)
    L.wall_merlons(f"wmer{sfx}", w, -WD / 2 - 0.05, WH + 0.16, (0.36, 0.26, 0.4), 0.26, STONE, col, skip=skip)
    # arch: a dark recess with a round top, and the portcullis bars in front of the doors
    L.box(f"arch{sfx}", (ARCH_W, 0.2, ARCH_H), (0, -WD / 2 + 0.05, 0), SHADOW, col, bevel=0)
    top = L.cylinder(f"archtop{sfx}", ARCH_W / 2, 0.2, (0, -WD / 2 + 0.15, ARCH_H), SHADOW, col, sides=16, bevel=0)
    top.rotation_euler.x = math.pi / 2
    L.box(f"keystone{sfx}", (0.3, 0.12, 0.35), (0, -WD / 2 - 0.04, ARCH_H + ARCH_W / 2 - 0.1), DARK, col)


def doors(col, sfx: str, banded: bool) -> None:
    for i, x in enumerate((-ARCH_W / 4, ARCH_W / 4)):
        L.box(f"door{i}{sfx}", (ARCH_W / 2 - 0.04, 0.12, ARCH_H - 0.05), (x, -WD / 2 - 0.02, 0), WOOD, col, bevel=0.01)
        if banded:
            for j, z in enumerate((0.45, 1.15, 1.85)):
                L.box(f"band{i}{j}{sfx}", (ARCH_W / 2 - 0.08, 0.04, 0.1), (x, -WD / 2 - 0.1, z), IRON, col, bevel=0)


def portcullis(col, sfx: str, raised: float = 1.3) -> None:
    for i in range(6):
        x = -ARCH_W / 2 + 0.15 + i * (ARCH_W - 0.3) / 5
        L.box(f"pbar{i}{sfx}", (0.05, 0.05, 1.0), (x, -WD / 2 - 0.18, raised), IRON, col, bevel=0)
    for j in range(3):
        L.box(f"prail{j}{sfx}", (ARCH_W - 0.2, 0.05, 0.05), (0, -WD / 2 - 0.18, raised + 0.15 + j * 0.35), IRON, col, bevel=0)


def torches(col, sfx: str) -> None:
    for i, x in enumerate((-ARCH_W / 2 - 0.35, ARCH_W / 2 + 0.35)):
        L.box(f"tbr{i}{sfx}", (0.08, 0.2, 0.08), (x, -WD / 2 - 0.1, 2.0), IRON, col, bevel=0)
        L.cylinder(f"tfire{i}{sfx}", 0.07, 0.14, (x, -WD / 2 - 0.2, 2.08), FIRE, col, sides=6, bevel=0)


def banners(col, sfx: str, many: bool, torn: bool = False) -> None:
    L.banner(f"bn_c{sfx}", 0.7, 1.2, (0, -WD / 2 - 0.08, WH - 0.15), "banner_blue", col, torn=torn)
    if many:
        for side, x in (("l", -TX), ("r", TX)):
            L.banner(f"bn_{side}{sfx}", 0.5, 1.1, (x, -TR - 0.06, 0.4 + TH * 0.92), "banner_blue", col, torn=torn)


def roofs(col, sfx: str) -> None:
    for side, x in (("l", -TX), ("r", TX)):
        L.cone(f"roof_{side}{sfx}", TR * 1.25, 0.03, 1.6, (x, 0, 0.58 + TH + 0.38), ROOF, col, sides=14)
        L.cylinder(f"fin_{side}{sfx}", 0.05, 0.3, (x, 0, 0.58 + TH + 1.95), GOLD, col, sides=6, bevel=0)


def build_base() -> None:
    col = L.state("base")
    towers(col, "_0")
    wall(col, "_0")
    doors(col, "_0", banded=False)
    portcullis(col, "_0")
    torches(col, "_0")
    banners(col, "_0", many=False)


def build_lv1() -> None:
    col = L.state("lv1")
    towers(col, "_1")
    wall(col, "_1")
    doors(col, "_1", banded=True)
    portcullis(col, "_1")
    torches(col, "_1")
    banners(col, "_1", many=True)
    roofs(col, "_1")


def build_lv2() -> None:
    col = L.state("lv2")
    towers(col, "_2")
    wall(col, "_2")
    doors(col, "_2", banded=True)
    portcullis(col, "_2")
    torches(col, "_2")
    banners(col, "_2", many=True)
    roofs(col, "_2")
    # iron spikes in a row before the gate, and two burning braziers: the gate now hurts enemies next to it
    for i in range(7):
        x = -1.5 + i * 0.5
        s = L.cone(f"spike{i}_2", 0.08, 0.0, 0.7, (x, -WD / 2 - 0.9, 0), IRON, col, sides=6)
        s.rotation_euler.x = -0.35
    for i, x in enumerate((-ARCH_W / 2 - 0.5, ARCH_W / 2 + 0.5)):
        L.cylinder(f"braz{i}_2", 0.22, 0.6, (x, -WD / 2 - 0.55, 0), IRON, col, sides=8)
        L.cylinder(f"brazf{i}_2", 0.16, 0.25, (x, -WD / 2 - 0.55, 0.6), FIRE, col, sides=8, bevel=0)


def build_damaged() -> None:
    col = L.state("damaged")
    towers(col, "_d", skip_l=(2, 7), skip_r=(1, 5, 6))
    wall(col, "_d", skip=(1, 4))
    doors(col, "_d", banded=False)
    portcullis(col, "_d", raised=1.0)
    torches(col, "_d")
    banners(col, "_d", many=False, torn=True)
    L.rubble("rub_d", (-1.2, -WD / 2 - 0.4, 0), 0.6, 8, STONE, col, seed=4)
    L.rubble("rub_d2", (1.6, -WD / 2 - 0.3, 0), 0.5, 6, DARK, col, seed=8)


def build_broken() -> None:
    col = L.state("broken")
    towers(col, "_b", skip_l=(0, 2, 3, 7, 8), short_r=2.0)
    wall(col, "_b", skip=(0, 1, 3, 4, 5))
    # smashed doors: one lies flat, one hangs crooked
    d = L.box("door0_b", (ARCH_W / 2 - 0.04, 0.12, ARCH_H - 0.05), (-ARCH_W / 4, -WD / 2 - 1.0, 0), WOOD_D, col, bevel=0.01)
    d.rotation_euler.x = -1.45
    d2 = L.box("door1_b", (ARCH_W / 2 - 0.04, 0.12, ARCH_H - 0.4), (ARCH_W / 4 + 0.1, -WD / 2 - 0.1, 0), WOOD_D, col, bevel=0.01)
    d2.rotation_euler.y = 0.2
    L.rubble("rub_b", (TX, -TR, 0), 1.2, 16, STONE, col, seed=6)
    L.rubble("rub_b2", (0, -WD / 2 - 0.6, 0), 1.0, 10, DARK, col, seed=12)
    L.banner("bn_b", 0.7, 1.2, (-0.5, -WD / 2 - 0.08, WH - 0.4), "banner_blue", col, torn=True)


build_base()
build_lv1()
build_lv2()
build_damaged()
build_broken()
if o.template:
    L.import_template(o.template, height=TH + 2.5)
L.save(o.out)
