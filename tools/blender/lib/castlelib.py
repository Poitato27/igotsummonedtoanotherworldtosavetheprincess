"""Helpers for the Blender build scripts of castle buildings, towers, walls and props.

A build script (tools/blender/build/<name>_build.py) imports this, builds the model in code, puts every
look of it in its own collection `state_<name>` (e.g. state_lv1, state_lv2, state_damaged) and saves a .blend.
render_sprites.py then renders every state from the one fixed game camera to a transparent PNG.

Conventions (the contract with the game, see docs/pipelines/concept-to-blender.md):
- Units are metres. +Z up. The object's footprint is centred on the origin; the ground is z = 0.
- One board hex is HEX metres across flats. A tower stands on one hex; the gate spans GATE_HEXES.
- Palette: PALETTE below. Colours are sRGB hex; materials are cel shaded in EEVEE and plain in Cycles.
- Collections: state_* (rendered, one at a time), template (TRELLIS.2 reference, never rendered),
  shared (rendered with every state, e.g. a base plinth).

Works with Blender 4.2 LTS and newer (tested headless on 5.x).
"""
from __future__ import annotations

import math
from typing import Iterable, Sequence

import bpy
from mathutils import Vector

HEX = 2.0              # metres across flats of one board hex
GATE_HEXES = 3

PALETTE: dict[str, str] = {
    "stone": "#b9ae9c",        # warm limestone
    "stone_dark": "#7d7468",
    "mortar": "#5c554c",
    "wood": "#7a5233",
    "wood_dark": "#4e3420",
    "roof_red": "#a8473a",     # royal roofs
    "roof_slate": "#4f5a6b",
    "iron": "#3d4048",
    "gold": "#d9a640",         # trim only, never large areas
    "banner_blue": "#2f4f9e",  # the crown's colour
    "banner_red": "#9e2f36",
    "glow_fire": "#ffb347",    # torches, braziers, windows at night
    "moss": "#6b7a4a",
}


def srgb(hexstr: str) -> tuple[float, float, float, float]:
    h = hexstr.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return (lin[0], lin[1], lin[2], 1.0)


_mats: dict[str, "bpy.types.Material"] = {}


# ---------------------------------------------------------------- scene and collections

