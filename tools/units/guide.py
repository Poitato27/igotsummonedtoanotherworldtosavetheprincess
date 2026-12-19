r"""Render 3D "guide" pictures of a unit from the fight camera, for painting over with klein (tools/units/paint.py).

    blender -b -P tools/units/guide.py -- tools/units/units/court_mage.json OUT_DIR
    (or, with `pip install bpy`:  python tools/units/guide.py -- tools/units/units/court_mage.json OUT_DIR)

The 3D figure is never shown in the game. It is a simple wooden-mannequin body built by this script (no rigging,
no skinning: every part is stuck to one bone), posed by numbers from the unit file. It fixes the pose, the body
shape and the prop in the hand, so the painted frames can't drift (no axe turning into a polearm, no lost book).
Body is chunky on purpose (about 6 heads tall, big hands), so it reads at ~120 px on screen.

For each facing x pose it writes:
  <facing>_<pose>_flat.png    flat, unlit part colours (the main guide picture for klein)
  <facing>_<pose>_shade.png   part colours with soft light and shadow (colour + depth: the best klein start picture)
  <facing>_<pose>_clay.png    grey shaded clay (shape only)
  <facing>_<pose>_mask.png    ID colours: red = body and clothes, green = skin and hair, blue = props
  <facing>_<pose>_normal.png  normals for lighting the painted sprite in Godot (r = right, g = up, b = towards camera)
and anchors.json: pixel spots of head, hands, feet and the spell hand, per frame.

Camera = the fight board camera: 48 degrees down, orthographic, full figure, feet at the same pixel line in
every frame (FOOT_Y), so frames swap in place.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Quaternion, Vector

PITCH = 48.0
FACINGS = {"front": 35.0, "back": 155.0}   # unit yaw; 0 = looks straight at the camera, 180 = back to the camera
RES = (512, 640)
ORTHO = 2.4                                # metres the picture is tall
AXES = {"X": Vector((1, 0, 0)), "Y": Vector((0, 1, 0)), "Z": Vector((0, 0, 1))}

# Mannequin skeleton (metres, Z up, unit looks along -Y, X = unit's left). Godot humanoid bone names.
BONES = {  # name: (head, tail, parent)
    "Hips": ((0, 0, 0.85), (0, 0, 0.95), None),
    "Spine": ((0, 0, 0.95), (0, 0, 1.08), "Hips"),
    "Chest": ((0, 0, 1.08), (0, 0, 1.2), "Spine"),
    "UpperChest": ((0, 0, 1.2), (0, 0, 1.32), "Chest"),
    "Neck": ((0, 0, 1.32), (0, 0, 1.4), "UpperChest"),
    "Head": ((0, 0, 1.4), (0, 0, 1.7), "Neck"),
    "LeftUpperArm": ((0.2, 0, 1.29), (0.25, 0, 1.03), "UpperChest"),
    "LeftLowerArm": ((0.25, 0, 1.03), (0.28, -0.02, 0.8), "LeftUpperArm"),
    "LeftHand": ((0.28, -0.02, 0.8), (0.29, -0.03, 0.68), "LeftLowerArm"),
    "RightUpperArm": ((-0.2, 0, 1.29), (-0.25, 0, 1.03), "UpperChest"),
    "RightLowerArm": ((-0.25, 0, 1.03), (-0.28, -0.02, 0.8), "RightUpperArm"),
    "RightHand": ((-0.28, -0.02, 0.8), (-0.29, -0.03, 0.68), "RightLowerArm"),
    "LeftUpperLeg": ((0.1, 0, 0.85), (0.1, 0, 0.47), "Hips"),
    "LeftLowerLeg": ((0.1, 0, 0.47), (0.1, 0.02, 0.08), "LeftUpperLeg"),
    "LeftFoot": ((0.1, 0.02, 0.08), (0.1, -0.12, 0.03), "LeftLowerLeg"),
    "RightUpperLeg": ((-0.1, 0, 0.85), (-0.1, 0, 0.47), "Hips"),
    "RightLowerLeg": ((-0.1, 0, 0.47), (-0.1, 0.02, 0.08), "RightUpperLeg"),
    "RightFoot": ((-0.1, 0.02, 0.08), (-0.1, -0.12, 0.03), "RightLowerLeg"),
}
MASK = {"body": (1, 0, 0), "skin": (0, 1, 0), "prop": (0, 0, 1)}
ANCHORS = {"head": "Head", "hand_l": "LeftHand", "hand_r": "RightHand", "foot_l": "LeftFoot", "foot_r": "RightFoot"}


def cli() -> tuple[Path, Path]:
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    return Path(a[0]), Path(a[1])


# ---------------------------------------------------------------- building the mannequin

def make_armature() -> bpy.types.Object:
    data = bpy.data.armatures.new("rig")
    arm = bpy.data.objects.new("rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (h, t, parent) in BONES.items():
        b = data.edit_bones.new(name)
        b.head, b.tail = h, t
        if parent:
            b.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def mesh_obj(name: str, build) -> bpy.types.Object:
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    build(bm)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def cone(r1: float, r2: float, a: Vector, b: Vector, segs: int = 24):
    """Truncated cone from point a (radius r1) to point b (radius r2)."""
    def build(bm):
        d = b - a
        bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r1, radius2=r2, depth=d.length)
        rot = d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot, verts=bm.verts)
    return build


def ball(r: float, c: Vector, scale=(1, 1, 1)):
    def build(bm):
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=r)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*scale, 1)), verts=bm.verts)
    return build


def box(size, c: Vector, rot=Matrix()):
    def build(bm):
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(c) @ rot.to_4x4() @ Matrix.Diagonal((*size, 1)), verts=bm.verts)
    return build


def attach(o: bpy.types.Object, arm: bpy.types.Object, bone: str, color: str, mask: str) -> None:
    b = arm.data.bones[bone]
    o.parent = arm
    o.parent_type = "BONE"
    o.parent_bone = bone
    o.matrix_parent_inverse = (arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
    o["color"] = color
    o["mask"] = mask


def beam(a: Vector, b: Vector, width: float, thick: float, flat_axis: Vector = Vector((1, 0, 0))):
    """Flat box from a to b (a blade): `width` across, `thick` deep. flat_axis = which way the wide side faces."""
    def build(bm):
        d = b - a
        bmesh.ops.create_cube(bm, size=1)
        z = d.normalized()
        x = (flat_axis - z * flat_axis.dot(z))
        x = x.normalized() if x.length > 1e-4 else z.orthogonal().normalized()
        y = z.cross(x)
        rot = Matrix((x, y, z)).transposed().to_4x4()
        bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot @ Matrix.Diagonal((width, thick, d.length, 1)),
                            verts=bm.verts)
    return build


def V(*a) -> Vector:
    return Vector(a)


def build_body(arm, unit: dict) -> list[bpy.types.Object]:
    parts = []

    def add(name, builder, bone, color, mask="body"):
        o = mesh_obj(name, builder)
        attach(o, arm, bone, color, mask)
        parts.append(o)

    B = {k: (V(*h), V(*t)) for k, (h, t, _) in BONES.items()}
    knight = unit.get("outfit") == "knight"
    cloth = "armor" if knight else "robe"          # torso and arms
    legs, feet = ("armor", "armor") if knight else ("under", "boots")
    hands = "leather" if knight else "skin"
    # head, neck, hair
    add("head", ball(0.14, V(0, -0.01, 1.54), (0.95, 1, 1.08)), "Head", "skin", "skin")
    add("neck", cone(0.055, 0.05, V(0, 0, 1.3), V(0, 0, 1.42)), "Neck", "skin", "skin")
    add("hair_top", ball(0.152, V(0, 0.015, 1.57), (1, 1, 1.02)), "Head", "hair", "skin")
    if unit.get("hair") == "long":
        add("hair_long", box((0.26, 0.08, 0.34), V(0, 0.1, 1.36)), "Head", "hair", "skin")
    elif unit.get("hair") == "ponytail":
        add("ponytail", cone(0.05, 0.03, V(0, 0.16, 1.45), V(0, 0.2, 1.18), 12), "Head", "hair", "skin")
    if unit.get("helmet"):   # covers the whole back of the head, so back views read as a helmet, not hair
        add("helmet", ball(0.168, V(0, 0.012, 1.58), (1.02, 1.08, 0.9)), "Head", "helmet", "body")
        add("helmet_neck", cone(0.15, 0.12, V(0, 0.05, 1.5), V(0, 0.08, 1.4), 24), "Head", "helmet", "body")
        add("visor_rim", cone(0.165, 0.165, V(0, 0, 1.58), V(0, 0, 1.6), 24), "Head", "trim", "body")
    # torso
    add("chest", cone(0.15, 0.18, V(0, 0, 1.02), V(0, 0, 1.32)), "Chest", cloth)
    add("shoulders", ball(0.2, V(0, 0, 1.27), (1.1, 0.65, 0.35)), "UpperChest", cloth)
    if knight:
        for x in (0.2, -0.2):
            add(f"pauldron{x}", ball(0.1, V(x, 0, 1.3), (1.1, 1.1, 0.8)), "UpperChest", "armor")
        add("tabard_chest", box((0.22, 0.02, 0.3), V(0, -0.17, 1.13)), "Chest", "tabard")
    add("belt", cone(0.165, 0.165, V(0, 0, 0.92), V(0, 0, 0.98)), "Hips", "trim")
    # arms
    for s, x in (("Left", 1), ("Right", -1)):
        h, t = B[f"{s}UpperArm"]
        add(f"{s}_upper", cone(0.065, 0.06, h, t), f"{s}UpperArm", cloth)
        h, t = B[f"{s}LowerArm"]
        if unit.get("outfit") == "robe":
            add(f"{s}_sleeve", cone(0.06, 0.11, h, t), f"{s}LowerArm", "robe")
            add(f"{s}_cuff", cone(0.112, 0.112, t + (h - t) * 0.08, t), f"{s}LowerArm", "trim")
        else:
            add(f"{s}_lower", cone(0.058, 0.06 if knight else 0.048, h, t), f"{s}LowerArm", cloth)
        h, t = B[f"{s}Hand"]
        add(f"{s}_hand", ball(0.06, (h + t) / 2, (0.8, 0.6, 1.2)), f"{s}Hand", hands, "skin")
    # legs and boots
    for s in ("Left", "Right"):
        h, t = B[f"{s}UpperLeg"]
        add(f"{s}_thigh", cone(0.085, 0.07, h, t), f"{s}UpperLeg", legs)
        h, t = B[f"{s}LowerLeg"]
        add(f"{s}_shin", cone(0.07, 0.065 if knight else 0.06, h, t), f"{s}LowerLeg", feet)
        if knight:
            add(f"{s}_knee", ball(0.075, h), f"{s}LowerLeg", "armor")
        h, t = B[f"{s}Foot"]
        add(f"{s}_foot", ball(0.06, (h + t) / 2 + V(0, 0, -0.01), (0.9, 1.6, 0.6)), f"{s}Foot", feet)
    if unit.get("outfit") == "robe":
        add("skirt", cone(0.17, 0.36, V(0, 0, 0.95), V(0, 0, 0.06), 32), "Hips", "robe")
        add("hem", cone(0.362, 0.362, V(0, 0, 0.1), V(0, 0, 0.06), 32), "Hips", "trim")
        add("front_panel", box((0.14, 0.02, 0.82), V(0, -0.27, 0.5), Matrix.Rotation(math.radians(-14), 3, "X")), "Hips", "under")
    if knight:
        add("faulds", cone(0.17, 0.22, V(0, 0, 0.95), V(0, 0, 0.74), 24), "Hips", "armor")
        tilt = Matrix.Rotation(math.radians(-6), 3, "X")
        add("tabard_front", box((0.24, 0.02, 0.62), V(0, -0.2, 0.62), tilt), "Hips", "tabard")
        add("tabard_back", box((0.26, 0.02, 0.62), V(0, 0.2, 0.62), tilt.transposed()), "Hips", "tabard")
        add("tabard_trim", box((0.25, 0.022, 0.04), V(0, -0.215, 0.33), tilt), "Hips", "trim")
    parts += build_props(arm, unit)
    return parts


def build_props(arm, unit: dict) -> list[bpy.types.Object]:
    """The hand-held props from the unit file (also used on top of a full 3D model, see fit.py)."""
    parts = []

    def add(name, builder, bone, color, mask="prop"):
        o = mesh_obj(name, builder)
        attach(o, arm, bone, color, mask)
        parts.append(o)

    # bone spots from the real armature (a fitted model's arms may differ from the mannequin's)
    B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
    for bone, prop in unit.get("props", {}).items():
        h, t = B[bone]
        c = (h + t) / 2
        if prop == "book":
            add("book", box((0.2, 0.06, 0.26), c + V(0, -0.05, 0.02)), bone, "book", "prop")
            add("pages", box((0.18, 0.062, 0.24), c + V(0, -0.05, 0.02) + V(0, 0, 0)), bone, "trim", "prop")
        elif prop == "staff":
            add("staff", cone(0.022, 0.018, c + V(0, 0, -0.75), c + V(0, 0, 0.9)), bone, "book", "prop")
            add("staff_top", ball(0.06, c + V(0, 0, 0.95)), bone, "trim", "prop")
        elif prop == "sword":
            add("blade", box((0.06, 0.015, 0.8), c + V(0, -0.02, 0.5)), bone, "trim", "prop")
            add("guard", box((0.22, 0.04, 0.04), c + V(0, -0.02, 0.08)), bone, "book", "prop")
        elif prop == "longsword":
            # held in the fist: the blade carries on from the hand along the hand's direction
            d = (t - h).normalized()
            add("grip", beam(t - d * 0.12, t + d * 0.08, 0.035, 0.035), bone, "leather", "prop")
            add("guard", beam(t + d * 0.08 + V(0.13, 0, 0), t + d * 0.08 - V(0.13, 0, 0), 0.04, 0.04, V(0, 0, 1)), bone, "trim", "prop")
            # wide enough to read as a blade at 120 px (0.065 painted as a thin grey stick), with a point
            add("blade", beam(t + d * 0.1, t + d * 0.86, 0.095, 0.02), bone, "blade", "prop")
            add("tip", cone(0.05, 0.004, t + d * 0.86, t + d * 0.98, 4), bone, "blade", "prop")
            add("pommel", ball(0.03, t - d * 0.14), bone, "trim", "prop")
        elif prop == "axe":
            # one-handed war axe: haft along the hand's direction, a broad head at the far end
            d = (t - h).normalized()
            add("haft", beam(t - d * 0.1, t + d * 0.62, 0.035, 0.035), bone, "bow", "prop")
            add("axe_head", beam(t + d * 0.42 + V(0.1, 0, 0), t + d * 0.62 + V(0.1, 0, 0), 0.22, 0.02), bone, "blade", "prop")
        elif prop == "maul":
            # big two-handed hammer: long haft, heavy block head
            d = (t - h).normalized()
            add("haft", beam(t - d * 0.35, t + d * 0.8, 0.045, 0.045), bone, "bow", "prop")
            add("maul_head", beam(t + d * 0.7, t + d * 0.98, 0.32, 0.2, V(1, 0, 0)), bone, "blade", "prop")
        elif prop == "dagger":
            d = (t - h).normalized()
            add("dgrip", beam(t - d * 0.06, t + d * 0.05, 0.03, 0.03), bone, "leather", "prop")
            add("dguard", beam(t + d * 0.05 + V(0.06, 0, 0), t + d * 0.05 - V(0.06, 0, 0), 0.025, 0.025, V(0, 0, 1)), bone, "trim", "prop")
            add("dblade", beam(t + d * 0.06, t + d * 0.38, 0.045, 0.012), bone, "blade", "prop")
        elif prop == "greatsword":
            # longsword 1.3x: long, wide blade (Sera's flame sword: give "blade" a fire colour in the unit file)
            d = (t - h).normalized()
            add("grip", beam(t - d * 0.16, t + d * 0.1, 0.04, 0.04), bone, "leather", "prop")
            add("guard", beam(t + d * 0.1 + V(0.17, 0, 0), t + d * 0.1 - V(0.17, 0, 0), 0.05, 0.05, V(0, 0, 1)), bone, "trim", "prop")
            add("blade", beam(t + d * 0.12, t + d * 1.2, 0.11, 0.02), bone, "blade", "prop")
            add("pommel", ball(0.035, t - d * 0.18), bone, "trim", "prop")
        elif prop == "flamesword":
            # sword-length blade wrapped in flame tongues (a plain long red blade painted as a flat plank)
            d = (t - h).normalized()
            add("grip", beam(t - d * 0.14, t + d * 0.08, 0.038, 0.038), bone, "leather", "prop")
            add("guard", beam(t + d * 0.08 + V(0.15, 0, 0), t + d * 0.08 - V(0.15, 0, 0), 0.045, 0.045, V(0, 0, 1)), bone, "trim", "prop")
            add("blade", beam(t + d * 0.1, t + d * 0.86, 0.09, 0.02), bone, "blade", "prop")
            add("tip", cone(0.045, 0.004, t + d * 0.86, t + d * 0.98, 4), bone, "blade", "prop")
            for i, k in enumerate((0.25, 0.42, 0.58, 0.74)):
                for sgn in (1, -1):
                    b0 = t + d * k + V(0.05 * sgn, 0, 0)
                    add(f"fl{i}{sgn}", cone(0.035, 0.003, b0, b0 + d * 0.12 + V(0.09 * sgn, 0, 0.02), 8), bone, "flame", "prop")
            add("pommel", ball(0.03, t - d * 0.16), bone, "trim", "prop")
        elif prop == "rock":
            # a big throwing rock held in the fist
            d = (t - h).normalized()
            # lumpy, not a smooth ball (a smooth one paints as a pan): a few squashed blobs stuck together
            add("rock", ball(0.15, t + d * 0.12, (1.15, 0.85, 0.8)), bone, "blade", "prop")
            add("rock2", ball(0.1, t + d * 0.18 + V(0.08, 0, 0.06), (1.0, 0.8, 1.1)), bone, "blade", "prop")
            add("rock3", ball(0.09, t + d * 0.06 + V(-0.07, 0, -0.05), (0.9, 1.1, 0.8)), bone, "blade", "prop")
        elif prop == "hammer":
            # one-handed war hammer: short haft, small square head
            d = (t - h).normalized()
            add("haft", beam(t - d * 0.1, t + d * 0.55, 0.035, 0.035), bone, "bow", "prop")
            add("hammer_head", beam(t + d * 0.48, t + d * 0.62, 0.2, 0.12, V(1, 0, 0)), bone, "blade", "prop")
        elif prop == "tower_shield":
            # tall rectangle on the forearm, from the knee to the shoulder
            add("tshield", box((0.06, 0.48, 0.95), c + V(0.1, 0, -0.1)), bone, "book", "prop")
            add("tshield_rim", box((0.065, 0.5, 0.05), c + V(0.1, 0, 0.37)), bone, "trim", "prop")
        elif prop == "bow":
            # held in the fist, limbs across the hand's direction (vertical when the arm points forward),
            # tips bent back towards the archer, string between the tips
            d = (t - h).normalized()
            side = V(0, 1, 0)                       # at rest: front-back; arm raised forward -> up-down
            back = -d                               # towards the archer
            g = t
            pts = [g + side * (0.62 * k) + back * (0.16 * k * k) for k in (-1, -0.66, -0.33, 0, 0.33, 0.66, 1)]
            for i in range(len(pts) - 1):
                add(f"bow{i}", beam(pts[i], pts[i + 1], 0.035, 0.035), bone, "bow", "prop")
            add("string", beam(pts[0], pts[-1], 0.008, 0.008), bone, "trim", "prop")
        elif prop == "crossbow":
            # compact crossbow: short stock along the hand's direction, a curved steel bow across its front end
            # (tips swept back), the drawn string as a V back to the nut. Kept small: a long stock reads as a pickaxe.
            d = (t - h).normalized()
            across = V(1, 0, 0)
            add("stock", beam(t - d * 0.08, t + d * 0.42, 0.055, 0.06), bone, "bow", "prop")
            f = t + d * 0.38
            pts = [f + across * (0.27 * k) - d * (0.09 * k * k) for k in (-1, -0.5, 0, 0.5, 1)]
            for i in range(len(pts) - 1):
                add(f"prod{i}", beam(pts[i], pts[i + 1], 0.03, 0.03), bone, "blade", "prop")
            nut = t + d * 0.14
            add("xstring_l", beam(pts[0], nut, 0.008, 0.008), bone, "leather", "prop")
            add("xstring_r", beam(pts[-1], nut, 0.008, 0.008), bone, "leather", "prop")
        elif prop == "staff_up":
            # plain long staff with an iron head, held across the hand like the torch staff (upright when the
            # forearm points forward)
            fwd = V(0, -1, 0)
            add("staff", cone(0.024, 0.02, t - fwd * 0.6, t + fwd * 0.85), bone, "book", "prop")
            add("staff_head", ball(0.06, t + fwd * 0.9, (1, 1.4, 1)), bone, "blade", "prop")
        elif prop == "torch_staff":
            # long wooden staff with a burning head. Built across the hand (along -Y at rest), so it stands upright
            # whenever the forearm points forward and the flame stays on top; pose the forearm, not the upper arm.
            fwd = V(0, -1, 0)
            g = t + fwd * 0.0
            add("staff", cone(0.024, 0.02, g - fwd * 0.6, g + fwd * 0.8), bone, "bow", "prop")
            add("torch_head", cone(0.05, 0.055, g + fwd * 0.78, g + fwd * 0.9), bone, "leather", "prop")
            # flame = a few pointed tongues (a round ball paints as a dull orange knob)
            base = g + fwd * 0.92
            for i, (dx, dz, ln, r) in enumerate(((0, 0, 0.3, 0.075), (0.06, 0.03, 0.2, 0.05), (-0.06, -0.02, 0.22, 0.05), (0.02, -0.06, 0.18, 0.045))):
                add(f"flame{i}", cone(r, 0.004, base + V(dx, 0, dz), base + V(dx * 1.6, 0, dz * 1.6) + fwd * ln, 12), bone, "flame", "prop")
            add("flame_core", cone(0.045, 0.004, base, base + fwd * 0.16, 12), bone, "flame_core", "prop")
        elif prop == "shield":
            add("shield", cone(0.3, 0.3, c + V(0.06, 0, 0), c + V(0.1, 0, 0), 32), bone, "book", "prop")
    return parts


# ---------------------------------------------------------------- materials

def new_mat(name: str) -> bpy.types.Material:
    m = bpy.data.materials.new(name)
    if bpy.app.version < (5, 0, 0):
        m.use_nodes = True
    return m


def lin(c: float) -> float:
    """sRGB 0..1 (how colours are written in the unit file) -> linear (what Blender wants)."""
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def flat_mat(name: str, rgb) -> bpy.types.Material:
    m = new_mat(name)
    rgb = [lin(c) for c in rgb]
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs[0].default_value = (*rgb, 1)
    nt.links.new(em.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return m


def normal_mat() -> bpy.types.Material:
    m = new_mat("normal")
    nt = m.node_tree
    nt.nodes.clear()
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    tr = nt.nodes.new("ShaderNodeVectorTransform")
    tr.vector_type, tr.convert_from, tr.convert_to = "NORMAL", "WORLD", "CAMERA"
    mad = nt.nodes.new("ShaderNodeVectorMath")
    mad.operation = "MULTIPLY_ADD"
    mad.inputs[1].default_value = (0.5, 0.5, -0.5)   # Blender camera space looks down -Z: flip so b = towards camera
    mad.inputs[2].default_value = (0.5, 0.5, 0.5)
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(geo.outputs["Normal"], tr.inputs[0])
    nt.links.new(tr.outputs[0], mad.inputs[0])
    nt.links.new(mad.outputs[0], em.inputs[0])
    nt.links.new(em.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return m


def lit_mat(name: str, rgb) -> bpy.types.Material:
    """Part colour with real light and shadow (the 'shade' guide: colour + depth cues)."""
    m = new_mat(name)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[lin(c) for c in rgb], 1)
    b.inputs["Roughness"].default_value = 0.75
    return m


def clay_mat() -> bpy.types.Material:
    m = new_mat("clay")
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.65, 0.63, 0.6, 1)
    b.inputs["Roughness"].default_value = 0.85
    return m


# ---------------------------------------------------------------- render

def main() -> None:
    unit_file, out = cli()
    unit = json.loads(unit_file.read_text())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm = make_armature()
    render_all(unit, arm, build_body(arm, unit), out)


def render_all(unit: dict, arm, parts: list, out: Path) -> None:
    """Render every facing x pose x look. A part may carry its own materials in o["mats"] (dict look -> material
    name, used by fit.py for a textured model); otherwise its colour/mask names pick flat colours."""
    out.mkdir(parents=True, exist_ok=True)
    sc = bpy.context.scene
    for o in parts:
        if not o.data.materials:
            o.data.materials.append(None)

    colors = {k: flat_mat("flat_" + k, v) for k, v in unit["colors"].items()}
    masks = {k: flat_mat("mask_" + k, v) for k, v in MASK.items()}
    clay, nrm = clay_mat(), normal_mat()
    shaded = {k: lit_mat("shade_" + k, v) for k, v in unit["colors"].items()}

    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.render.resolution_x, sc.render.resolution_y = RES
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    if bpy.app.version < (5, 0, 0):
        world.use_nodes = True
    sc.world = world
    bg = world.node_tree.nodes["Background"]
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(40), math.radians(-25), math.radians(-30))
    sc.collection.objects.link(sun)
    cam = bpy.data.cameras.new("cam")
    ortho = float(unit.get("frame_m", ORTHO))   # bigger for units with long weapons
    cam.type, cam.ortho_scale = "ORTHO", ortho
    co = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    p = math.radians(PITCH)
    look_at = V(0, 0, 0.78)
    co.location = look_at + V(0, -12 * math.cos(p), 12 * math.sin(p))
    co.rotation_euler = (math.radians(90) - p, 0, 0)

    pb = arm.pose.bones
    for b in pb:
        b.rotation_mode = "QUATERNION"
    arm.rotation_mode = "XYZ"

    from bpy_extras.object_utils import world_to_camera_view

    def px(w: Vector) -> list[int]:
        v = world_to_camera_view(sc, co, w)
        return [round(v.x * RES[0]), round((1 - v.y) * RES[1])]

    def set_pose(spec: dict) -> None:
        for b in pb:
            b.rotation_quaternion = Quaternion()
        for bone, rots in spec.items():
            rest = pb[bone].bone.matrix_local.to_quaternion()
            q = Quaternion()
            for axis, deg in rots:
                q = Quaternion(AXES[axis], math.radians(deg)) @ q
            pb[bone].rotation_quaternion = rest.inverted() @ q @ rest
        bpy.context.view_layer.update()

    bpy.context.view_layer.update()   # camera matrix must be current before projecting the foot spot
    anchors = {"camera": {"pitch": PITCH, "ortho_m": ortho, "res": RES, "foot_px": px(V(0, 0, 0))},
               "spell_hand": unit.get("spell_hand", "hand_r"), "look": unit.get("look", ""), "back_look": unit.get("back_look", ""),
               "pronoun": unit.get("pronoun", "she"), "has_prop": bool(unit.get("props")), "frames": {}}
    for facing, yaw in FACINGS.items():
        arm.rotation_euler = (0, 0, math.radians(yaw))
        for pose, spec in unit["poses"].items():
            set_pose(spec)
            key = f"{facing}_{pose}"
            fr = {}
            for k, bn in ANCHORS.items():
                b = pb[bn]
                spot = b.tail if k.startswith("hand") else (b.head + b.tail) / 2 if k == "head" else b.head
                fr[k] = px(arm.matrix_world @ spot)
            anchors["frames"][key] = fr
            for look in ("flat", "shade", "clay", "mask", "normal"):
                lit = look in ("clay", "shade")
                for o in parts:
                    own = o.get("mats")
                    if own and look in own:
                        for slot in o.material_slots:
                            slot.material = bpy.data.materials[own[look]]
                        continue
                    o.material_slots[0].material = (colors[o["color"]] if look == "flat" else masks[o["mask"]] if look == "mask"
                                                    else clay if look == "clay" else shaded[o["color"]] if look == "shade" else nrm)
                sc.cycles.samples = 24 if lit else 1
                sc.cycles.use_denoising = lit
                sc.render.filter_size = 1.5 if look != "mask" else 0.01
                sun.hide_render = not lit
                bg.inputs[1].default_value = 0.6 if look == "shade" else 0.4 if lit else 0.0
                sc.render.filepath = str(out / f"{key}_{look}.png")
                bpy.ops.render.render(write_still=True)
            print("guide", key, flush=True)
    (out / "anchors.json").write_text(json.dumps(anchors, indent=1))
    print("done:", out)


if __name__ == "__main__":
    main()
