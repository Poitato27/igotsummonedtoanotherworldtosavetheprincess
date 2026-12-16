"""Unit 3D model, steps 4 to 6 of docs/pipelines/unit-models.md, fully scripted:
TRELLIS.2 mesh -> scaled and grounded -> decimated to budget -> Godot humanoid rig -> 7 animations -> .glb

  blender -b --factory-startup -P tools/blender/build/unit_model_build.py -- --glb TEMPLATE.glb --id knight_commander
        [--kind unit|romance] [--height 1.75] [--out DIR] [--preview DIR]

This is a first pass that proves the flow end to end, not a hand-finished model:
- Skin weights are computed from distance to the bone segments (robust on TRELLIS meshes, where Blender's
  heat weighting often fails). Expect stretching at the armpits and on long skirts and capes.
- The texture is TRELLIS.2's, which has some light baked in (the spec asks for none). A flat repaint is a later step.
- Bones are placed by body proportions, not by looking at the mesh. Fine for standing poses with arms down.
Facing: the TRELLIS mesh arrives facing -Y in Blender (checked on knight_commander), which is what the spec wants.
"""
from __future__ import annotations

import argparse
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--glb", required=True)
ap.add_argument("--id", required=True)
ap.add_argument("--kind", default="unit", choices=["unit", "romance"])
ap.add_argument("--height", type=float, default=0.0, help="metres; default 1.75 romance, 1.72 unit")
ap.add_argument("--out", default=r"E:\AI\out\princess\units3d")
ap.add_argument("--preview", default="", help="folder for a 4-frame preview render")
o = ap.parse_args(argv)

BUDGET = {"unit": (10000, 1024), "romance": (15000, 2048)}
TRIS, TEX = BUDGET[o.kind]
H = o.height or (1.75 if o.kind == "romance" else 1.72)
FPS = 30

# ---------------------------------------------------------------- import, ground, scale, decimate
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=o.glb)
meshes = [ob for ob in bpy.data.objects if ob.type == "MESH"]
for ob in list(bpy.data.objects):
    if ob.type != "MESH":
        bpy.data.objects.remove(ob)
bpy.ops.object.select_all(action="DESELECT")
for ob in meshes:
    ob.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = o.id
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

vs = [v.co.copy() for v in body.data.vertices]
zmin = min(v.z for v in vs)
zmax = max(v.z for v in vs)
s = H / (zmax - zmin)
feet = [v for v in vs if v.z < zmin + (zmax - zmin) * 0.06]
cx = (min(v.x for v in feet) + max(v.x for v in feet)) / 2
cy = (min(v.y for v in feet) + max(v.y for v in feet)) / 2
body.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-cx, -cy, -zmin)))
body.data.update()

tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
if tris > TRIS:
    dec = body.modifiers.new("decimate", "DECIMATE")
    dec.ratio = (TRIS * 0.97) / tris
    bpy.ops.object.modifier_apply(modifier=dec.name)
# One material, base colour only (spec: 1 texture; normal map optional). TRELLIS also writes metallic-roughness
# and normal maps; dropping them keeps the .glb small and the look flat for the game's toon shader.
for m in bpy.data.materials:
    if not m.use_nodes:
        continue
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        continue
    for inp in bsdf.inputs:
        if inp.name != "Base Color":
            for lk in list(inp.links):
                m.node_tree.links.remove(lk)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.9
used = {n.image for m in bpy.data.materials if m.use_nodes for n in m.node_tree.nodes
        if n.type == "TEX_IMAGE" and n.image and any(lk.to_node.type == "BSDF_PRINCIPLED" for lk in n.outputs[0].links)}
for img in list(bpy.data.images):
    if img not in used:
        bpy.data.images.remove(img)
    elif img.size[0] > TEX:
        img.scale(TEX, TEX)
for p in body.data.polygons:
    p.use_smooth = True

