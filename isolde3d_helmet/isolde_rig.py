r"""Rig the TRELLIS Isolde mesh on the mannequin skeleton and render guide frames from her real 3D model.

    blender -b -P isolde_rig.py -- <repo> <mesh.blend> <out_dir> [--only front_idle,back_idle]

Writes, per facing x pose (same camera, names and anchors.json as tools/units/guide.py):
  <key>_flat.png   the textured 3D model, lit (the start picture for a light klein paint pass)
  <key>_mask.png   red = body, blue = sword (for check.py)
and isolde_rigged.blend.
"""
import sys, math, json
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector, Matrix, Quaternion

args = sys.argv[sys.argv.index("--") + 1:]
repo, mesh_blend, out = Path(args[0]), args[1], Path(args[2])
only = args[args.index("--only") + 1].split(",") if "--only" in args else None
sys.path.insert(0, str(repo / "tools" / "units"))
import guide as G   # noqa: E402  (camera constants, prop builders, pose math)

out.mkdir(parents=True, exist_ok=True)
unit = json.loads((repo / "tools/units/units/isolde.json").read_text())
bpy.ops.wm.open_mainfile(filepath=mesh_blend)
sc = bpy.context.scene
body = bpy.data.objects["Isolde"]

# ---------------------------------------------------------------- skeleton fitted to her mesh (A-pose)
L = {
    "UpperArm": ((0.17, 0, 1.36), (0.29, 0, 1.14)),
    "LowerArm": ((0.29, 0, 1.14), (0.42, -0.01, 0.98)),
    "Hand": ((0.42, -0.01, 0.98), (0.55, -0.02, 0.91)),
    "UpperLeg": ((0.1, 0, 0.88), (0.13, -0.03, 0.53)),
    "LowerLeg": ((0.13, -0.03, 0.53), (0.19, 0.01, 0.11)),
    "Foot": ((0.19, 0.01, 0.11), (0.2, -0.15, 0.03)),
}
BONES = {
    "Hips": ((0, 0, 0.88), (0, 0, 0.97), None),
    "Spine": ((0, 0, 0.97), (0, 0, 1.08), "Hips"),
    "Chest": ((0, 0, 1.08), (0, 0, 1.2), "Spine"),
    "UpperChest": ((0, 0, 1.2), (0, 0, 1.33), "Chest"),
    "Neck": ((0, 0, 1.33), (0, 0, 1.45), "UpperChest"),
    "Head": ((0, 0, 1.45), (0, 0, 1.72), "Neck"),
}
PARENT = {"UpperArm": "UpperChest", "LowerArm": "UpperArm", "Hand": "LowerArm",
          "UpperLeg": "Hips", "LowerLeg": "UpperLeg", "Foot": "LowerLeg"}
for side, sx in (("Left", 1), ("Right", -1)):
    for k, (h, t) in L.items():
        p = PARENT[k]
        BONES[side + k] = ((sx * h[0], h[1], h[2]), (sx * t[0], t[1], t[2]), p if p in BONES else side + p)

data = bpy.data.armatures.new("rig")
arm = bpy.data.objects.new("rig", data)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, (h, t, parent) in BONES.items():
    b = data.edit_bones.new(name)
    b.head, b.tail = h, t
    if parent:
        b.parent = data.edit_bones[parent]
        if name in ("LeftUpperLeg", "RightUpperLeg", "LeftUpperArm", "RightUpperArm"):
            b.use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")

# ---------------------------------------------------------------- weights: distance to bone segments
V = np.array([v.co[:] for v in body.data.vertices])
names = list(BONES)
D = np.zeros((len(V), len(names)))
for j, n in enumerate(names):
    a, b = np.array(BONES[n][0]), np.array(BONES[n][1])
    ab = b - a
    t = np.clip(((V - a) @ ab) / (ab @ ab), 0, 1)
    D[:, j] = np.linalg.norm(V - (a + t[:, None] * ab), axis=1)
x, y, z = V[:, 0], V[:, 1], V[:, 2]
for j, n in enumerate(names):
    if n.startswith("Left"):
        D[x < -0.02, j] = 9
    if n.startswith("Right"):
        D[x > 0.02, j] = 9
    if "Arm" in n or "Hand" in n:
        D[np.abs(x) < 0.12, j] = 9          # torso never follows the arms
    if "Leg" in n or "Foot" in n:
        D[z > 0.95, j] = 9
W = 1.0 / (D + 0.01) ** 6
top = np.argsort(-W, axis=1)[:, :3]
mask = np.zeros_like(W, bool)
np.put_along_axis(mask, top, True, axis=1)
W = np.where(mask, W, 0)
W /= W.sum(1, keepdims=True)
# front/back tabard panel between the legs hangs from the hips, so leg moves don't tear it
cloth = (np.abs(x) < 0.085) & (z > 0.3) & (z < 0.9) & (np.abs(y) > 0.06)
hips = names.index("Hips")
W[cloth] = 0
W[cloth, hips] = 1
groups = {n: body.vertex_groups.new(name=n) for n in names}
for j, n in enumerate(names):
    idx = np.nonzero(W[:, j] > 1e-3)[0]
    g = groups[n]
    for i in idx:
        g.add([int(i)], float(W[i, j]), "REPLACE")
body.parent = arm
mod = body.modifiers.new("arm", "ARMATURE")
mod.object = arm

