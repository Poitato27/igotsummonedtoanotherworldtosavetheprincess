"""Renders every state of a building .blend from the fixed game camera to transparent PNG sprites.

  blender -b --factory-startup -P tools/blender/render_sprites.py -- --blend tools/blender/models/archer_tower.blend
          --name archer_tower [--light day,night] [--engine eevee|cycles] [--ppm 96] [--out DIR] [--no-lines]

Writes <paths.out>/blender/<name>/<name>_<state>_<light>.png and <name>.sprite.json:
  {"px_per_m", "elevation", "azimuth", "size": [w, h], "anchor": [x, y], "states": {...}}
Every state of one model gets the same canvas and the same anchor (the pixel under the model's origin, i.e. the
centre of its footprint on the ground), so the game swaps states without the sprite jumping. The camera is the
same for every model in the game (ELEVATION, AZIMUTH, PX_PER_M below), so all sprites share one scale.

Next step: tools/art/paintover.py on each PNG (low denoise) to bring it into the anime house style, then
tools/art/promote.py into art/structures/. Or promote the raw render when the cel look is enough.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))

# The game camera. Change only for every model at once (and re-render all of them).
ELEVATION = 35.0     # degrees above the ground plane
AZIMUTH = 0.0        # degrees round Z; 0 = looking from -Y towards +Y (the front of every model faces -Y)
PX_PER_M = 96        # pixels per metre at the art's 2x size (2560x1600); one 2 m hex = 192 px

LIGHTS = {
    # key sun (rotation degrees, colour, strength), world colour and strength
    "day": {"sun": ((50, 0, -35), "#fff1dc", 3.5), "fill": ((60, 0, 150), "#bcd2ff", 0.8), "world": ("#c9d6e8", 0.6), "emit": 0.3, "tint": "#ffffff"},
    "night": {"sun": ((40, 0, 30), "#9fb4ff", 2.2), "fill": ((65, 0, -150), "#ffb066", 0.8), "world": ("#26304d", 0.5), "emit": 1.0, "tint": "#7f8fc8"},
}


def args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--blend", required=True)
    ap.add_argument("--name", required=True)
    ap.add_argument("--light", default="day,night")
    ap.add_argument("--engine", default="eevee", choices=["eevee", "cycles"])
    ap.add_argument("--samples", type=int, default=32)
    ap.add_argument("--ppm", type=float, default=PX_PER_M)
    ap.add_argument("--margin", type=float, default=0.25, help="metres of empty canvas round the model")
    ap.add_argument("--out")
    ap.add_argument("--no-lines", action="store_true", help="no Freestyle outline")
    ap.add_argument("--states", help="comma list; default every state_* collection")
    return ap.parse_args(argv)


def srgb(hexstr: str) -> tuple[float, float, float]:
    h = hexstr.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)  # type: ignore[return-value]


_MEMBERS: dict[str, list[str]] = {}


def members(c: bpy.types.Collection) -> list[str]:
    """Object names in a collection, read once before the first render. Iterating Collection.all_objects again
    after a Freestyle render crashes Blender 4.5 (EXCEPTION_ACCESS_VIOLATION in rna_ViewLayer_objects_get)."""
    if c.name not in _MEMBERS:
        _MEMBERS[c.name] = [ob.name for ob in list(c.all_objects) if ob is not None]
    return _MEMBERS[c.name]


def _hide(c: bpy.types.Collection, hidden: bool) -> None:
    c.hide_render = hidden
    for name in members(c):
        ob = bpy.data.objects.get(name)
        if ob is not None:
            ob.hide_render = hidden


def set_visible(states: list[bpy.types.Collection], show: bpy.types.Collection | None) -> None:
    """Shows one state (or, with None, every state in `states`); every other state_* collection is hidden."""
    for c in [c for c in bpy.data.collections if c.name.startswith("state_")]:
        if c not in states:
            _hide(c, True)
    for c in states:
        _hide(c, not (c == show if show is not None else True))
    tpl = bpy.data.collections.get("template")
    if tpl:
        _hide(tpl, True)


def visible_corners() -> list[Vector]:
    dg = bpy.context.evaluated_depsgraph_get()
    pts: list[Vector] = []
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH" or ob.hide_render:
            continue
        ev = ob.evaluated_get(dg)
        pts += [ev.matrix_world @ Vector(c) for c in ev.bound_box]
    return pts


def setup_engine(o: argparse.Namespace) -> None:
    sc = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    if o.engine == "cycles":
        sc.render.engine = "CYCLES"
        sc.cycles.samples = o.samples
        sc.cycles.device = "GPU" if os.environ.get("SPRITES_GPU", "1") == "1" else "CPU"
    else:
        sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
        try:
            sc.eevee.taa_render_samples = o.samples
        except AttributeError:
            pass
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"   # flat colours stay as painted (no filmic desaturation)
    sc.render.use_freestyle = not o.no_lines
    if not o.no_lines:
        sc.render.line_thickness_mode = "ABSOLUTE"
        sc.render.line_thickness = max(1.0, o.ppm / 64)
        vl = sc.view_layers[0]
        vl.use_freestyle = True
        ls = vl.freestyle_settings.linesets[0] if vl.freestyle_settings.linesets else vl.freestyle_settings.linesets.new("lines")
        ls.select_by_visibility = True
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = True
        if ls.linestyle is None:
            ls.linestyle = bpy.data.linestyles.new("outline")
        ls.linestyle.color = srgb("#2a2018")
        ls.linestyle.thickness = 1.0


def setup_light(kind: str) -> None:
    for ob in [x for x in bpy.data.objects if x.type == "LIGHT"]:
        bpy.data.objects.remove(ob)
    cfg = LIGHTS[kind]
    for key in ("sun", "fill"):
        rot, colour, strength = cfg[key]
        ld = bpy.data.lights.new(key, "SUN")
        ld.energy = strength
        ld.color = srgb(colour)
        ld.angle = math.radians(8)
        ob = bpy.data.objects.new(key, ld)
        bpy.context.scene.collection.objects.link(ob)
        ob.rotation_euler = Euler([math.radians(a) for a in rot])
    w = bpy.context.scene.world or bpy.data.worlds.new("world")
    bpy.context.scene.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*srgb(cfg["world"][0]), 1)
    bg.inputs["Strength"].default_value = cfg["world"][1]
    # Glow materials (emission only) are brighter at night: torches and windows read as lit.
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        nodes = m.node_tree.nodes
        if "tint" in nodes:   # cel-shaded castlelib material (EEVEE)
            nodes["tint"].outputs[0].default_value = (*srgb(cfg["tint"]), 1)
        if any(n.type == "BSDF_DIFFUSE" for n in nodes):
            continue
        for n in nodes:
            if n.type == "EMISSION":
                if "base_strength" not in m:
                    m["base_strength"] = n.inputs["Strength"].default_value
                n.inputs["Strength"].default_value = float(m["base_strength"]) * cfg["emit"]


def main() -> None:
    o = args()
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(o.blend))
    sc = bpy.context.scene
    states = sorted((c for c in bpy.data.collections if c.name.startswith("state_")), key=lambda c: c.name)
    if o.states:
        want = {"state_" + s for s in o.states.split(",")}
        states = [c for c in states if c.name in want]
    if not states:
        raise SystemExit("no state_* collections in the .blend (see tools/blender/lib/castlelib.py)")
    for ob in [x for x in bpy.data.objects if x.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    cam_data = bpy.data.cameras.new("game_camera")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("game_camera", cam_data)
    sc.collection.objects.link(cam)
    sc.camera = cam
    rot = Euler((math.radians(90 - ELEVATION), 0, math.radians(AZIMUTH)))
    cam.rotation_euler = rot
    back = rot.to_matrix() @ Vector((0, 0, 1))
    cam.location = back * 100
    bpy.context.view_layer.update()

    # One canvas for all states: the union of their bounds in camera space.
    set_visible(states, None)
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    local = [inv @ p for p in visible_corners()]
    lo_x = min(p.x for p in local) - o.margin
    hi_x = max(p.x for p in local) + o.margin
    lo_y = min(p.y for p in local) - o.margin
    hi_y = max(p.y for p in local) + o.margin
    w_m, h_m = hi_x - lo_x, hi_y - lo_y
    cx, cy = (lo_x + hi_x) / 2, (lo_y + hi_y) / 2
    cam.location = cam.location + rot.to_matrix() @ Vector((cx, cy, 0))
    cam_data.ortho_scale = max(w_m, h_m)
    cam_data.clip_end = 1000
    W = int(math.ceil(w_m * o.ppm / 2) * 2)
    H = int(math.ceil(h_m * o.ppm / 2) * 2)
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.resolution_percentage = 100
    origin = inv @ Vector((0, 0, 0))
    anchor = [round((origin.x - lo_x) * o.ppm, 1), round((hi_y - origin.y) * o.ppm, 1)]

    setup_engine(o)
    from common.config import out_dir
    from common.provenance import git_commit, record, sha256
    dest = out_dir("blender", o.name) if not o.out else os.path.abspath(o.out)
    os.makedirs(dest, exist_ok=True)
    meta = {"name": o.name, "px_per_m": o.ppm, "elevation": ELEVATION, "azimuth": AZIMUTH, "size": [W, H], "anchor": anchor,
            "states": {}}
    files = []
    for light in o.light.split(","):
        setup_light(light)
        for c in states:
            set_visible(states, c)
            s = c.name[len("state_"):]
            path = os.path.join(str(dest), f"{o.name}_{s}_{light}.png")
            sc.render.filepath = path
            bpy.ops.render.render(write_still=True)
            meta["states"].setdefault(s, {})[light] = os.path.basename(path)
            files.append(path)
            print("rendered", path, flush=True)
    meta_path = os.path.join(str(dest), f"{o.name}.sprite.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=1)
    from pathlib import Path
    record({"tool": "render_sprites.py", "name": o.name, "blend": os.path.abspath(o.blend), "blend_sha256": sha256(Path(o.blend)),
            "engine": sc.render.engine, "blender": bpy.app.version_string, "camera": {"elevation": ELEVATION, "azimuth": AZIMUTH,
            "px_per_m": o.ppm}, "lights": o.light, "repo_commit_at_render": git_commit()}, [Path(p) for p in files])
    print(f"{len(files)} sprites, {W}x{H}, anchor {anchor} -> {meta_path}")


main()