# ---------------------------------------------------------------- rig (Godot humanoid names)
# (head, tail) as fractions of H; x is the character's left (+X, she faces -Y).
L = {
    "Root": ((0, 0, 0), (0, 0, 0.08)),
    "Hips": ((0, 0, 0.50), (0, 0, 0.57)),
    "Spine": ((0, 0, 0.57), (0, 0, 0.64)),
    "Chest": ((0, 0, 0.64), (0, 0, 0.71)),
    "UpperChest": ((0, 0, 0.71), (0, 0, 0.80)),
    "Neck": ((0, 0, 0.80), (0, 0, 0.86)),
    "Head": ((0, 0, 0.86), (0, 0, 1.0)),
}
for side, sx in (("Left", 1), ("Right", -1)):
    L[f"{side}Shoulder"] = ((sx * 0.02, 0, 0.79), (sx * 0.10, 0, 0.79))
    L[f"{side}UpperArm"] = ((sx * 0.10, 0, 0.79), (sx * 0.15, 0, 0.62))
    L[f"{side}LowerArm"] = ((sx * 0.15, 0, 0.62), (sx * 0.17, -0.01, 0.47))
    L[f"{side}Hand"] = ((sx * 0.17, -0.01, 0.47), (sx * 0.18, -0.02, 0.41))
    L[f"{side}UpperLeg"] = ((sx * 0.055, 0, 0.50), (sx * 0.06, 0, 0.27))
    L[f"{side}LowerLeg"] = ((sx * 0.06, 0, 0.27), (sx * 0.06, 0.01, 0.045))
    L[f"{side}Foot"] = ((sx * 0.06, 0.01, 0.045), (sx * 0.06, -0.05, 0.012))
    L[f"{side}Toes"] = ((sx * 0.06, -0.05, 0.012), (sx * 0.06, -0.08, 0.012))
PARENT = {"Hips": "Root", "Spine": "Hips", "Chest": "Spine", "UpperChest": "Chest", "Neck": "UpperChest", "Head": "Neck"}
for side in ("Left", "Right"):
    PARENT.update({f"{side}Shoulder": "UpperChest", f"{side}UpperArm": f"{side}Shoulder", f"{side}LowerArm": f"{side}UpperArm",
                   f"{side}Hand": f"{side}LowerArm", f"{side}UpperLeg": "Hips", f"{side}LowerLeg": f"{side}UpperLeg",
                   f"{side}Foot": f"{side}LowerLeg", f"{side}Toes": f"{side}Foot"})
