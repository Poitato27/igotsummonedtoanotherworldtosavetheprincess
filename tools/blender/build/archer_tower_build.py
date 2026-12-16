"""Archer Tower (GDD §4: the castle's 2 towers; Walls & Towers building). Example and template for new builds.

  blender -b --factory-startup -P tools/blender/build/archer_tower_build.py -- [--template path/to/trellis.glb] [--out tools/blender/models/archer_tower.blend]
  blender -b --factory-startup -P tools/blender/render_sprites.py -- --blend tools/blender/models/archer_tower.blend --name archer_tower

States (one collection each, rendered one at a time from the game camera):
  lv1       stone tower, wooden hoard roof            (tower level 1)
  lv2       taller, slate cone roof, gold finial      (after a Walls & Towers upgrade)
  damaged   lv1 with missing merlons, scorch, torn banner  (structure HP below 50%)
  broken    stump and rubble                          (destroyed; returns at 25% next fight, GDD D4)

Re-running this script overwrites hand edits in the .blend. After editing the .blend by hand, only render.
Copy this file to start a new building: change build_*() and STATES, keep the save line.
"""
from __future__ import annotations

import argparse
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import castlelib as L  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--template", help="TRELLIS.2 GLB from tools/art/template3d.py, shown as a hidden wire reference")
ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "archer_tower.blend"))
o = ap.parse_args(argv)

L.reset()   # first: materials below live in the new empty file
R = L.HEX * 0.42          # tower radius: fits one hex with a margin for the base
STONE, DARK, WOOD, ROOF, SLATE, IRON, GOLD = (L.mat(k) for k in ("stone", "stone_dark", "wood", "roof_red", "roof_slate", "iron", "gold"))
FIRE = L.mat("glow_fire", emit=4.0)


def body(col, h: float, suffix: str = "") -> None:
    L.cylinder("plinth" + suffix, R * 1.12, 0.35, (0, 0, 0), DARK, col, sides=12)
    L.cylinder("shaft" + suffix, R, h, (0, 0, 0.35), STONE, col, sides=12)
    L.cylinder("band" + suffix, R * 1.04, 0.12, (0, 0, 0.35 + h * 0.55), DARK, col, sides=12)
    # arrow slits facing the camera side (-Y and -X)
    for i, z in enumerate((0.35 + h * 0.35, 0.35 + h * 0.72)):
        L.box(f"slit{i}" + suffix, (0.08, 0.1, 0.45), (0, -R + 0.02, z), IRON, col, bevel=0)
        L.box(f"slitx{i}" + suffix, (0.1, 0.08, 0.45), (-R + 0.02, 0, z + 0.2), IRON, col, bevel=0)
    L.box("door" + suffix, (0.45, 0.1, 0.8), (0.0, -R + 0.03, 0.35), WOOD, col, bevel=0.01)


def top(col, z: float, skip=(), suffix: str = "") -> None:
    L.cylinder("deck" + suffix, R * 1.15, 0.18, (0, 0, z), DARK, col, sides=12)
    L.crenellations("merlon" + suffix, R * 1.05, z + 0.18, 10, (0.32, 0.22, 0.35), STONE, col, skip=skip)
    L.cylinder("brazier" + suffix, 0.14, 0.12, (R * 0.5, -R * 0.4, z + 0.18), IRON, col, sides=8)
    L.cylinder("fire" + suffix, 0.09, 0.1, (R * 0.5, -R * 0.4, z + 0.3), FIRE, col, sides=6, bevel=0)


def build_lv1() -> None:
    col = L.state("lv1")
    h = 3.0
    body(col, h)
    top(col, 0.35 + h)
    z = 0.35 + h + 0.18
    for i in range(4):   # wooden hoard posts and a low red roof
        import math
        a = math.pi / 4 + i * math.pi / 2
        L.box(f"post{i}", (0.1, 0.1, 0.7), (R * 0.75 * math.cos(a), R * 0.75 * math.sin(a), z), WOOD, col, bevel=0.01)
    L.cone("roof", R * 1.25, R * 0.2, 0.7, (0, 0, z + 0.7), ROOF, col, sides=12)
    L.banner("banner", 0.45, 0.9, (0.0, -R - 0.05, 0.35 + h * 0.95), "banner_blue", col)


def build_lv2() -> None:
    col = L.state("lv2")
    h = 3.8
    body(col, h, "_2")
    top(col, 0.35 + h, suffix="_2")
    z = 0.35 + h + 0.18
    L.cylinder("turret_2", R * 0.62, 0.9, (0, 0, z), STONE, col, sides=12)
    L.cone("roof_2", R * 0.8, 0.02, 1.4, (0, 0, z + 0.9), SLATE, col, sides=12)
    L.cylinder("finial_2", 0.05, 0.35, (0, 0, z + 2.3), GOLD, col, sides=6, bevel=0)
    L.banner("banner_2", 0.5, 1.1, (0.0, -R - 0.05, 0.35 + h * 0.95), "banner_blue", col)
    L.banner("banner_2b", 0.5, 1.1, (-R - 0.05, 0.0, 0.35 + h * 0.6), "banner_blue", col).rotation_euler.z = -1.5708


def build_damaged() -> None:
    col = L.state("damaged")
    h = 3.0
    body(col, h, "_d")
    top(col, 0.35 + h, skip=(1, 2, 6), suffix="_d")
    L.cone("roof_d", R * 1.25, R * 0.2, 0.55, (0.1, 0, 0.35 + h + 0.9), WOOD, col, sides=7).rotation_euler.y = 0.25
    L.banner("banner_d", 0.45, 0.9, (0.0, -R - 0.05, 0.35 + h * 0.95), "banner_blue", col, torn=True)
    L.cylinder("scorch_d", R * 1.01, 0.6, (0, 0, 0.35 + h * 0.62), L.mat("scorch", "#3b3631"), col, sides=12).scale = (1, 1, 1)
    L.rubble("rubble_d", (R * 0.9, -R * 0.6, 0), 0.6, 7, STONE, col, seed=3)


def build_broken() -> None:
    col = L.state("broken")
    L.cylinder("plinth_b", R * 1.12, 0.35, (0, 0, 0), DARK, col, sides=12)
    L.cylinder("stump_b", R, 1.1, (0, 0, 0.35), STONE, col, sides=12)
    L.crenellations("jag_b", R * 0.95, 1.45, 10, (0.3, 0.25, 0.4), STONE, col, skip=(0, 3, 4, 7, 8))
    L.rubble("rubble_b", (0, -R * 0.9, 0), 1.2, 16, STONE, col, seed=5)
    L.rubble("rubble_b2", (R, 0.3, 0), 0.8, 8, DARK, col, seed=9)


build_lv1()
build_lv2()
build_damaged()
build_broken()
if o.template:
    L.import_template(o.template, height=5.0)
L.save(o.out)