def reset() -> None:
    """Empty scene. Call it before creating any material."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def collection(name: str, parent: bpy.types.Collection | None = None) -> bpy.types.Collection:
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(col)
    return col


def state(name: str) -> bpy.types.Collection:
    """The collection for one rendered look of the model: state_<name>."""
    return collection(f"state_{name}")


def link(ob: bpy.types.Object, col: bpy.types.Collection) -> bpy.types.Object:
    for c in list(ob.users_collection):
        c.objects.unlink(ob)
    col.objects.link(ob)
    return ob


def copy_into(objs: Iterable[bpy.types.Object], col: bpy.types.Collection, suffix: str) -> list[bpy.types.Object]:
    """Duplicates objects (sharing mesh data) into another state, e.g. to start state_damaged from state_lv1."""
    out = []
    for ob in objs:
        dup = ob.copy()
        dup.name = ob.name.split(".")[0] + "_" + suffix
        col.objects.link(dup)
        out.append(dup)
    return out


# ---------------------------------------------------------------- materials


def mat(key: str, color: str | None = None, emit: float = 0.0, rough: float = 0.85, metal: float = 0.0) -> bpy.types.Material:
    """Cel-shaded material: 2-tone toon ramp in EEVEE (Shader to RGB), Principled BSDF in Cycles.

    key is a PALETTE name or any name with an explicit color. emit > 0 makes it glow (fire, windows)."""
    name = f"m_{key}"
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    col = srgb(color or PALETTE[key])
    out_e = nt.nodes.new("ShaderNodeOutputMaterial")
    out_e.target = "EEVEE"
    out_c = nt.nodes.new("ShaderNodeOutputMaterial")
    out_c.target = "CYCLES"
    if emit > 0:
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs["Color"].default_value = col
        em.inputs["Strength"].default_value = emit
        nt.links.new(em.outputs[0], out_e.inputs["Surface"])
        nt.links.new(em.outputs[0], out_c.inputs["Surface"])
    else:
        # EEVEE: diffuse -> Shader to RGB -> constant ramp (shade / lit) x base colour -> emission
        dif = nt.nodes.new("ShaderNodeBsdfDiffuse")
        s2r = nt.nodes.new("ShaderNodeShaderToRGB")
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.interpolation = "CONSTANT"
        ramp.color_ramp.elements[0].position = 0.0
        ramp.color_ramp.elements[0].color = (0.55, 0.52, 0.62, 1)   # cool shadow tint
        ramp.color_ramp.elements[1].position = 0.32
        ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[6].default_value = col
        # "tint": the light's colour for the cel look (render_sprites.py sets it per light: white by day, moon blue at night)
        tint = nt.nodes.new("ShaderNodeRGB")
        tint.name = "tint"
        tint.outputs[0].default_value = (1, 1, 1, 1)
        mix2 = nt.nodes.new("ShaderNodeMix")
        mix2.data_type = "RGBA"
        mix2.blend_type = "MULTIPLY"
        mix2.inputs["Factor"].default_value = 1.0
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(dif.outputs[0], s2r.inputs[0])
        nt.links.new(s2r.outputs["Color"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], mix2.inputs[6])
        nt.links.new(tint.outputs[0], mix2.inputs[7])
        nt.links.new(mix2.outputs[2], em.inputs["Color"])
        nt.links.new(em.outputs[0], out_e.inputs["Surface"])
        # Cycles: plain Principled
        p = nt.nodes.new("ShaderNodeBsdfPrincipled")
        p.inputs["Base Color"].default_value = col
        p.inputs["Roughness"].default_value = rough
        p.inputs["Metallic"].default_value = metal
        nt.links.new(p.outputs[0], out_c.inputs["Surface"])
    m.diffuse_color = col
    _mats[name] = m
    return m


def paint(ob: bpy.types.Object, m: bpy.types.Material) -> bpy.types.Object:
    ob.data.materials.clear()
    ob.data.materials.append(m)
    return ob


# ---------------------------------------------------------------- primitives

def _finish(ob: bpy.types.Object, name: str, col: bpy.types.Collection | None, m: bpy.types.Material | None,
            bevel: float) -> bpy.types.Object:
    ob.name = name
    if m is not None:
        paint(ob, m)
    if bevel > 0:
        b = ob.modifiers.new("bevel", "BEVEL")
        b.width = bevel
        b.segments = 1
        b.limit_method = "ANGLE"
    if col is not None:
        link(ob, col)
    return ob


def box(name: str, size: Sequence[float], loc: Sequence[float] = (0, 0, 0), m: bpy.types.Material | None = None,
        col: bpy.types.Collection | None = None, bevel: float = 0.03, rot_z: float = 0.0) -> bpy.types.Object:
    """Box of size (x, y, z) whose BOTTOM centre is at loc."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(loc[0], loc[1], loc[2] + size[2] / 2), rotation=(0, 0, rot_z))
    ob = bpy.context.object
    ob.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(scale=True)
    return _finish(ob, name, col, m, bevel)


def cylinder(name: str, radius: float, height: float, loc: Sequence[float] = (0, 0, 0), m: bpy.types.Material | None = None,
             col: bpy.types.Collection | None = None, sides: int = 16, bevel: float = 0.02) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=height, location=(loc[0], loc[1], loc[2] + height / 2))
    return _finish(bpy.context.object, name, col, m, bevel)


def cone(name: str, r1: float, r2: float, height: float, loc: Sequence[float] = (0, 0, 0), m: bpy.types.Material | None = None,
         col: bpy.types.Collection | None = None, sides: int = 16) -> bpy.types.Object:
    """Cone or frustum (roof); bottom at loc."""
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2, depth=height, location=(loc[0], loc[1], loc[2] + height / 2))
    return _finish(bpy.context.object, name, col, m, 0)


