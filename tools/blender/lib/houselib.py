"""Extra shapes for the day-castle buildings (houses, halls, stalls), on top of castlelib.

gable roofs, timber framing, windows that glow at night, and a 'plot' state (foundation + scaffold) for a
building that is not bought yet. Same conventions as castlelib: metres, +Z up, footprint centred on the origin,
front faces -Y (the game camera looks from -Y).
"""
from __future__ import annotations

from typing import Sequence

import bpy

import castlelib as L


def mesh_object(name: str, verts: list[tuple[float, float, float]], faces: list[list[int]], m: bpy.types.Material,
                col: bpy.types.Collection) -> bpy.types.Object:
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    L.paint(ob, m)
    return ob


def gable(name: str, width: float, depth: float, height: float, loc: Sequence[float], m: bpy.types.Material,
          col: bpy.types.Collection, overhang: float = 0.2, ridge_along_x: bool = True) -> bpy.types.Object:
    """Pitched roof (triangular prism). loc = centre of its base. The ridge runs along X by default."""
    w = width / 2 + overhang
    d = depth / 2 + overhang
    x, y, z = loc
    if ridge_along_x:
        v = [(-w, -d, 0), (w, -d, 0), (w, d, 0), (-w, d, 0), (-w, 0, height), (w, 0, height)]
        f = [[0, 1, 5, 4], [2, 3, 4, 5], [0, 4, 3], [1, 2, 5], [0, 3, 2, 1]]
    else:
        v = [(-w, -d, 0), (w, -d, 0), (w, d, 0), (-w, d, 0), (0, -d, height), (0, d, height)]
        f = [[1, 2, 5, 4], [3, 0, 4, 5], [0, 1, 4], [2, 3, 5], [0, 3, 2, 1]]
    ob = mesh_object(name, [(a + x, b + y, c + z) for a, b, c in v], f, m, col)
    sol = ob.modifiers.new("thick", "SOLIDIFY")
    sol.thickness = 0.08
    return ob


def gable_wall(name: str, width: float, height: float, y: float, z: float, m: bpy.types.Material,
               col: bpy.types.Collection, x: float = 0.0) -> bpy.types.Object:
    """Triangle under a gable roof (front or back end of a ridge-along-Y roof), in the XZ plane at depth y."""
    w = width / 2
    v = [(x - w, y, z), (x + w, y, z), (x, y, z + height)]
    ob = mesh_object(name, v, [[0, 1, 2]], m, col)
    ob.modifiers.new("thick", "SOLIDIFY").thickness = 0.12
    return ob


def window(name: str, loc: Sequence[float], col: bpy.types.Collection, w: float = 0.35, h: float = 0.55,
           glow: bpy.types.Material | None = None, frame: bpy.types.Material | None = None, facing: str = "-y") -> None:
    """A window on a wall face: dark frame + pane that glows at night (emission is scaled by render_sprites)."""
    glow = glow or L.mat("glow_window", "#ffcf7a", emit=1.5)
    frame = frame or L.mat("wood_dark")
    x, y, z = loc
    if facing == "-y":
        L.box(name + "_f", (w + 0.1, 0.06, h + 0.1), (x, y - 0.03, z - 0.05), frame, col, bevel=0)
        L.box(name + "_g", (w, 0.07, h), (x, y - 0.05, z), glow, col, bevel=0)
    else:   # -x
        L.box(name + "_f", (0.06, w + 0.1, h + 0.1), (x - 0.03, y, z - 0.05), frame, col, bevel=0)
        L.box(name + "_g", (0.07, w, h), (x - 0.05, y, z), glow, col, bevel=0)


def timber_frame(name: str, width: float, height: float, y: float, z: float, col: bpy.types.Collection,
                 posts: int = 4, m: bpy.types.Material | None = None) -> None:
    """Dark timber beams on a front wall (-Y face): posts, a top and bottom rail and one diagonal per bay."""
    m = m or L.mat("wood_dark")
    for i in range(posts):
        x = -width / 2 + width * i / (posts - 1)
        L.box(f"{name}_post{i}", (0.12, 0.06, height), (x, y - 0.03, z), m, col, bevel=0)
    L.box(f"{name}_top", (width, 0.06, 0.12), (0, y - 0.03, z + height - 0.12), m, col, bevel=0)
    L.box(f"{name}_mid", (width, 0.06, 0.1), (0, y - 0.03, z + height * 0.45), m, col, bevel=0)


def plot(name: str, width: float, depth: float, col: bpy.types.Collection) -> None:
    """Not-yet-built state: a stone foundation, a few timber scaffold poles and a stack of stones and planks."""
    stone, dark, wood = L.mat("stone"), L.mat("stone_dark"), L.mat("wood")
    L.box(name + "_found", (width, depth, 0.3), (0, 0, 0), dark, col)
    for i, (x, y) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        L.box(f"{name}_pole{i}", (0.1, 0.1, 2.2), (x * (width / 2 - 0.2), y * (depth / 2 - 0.2), 0.3), wood, col, bevel=0)
    L.box(name + "_beam0", (width - 0.2, 0.08, 0.08), (0, -(depth / 2 - 0.2), 2.3), wood, col, bevel=0)
    L.box(name + "_beam1", (width - 0.2, 0.08, 0.08), (0, depth / 2 - 0.2, 2.3), wood, col, bevel=0)
    for i in range(3):
        L.box(f"{name}_plank{i}", (1.4, 0.25, 0.06), (width * 0.15, -depth * 0.15, 0.3 + 0.07 * i), wood, col, bevel=0)
    L.rubble(name + "_stones", (-width * 0.2, -depth * 0.1, 0.3), 0.6, 6, stone, col, seed=11)