CONNECT = {"Spine", "Chest", "UpperChest", "Neck", "Head", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm",
           "LeftHand", "RightHand", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot", "LeftToes", "RightToes"}

arm_data = bpy.data.armatures.new("Armature")
rig = bpy.data.objects.new("Armature", arm_data)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name, (h, t) in L.items():
    b = arm_data.edit_bones.new(name)
    b.head = Vector(h) * H
    b.tail = Vector(t) * H
    b.roll = 0
for name, par in PARENT.items():
    eb = arm_data.edit_bones[name]
    eb.parent = arm_data.edit_bones[par]
    eb.use_connect = name in CONNECT
bpy.ops.object.mode_set(mode="OBJECT")

# ---------------------------------------------------------------- skin weights: 2 nearest bone segments, 1/d^2
SKIN = [n for n in L if n != "Root"]
segs = {n: (Vector(L[n][0]) * H, Vector(L[n][1]) * H) for n in SKIN}


def seg_dist(p: Vector, a: Vector, b: Vector) -> float:
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


groups = {n: body.vertex_groups.new(name=n) for n in SKIN}
for v in body.data.vertices:
    p = v.co
    d = sorted((seg_dist(p, a, b), n) for n, (a, b) in segs.items())
    # keep limbs apart: a vertex near the body centre line never goes to an arm
    near = [(dd, n) for dd, n in d if not (("Arm" in n or "Hand" in n) and abs(p.x) < 0.07 * H)][:2]
    w = [1.0 / max(dd, 0.005) ** 2 for dd, _ in near]
    tot = sum(w)
    for (dd, n), wi in zip(near, w):
        groups[n].add([v.index], wi / tot, "REPLACE")
body.parent = rig
mod = body.modifiers.new("Armature", "ARMATURE")
mod.object = rig

# ---------------------------------------------------------------- animations
R = math.radians


def act(name: str, frames: int, keys: list[tuple[int, dict[str, tuple[float, float, float]], float]], loop: bool) -> None:
    """keys: (frame, {bone: (rx, ry, rz) degrees in bone space}, hips z offset in metres)."""
    a = bpy.data.actions.new(name)
    a.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = a
    bones = sorted({b for _, pose, _ in keys for b in pose} | {"Hips"})
    for pb in rig.pose.bones:
        pb.rotation_mode = "XYZ"
    for f, pose, dz in keys:
        for bn in bones:
            pb = rig.pose.bones[bn]
            rx, ry, rz = pose.get(bn, (0, 0, 0))
            pb.rotation_euler = (R(rx), R(ry), R(rz))
            pb.keyframe_insert("rotation_euler", frame=f)
        rig.pose.bones["Hips"].location = (0, dz, 0)   # bone Y = world up for Hips
        rig.pose.bones["Hips"].keyframe_insert("location", frame=f)
    a.frame_range = (0, frames)
    a.use_frame_range = True
    a.use_cyclic = loop
    rig.animation_data.action = None


arms_down = {"LeftUpperArm": (0, 0, 0), "RightUpperArm": (0, 0, 0)}
act("idle", 90, [(0, {"Chest": (0, 0, 0), "Head": (0, 0, 0)}, 0.0),
                 (45, {"Chest": (3, 0, 0), "Head": (-2, 0, 2)}, -0.008),
                 (90, {"Chest": (0, 0, 0), "Head": (0, 0, 0)}, 0.0)], True)
step = {"LeftUpperLeg": (-25, 0, 0), "RightUpperLeg": (25, 0, 0), "RightLowerLeg": (30, 0, 0),
        "LeftUpperArm": (20, 0, 0), "RightUpperArm": (-20, 0, 0)}
mirror = {k.replace("Left", "#").replace("Right", "Left").replace("#", "Right"): v for k, v in step.items()}
act("walk", 30, [(0, step, 0.0), (8, {}, 0.02), (15, mirror, 0.0), (23, {}, 0.02), (30, step, 0.0)], True)
act("attack", 24, [(0, {}, 0.0),
                   (8, {"RightUpperArm": (-110, 0, -20), "RightLowerArm": (-40, 0, 0), "Chest": (0, 15, 0)}, 0.0),
                   (12, {"RightUpperArm": (40, 0, 0), "RightLowerArm": (-10, 0, 0), "Chest": (8, -20, 0)}, -0.02),
                   (24, {}, 0.0)], False)
act("cast", 30, [(0, {}, 0.0),
                 (10, {"LeftUpperArm": (-70, 0, 20), "RightUpperArm": (-70, 0, -20), "Head": (-10, 0, 0)}, 0.0),
                 (15, {"LeftUpperArm": (-95, 0, 30), "RightUpperArm": (-95, 0, -30), "Chest": (-6, 0, 0)}, 0.01),
                 (30, {}, 0.0)], False)
act("hit", 9, [(0, {}, 0.0), (3, {"Chest": (-12, 0, 0), "Head": (-10, 0, 0)}, -0.01), (9, {}, 0.0)], False)
act("die", 36, [(0, {}, 0.0), (10, {"Root": (-20, 0, 0), "Chest": (-15, 0, 0), "LeftLowerLeg": (30, 0, 0), "RightLowerLeg": (30, 0, 0)}, -0.05),
                (24, {"Root": (-80, 0, 0), "Chest": (-10, 0, 0), "LeftUpperArm": (-30, 0, 30), "RightUpperArm": (-30, 0, -30)}, -0.05),
                (36, {"Root": (-88, 0, 0), "LeftUpperArm": (-40, 0, 40), "RightUpperArm": (-40, 0, -40)}, -0.05)], False)
act("victory", 60, [(0, {"RightUpperArm": (-160, 0, -10)}, 0.0), (15, {"RightUpperArm": (-170, 0, -15), "Head": (-8, 0, 0)}, 0.04),
                    (30, {"RightUpperArm": (-160, 0, -10)}, 0.0), (45, {"RightUpperArm": (-170, 0, -15)}, 0.04),
                    (60, {"RightUpperArm": (-160, 0, -10)}, 0.0)], True)
# die: Root's bone space has Y = world up; a negative X rotation tips the body backward (+Y), away from the camera.

# ---------------------------------------------------------------- export
os.makedirs(os.path.join(o.out, o.id), exist_ok=True)
dst = os.path.join(o.out, o.id, f"{o.id}.glb")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_animation_mode="ACTIONS", export_yup=True,
                          export_apply=False, export_skins=True, export_image_format="JPEG", export_jpeg_quality=90, export_all_influences=False, export_force_sampling=True)
blend = os.path.join(o.out, o.id, f"{o.id}.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend)
print("exported", dst, "tris", sum(len(p.vertices) - 2 for p in body.data.polygons))

# ---------------------------------------------------------------- preview: idle, attack hit, cast, die end
if o.preview:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 384, 512
    sc.render.film_transparent = True
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[1].default_value = 2.5
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = H * 1.35
    cam.rotation_euler = (R(80), 0, R(-25))
    cam.location = Vector((0, 0, H * 0.5)) + cam.rotation_euler.to_matrix() @ Vector((0, 0, 10))
    sc.camera = cam
    os.makedirs(o.preview, exist_ok=True)
    for an, fr in (("idle", 0), ("walk", 0), ("attack", 8), ("attack", 12), ("cast", 15), ("victory", 15), ("die", 36)):
        rig.animation_data.action = bpy.data.actions[an]
        sc.frame_set(fr)
        sc.render.filepath = os.path.join(o.preview, f"{o.id}_{an}_{fr}.png")
        bpy.ops.render.render(write_still=True)