def crenellations(name: str, radius: float, z: float, count: int, merlon: Sequence[float], m: bpy.types.Material,
                  col: bpy.types.Collection, skip: Iterable[int] = ()) -> list[bpy.types.Object]:
    """Merlons round a circle (round tower top). merlon = (width, depth, height). skip: indices left out (damage)."""
    out = []
    skipped = set(skip)
    for i in range(count):
        if i in skipped:
            continue
        a = 2 * math.pi * i / count
        out.append(box(f"{name}_{i}", merlon, (radius * math.cos(a), radius * math.sin(a), z), m, col, rot_z=a))
    return out


def wall_merlons(name: str, length: float, y: float, z: float, merlon: Sequence[float], gap: float, m: bpy.types.Material,
                 col: bpy.types.Collection, skip: Iterable[int] = ()) -> list[bpy.types.Object]:
    """Merlons along a straight wall top, centred on x = 0, at depth y."""
    out = []
    step = merlon[0] + gap
    n = int((length + gap) // step)
    x0 = -(n * step - gap) / 2 + merlon[0] / 2
    skipped = set(skip)
    for i in range(n):
        if i not in skipped:
            out.append(box(f"{name}_{i}", merlon, (x0 + i * step, y, z), m, col))
    return out


def banner(name: str, width: float, height: float, loc: Sequence[float], color: str, col: bpy.types.Collection,
           torn: bool = False) -> bpy.types.Object:
    """A hanging cloth banner (a thin plane, pointed or torn at the bottom) facing -Y."""
    w, h = width / 2, height
    verts = [(-w, 0, 0), (w, 0, 0), (w, 0, -h), (0, 0, -h * (0.75 if not torn else 0.45)), (-w, 0, -h * (1.0 if not torn else 0.6))]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], [list(range(5))])
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    ob.location = Vector(loc)
    sol = ob.modifiers.new("thick", "SOLIDIFY")
    sol.thickness = 0.03
    paint(ob, mat("banner_" + color.strip("#"), color if color.startswith("#") else PALETTE[color]))
    return ob


def rubble(name: str, center: Sequence[float], radius: float, count: int, m: bpy.types.Material, col: bpy.types.Collection,
           seed: int = 1) -> list[bpy.types.Object]:
    """Loose stones round a point (deterministic for a seed)."""
    import random
    r = random.Random(seed)
    out = []
    for i in range(count):
        a = r.uniform(0, 2 * math.pi)
        d = r.uniform(0.2, 1.0) * radius
        s = r.uniform(0.15, 0.4)
        ob = box(f"{name}_{i}", (s, s * r.uniform(0.7, 1.3), s * 0.6), (center[0] + d * math.cos(a), center[1] + d * math.sin(a), 0),
                 m, col, bevel=0.02, rot_z=r.uniform(0, math.pi))
        ob.rotation_euler.x = r.uniform(-0.3, 0.3)
        out.append(ob)
    return out


# ---------------------------------------------------------------- template and save

def import_template(path: str, height: float | None = None) -> None:
    """Imports a TRELLIS.2 GLB into a hidden, never-rendered 'template' collection, standing on the ground,
    centred, scaled to `height` metres when given. Build the clean model beside it."""
    col = collection("template")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before]
    for o in objs:
        link(o, col)
    meshes = [o for o in objs if o.type == "MESH"]
    if not meshes:
        return
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    s = height / (hi.z - lo.z) if height else 1.0
    roots = [o for o in objs if o.parent is None]
    for o in roots:
        o.location = (o.location - Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))) * s
        o.scale = o.scale * s
    col.hide_render = True
    for o in objs:
        o.display_type = "WIRE"
        o.hide_render = True


def save(path: str) -> None:
    import os
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(path))
    print("saved", path)