# ---------------------------------------------------------------- A-pose -> mannequin arms-down rest
TARGET = {"UpperArm": Vector((0.05, 0, -0.26)), "LowerArm": Vector((0.03, -0.02, -0.23)), "Hand": Vector((0.01, -0.01, -0.12))}
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="POSE")
for side, sx in (("Left", 1), ("Right", -1)):
    for k in ("UpperArm", "LowerArm", "Hand"):
        pb = arm.pose.bones[side + k]
        bpy.context.view_layer.update()
        cur = (pb.tail - pb.head).normalized()
        tgt = TARGET[k].copy(); tgt.x *= sx; tgt.normalize()
        q = cur.rotation_difference(tgt)                       # in armature space
        m = pb.matrix.copy()
        loc = m.to_translation()
        pb.matrix = Matrix.Translation(loc) @ q.to_matrix().to_4x4() @ Matrix.Translation(-loc) @ m
bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode="OBJECT")
bpy.context.view_layer.objects.active = body
bpy.ops.object.modifier_apply(modifier="arm")
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="POSE")
bpy.ops.pose.armature_apply(selected=False)
bpy.ops.object.mode_set(mode="OBJECT")
mod = body.modifiers.new("arm", "ARMATURE")
mod.object = arm

# ---------------------------------------------------------------- sword in the right hand (same build as guide.py)
def steel(name, rgb, metal, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[G.lin(c) for c in rgb], 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    return m
mats = {"blade": steel("blade", (0.86, 0.88, 0.92), 1.0, 0.25), "trim": steel("gold", (0.85, 0.65, 0.25), 1.0, 0.35),
        "leather": steel("leather", (0.32, 0.2, 0.13), 0.0, 0.7)}
hb = arm.data.bones["RightHand"]
h, t = hb.head_local.copy(), hb.tail_local.copy()
d = (t - h).normalized()
sword = []
for nm, builder, col in [
        ("grip", G.beam(t - d * 0.12, t + d * 0.08, 0.035, 0.035), "leather"),
        ("guard", G.beam(t + d * 0.08 + Vector((0.13, 0, 0)), t + d * 0.08 - Vector((0.13, 0, 0)), 0.04, 0.04, Vector((0, 0, 1))), "trim"),
        ("blade", G.beam(t + d * 0.1, t + d * 0.92, 0.065, 0.016), "blade"),
        ("pommel", G.ball(0.03, t - d * 0.14), "trim")]:
    o = G.mesh_obj(nm, builder)
    G.attach(o, arm, "RightHand", col, "prop")
    o.data.materials.append(mats[col])
    sword.append(o)
bpy.ops.wm.save_as_mainfile(filepath=str(out / "isolde_rigged.blend"))

# ---------------------------------------------------------------- render setup (guide.py camera)
RES = G.RES
sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.render.resolution_x, sc.render.resolution_y = RES
sc.render.film_transparent = True
sc.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w"); world.use_nodes = True; sc.world = world
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = (0.8, 0.82, 0.9, 1)
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sc.collection.objects.link(sun)
sun.data.energy = 3.0
sun.rotation_euler = (math.radians(40), math.radians(-25), math.radians(-30))
cam = bpy.data.cameras.new("cam"); ortho = float(unit.get("frame_m", G.ORTHO))
cam.type, cam.ortho_scale = "ORTHO", ortho
co = bpy.data.objects.new("cam", cam); sc.collection.objects.link(co); sc.camera = co
p = math.radians(G.PITCH)
look_at = Vector((0, 0, 0.78))
co.location = look_at + Vector((0, -12 * math.cos(p), 12 * math.sin(p)))
co.rotation_euler = (math.radians(90) - p, 0, 0)

body_mats = [s.material for s in body.material_slots]
red = G.flat_mat("mask_body", (1, 0, 0)); blue = G.flat_mat("mask_prop", (0, 0, 1))
pb = arm.pose.bones
for b in pb:
    b.rotation_mode = "QUATERNION"
from bpy_extras.object_utils import world_to_camera_view


def px(w):
    v = world_to_camera_view(sc, co, w)
    return [round(v.x * RES[0]), round((1 - v.y) * RES[1])]


def set_pose(spec):
    for b in pb:
        b.rotation_quaternion = Quaternion()
    for bone, rots in spec.items():
        rest = pb[bone].bone.matrix_local.to_quaternion()
        q = Quaternion()
        for axis, deg in rots:
            q = Quaternion(G.AXES[axis], math.radians(deg)) @ q
        pb[bone].rotation_quaternion = rest.inverted() @ q @ rest
    bpy.context.view_layer.update()


bpy.context.view_layer.update()
anchors = {"camera": {"pitch": G.PITCH, "ortho_m": ortho, "res": RES, "foot_px": px(Vector((0, 0, 0)))},
           "spell_hand": unit.get("spell_hand", "hand_r"), "look": unit.get("look", ""),
           "back_look": unit.get("back_look", ""), "frames": {}}
for facing, yaw in G.FACINGS.items():
    arm.rotation_euler = (0, 0, math.radians(yaw))
    for pose, spec in unit["poses"].items():
        key = f"{facing}_{pose}"
        set_pose(spec)
        fr = {}
        for k, bn in G.ANCHORS.items():
            b = pb[bn]
            spot = b.tail if k.startswith("hand") else (b.head + b.tail) / 2 if k == "head" else b.head
            fr[k] = px(arm.matrix_world @ spot)
        anchors["frames"][key] = fr
        if only and key not in only:
            continue
        for look in ("flat", "mask"):
            is_mask = look == "mask"
            for i, s in enumerate(body.material_slots):
                s.material = red if is_mask else body_mats[i]
            for o in sword:
                o.material_slots[0].material = blue if is_mask else mats[o["color"]]
            sun.hide_render = is_mask
            bg.inputs[1].default_value = 0.0 if is_mask else 0.9
            sc.render.filter_size = 0.01 if is_mask else 1.5
            sc.render.filepath = str(out / f"{key}_{look}.png")
            bpy.ops.render.render(write_still=True)
        print("frame", key, flush=True)
(out / "anchors.json").write_text(json.dumps(anchors, indent=1))
print("done", out)
