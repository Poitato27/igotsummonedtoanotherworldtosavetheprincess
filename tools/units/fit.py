r"""Put a full 3D model of a unit (made with TRELLIS.2 from one A-pose picture) on the guide skeleton, then render
the same guide pictures as guide.py, so the painter starts from the real character instead of a mannequin.

    blender -b -P tools/units/fit.py -- UNIT.json MODEL.glb FRONT.png BACK.png OUT_DIR [--check]
    (or, with `pip install bpy`:  python tools/units/fit.py -- ...)

UNIT.json   the unit file (poses, props, colours for the props, look text). Same file guide.py reads.
MODEL.glb   the 3D model: one standing figure in an A-pose, empty hands, any size. Only its SHAPE is used.
            (TRELLIS.2's own texture step needs nvdiffrast, which is research-only, so we never use its textures.)
FRONT.png   the A-pose picture the model was made from (front view, cut out, transparent background).
BACK.png    the same character painted from behind, same A-pose, cut out. Its colours go on the back half.
--check     only write OUT_DIR/fit_check.png (model + skeleton from the front) to see if the bones sit right.

What it does, step by step:
 1. Loads the model, keeps the biggest piece, stands it on the ground facing -Y, scales it to the unit's height.
 2. Finds where the arms point (A-pose) and builds the guide skeleton with its arms bent the same way.
 3. Binds the model to the skeleton with Blender's automatic weights (falls back to a remeshed helper if the
    model has holes, which TRELLIS meshes often do).
 4. Colours the model by projecting FRONT.png from the front and BACK.png from behind.
 5. Swings the arms down to the mannequin's rest pose and makes that the new rest, so the pose numbers in the
    unit file mean exactly the same as for guide.py.
 6. Adds the props (sword...) from the unit file in the hands and renders every facing x pose with guide.py.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guide  # noqa: E402

ARM_BONES = ("UpperArm", "LowerArm", "Hand")
MAX_FACES = 40000
MIN_ARM_DEG = 25     # an A-pose arm with the hands clear of the body is 30-60 deg from straight down


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    check = "--check" in a
    a = [x for x in a if not x.startswith("--")]
    return Path(a[0]), Path(a[1]), Path(a[2]), Path(a[3]), Path(a[4]), check


# ---------------------------------------------------------------- 1. load and place the model

def load_model(path: Path, height: float, yaw: float) -> bpy.types.Object:
    before = set(bpy.data.objects)
    if path.suffix.lower() in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=str(path))
    elif path.suffix.lower() == ".obj":
        bpy.ops.wm.obj_import(filepath=str(path))
    else:
        raise SystemExit(f"unknown model type: {path}")
    meshes = [o for o in set(bpy.data.objects) - before if o.type == "MESH"]
    for o in set(bpy.data.objects) - before:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = o.data
    me.materials.clear()
    # keep only the biggest connected piece (drops floating crumbs) and weld split seams
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.verts.ensure_lookup_table()
    seen, islands = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, isl = [v], []
        seen.add(v.index)
        while stack:
            x = stack.pop()
            isl.append(x)
            for e in x.link_edges:
                y = e.other_vert(x)
                if y.index not in seen:
                    seen.add(y.index)
                    stack.append(y)
        islands.append(isl)
    islands.sort(key=len, reverse=True)
    small = [v for isl in islands[1:] if len(isl) < 0.02 * len(islands[0]) for v in isl]
    bmesh.ops.delete(bm, geom=small, context="VERTS")
    # stand it up: feet on z=0, centred, facing -Y, scaled to the unit height
    rot = Quaternion((0, 0, 1), math.radians(yaw))
    for v in bm.verts:
        v.co = rot @ v.co
    lo = Vector([min(v.co[i] for v in bm.verts) for i in range(3)])
    hi = Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
    s = height / (hi.z - lo.z)
    mid = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    for v in bm.verts:
        v.co = (v.co - mid) * s
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    o.name = "model"
    if len(me.polygons) > MAX_FACES:   # TRELLIS gives ~200k faces; ~40k is plenty at fight size and binds fast
        d = o.modifiers.new("decimate", "DECIMATE")
        d.ratio = MAX_FACES / len(me.polygons)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="decimate")
    return o


# ---------------------------------------------------------------- 2. skeleton in the model's A-pose

def find_arm(o, side: int) -> tuple[Vector, float]:
    """Direction and length from the shoulder to the far end of one arm (side +1 = unit's left = +X)."""
    sh = Vector(guide.BONES["LeftUpperArm" if side > 0 else "RightUpperArm"][0])
    best, far = None, 0.0
    min_out = math.tan(math.radians(MIN_ARM_DEG))
    for v in o.data.vertices:
        c = v.co
        out, down = c.x * side - abs(sh.x), sh.z - c.z
        # a long cloak or sleeve hem hangs almost straight down and reaches further than the hand: skip it
        if down > 0 and out < down * min_out:
            continue
        if c.x * side > abs(sh.x) + 0.06 and 0.45 < c.z < sh.z + 0.05:
            d = (c - sh).length
            if d > far:
                best, far = c.copy(), d
    if best is None:
        raise SystemExit("could not find the arms: is the model in an A-pose, facing -Y?")
    return (best - sh).normalized(), far


def make_fitted_armature(arm_dirs: dict) -> bpy.types.Object:
    """guide.py's skeleton, but each arm chain laid straight along the model's arm."""
    arm = guide.make_armature()
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    for s in ("Left", "Right"):
        d, reach = arm_dirs[s]
        lens = [eb[s + b].length for b in ARM_BONES]
        k = reach / sum(lens)          # stretch the chain to the model's arm (fingertips = end of the Hand bone)
        p = eb[s + "UpperArm"].head.copy()
        for b, ln in zip(ARM_BONES, lens):
            e = eb[s + b]
            e.head = p
            p = p + d * ln * k
            e.tail = p
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


# ---------------------------------------------------------------- 3. bind

def bind(o, arm) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    if all_groups_filled(o):
        return
    print("automatic weights failed on the model; using a remeshed helper", flush=True)
    for g in list(o.vertex_groups):
        o.vertex_groups.remove(g)
    helper = o.copy()
    helper.data = o.data.copy()
    helper.modifiers.clear()
    bpy.context.scene.collection.objects.link(helper)
    rm = helper.modifiers.new("remesh", "REMESH")
    rm.mode, rm.voxel_size = "VOXEL", 0.012
    bpy.context.view_layer.objects.active = helper
    bpy.ops.object.modifier_apply(modifier="remesh")
    bpy.ops.object.select_all(action="DESELECT")
    helper.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    for g in helper.vertex_groups:
        o.vertex_groups.new(name=g.name)
    dt = o.modifiers.new("weights", "DATA_TRANSFER")
    dt.object = helper
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_move_to_index(modifier="weights", index=0)
    bpy.ops.object.modifier_apply(modifier="weights")
    bpy.data.objects.remove(helper)


def hem_off_arms(o, arm) -> None:
    """Nothing below the fingertips (in the A-pose) is part of an arm: a long cloak or skirt hanging beside the
    hands otherwise gets arm weights and flies out like a wing when the arm lifts. Its arm weight goes to the hips."""
    low = min(arm.data.bones[s + "Hand"].tail_local.z for s in ("Left", "Right")) - 0.03
    arm_ids = {g.index for g in o.vertex_groups if any(g.name.endswith(b) for b in ARM_BONES)}
    hips = o.vertex_groups["Hips"]
    moved = 0
    for v in o.data.vertices:
        if v.co.z >= low:
            continue
        w = sum(g.weight for g in v.groups if g.group in arm_ids)
        if w <= 0:
            continue
        for gi in arm_ids:
            o.vertex_groups[gi].remove([v.index])
        hips.add([v.index], w, "ADD")
        moved += 1
    print(f"hem: {moved} vertices below the hands moved from the arms to the hips", flush=True)


def all_groups_filled(o) -> bool:
    used = set()
    for v in o.data.vertices:
        for g in v.groups:
            if g.weight > 0.01:
                used.add(g.group)
    names = {o.vertex_groups[i].name for i in used}
    return all(n in names for n in ("Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot"))


# ---------------------------------------------------------------- 4. colour by projecting the two pictures

def alpha_box(img) -> tuple[float, float, float, float]:
    """Bounding box of the opaque figure in a picture, in 0..1 (x0, y0 from bottom, x1, y1)."""
    w, h = img.size
    px = img.pixels[:]
    xs, ys = [], []
    for y in range(0, h, 2):
        row = y * w * 4
        for x in range(0, w, 2):
            if px[row + x * 4 + 3] > 0.5:
                xs.append(x)
                ys.append(y)
    return min(xs) / w, min(ys) / h, (max(xs) + 1) / w, (max(ys) + 1) / h


def bleed(img, path: Path, steps: int = 16) -> None:
    """Spread the figure's colours a few pixels out past its edge (alpha kept), so surfaces that land right on
    the outline (tops of head and shoulders) pick up the figure's colour, not the dark cut-out fringe."""
    import numpy as np
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    a = a.reshape(h, w, 4)
    rgb, ok = a[..., :3].copy(), a[..., 3] > 0.9
    rgb[~ok] = 0
    for _ in range(steps):
        s = np.zeros_like(rgb)
        n = np.zeros(ok.shape, dtype=np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            s += np.roll(np.roll(rgb * ok[..., None], dy, 0), dx, 1)
            n += np.roll(np.roll(ok, dy, 0), dx, 1)
        grow = (~ok) & (n > 0)
        rgb[grow] = s[grow] / n[grow][:, None]
        ok = ok | grow
    a[..., :3] = rgb
    img.pixels.foreach_set(a.ravel())
    # save and point at the saved file: Cycles reads the picture from disk, not from the edited buffer
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    img.reload()
    img.alpha_mode = "CHANNEL_PACKED"   # keep the bled colours where alpha is 0 (straight alpha turns them black)


def project_colours(o, front: Path, back: Path, work: Path) -> dict:
    me = o.data
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
    imgs = {}
    for key, path, mirror in (("front", front, False), ("back", back, True)):
        img = bpy.data.images.load(str(path))
        x0, y0, x1, y1 = alpha_box(img)
        work.mkdir(parents=True, exist_ok=True)
        bleed(img, work / f"{key}_bled.png")
        uv = me.uv_layers.new(name=key)
        for loop in me.loops:
            c = me.vertices[loop.vertex_index].co
            u = (c.x - lo.x) / (hi.x - lo.x)
            if mirror:                       # seen from behind, the unit's left is on the picture's left
                u = 1 - u
            v = (c.z - lo.z) / (hi.z - lo.z)
            uv.data[loop.index].uv = (x0 + u * (x1 - x0), y0 + v * (y1 - y0))
        imgs[key] = img
    # how much of the front picture each corner uses: 1 facing the front (-Y), 0 facing the back
    wt = me.color_attributes.new("front_w", "FLOAT_COLOR", "CORNER")
    # the head is round, so its sides catch the face from the front picture and it shows up on back views;
    # in the head band, the half behind the head's middle takes the back picture only
    head_z = lo.z + (hi.z - lo.z) * 0.86
    head = [v.co for v in me.vertices if v.co.z > head_z]
    mid_y = sum(c.y for c in head) / len(head) if head else 0.0
    depth = (max(c.y for c in head) - min(c.y for c in head)) if head else 1.0
    for loop in me.loops:
        vx = me.vertices[loop.vertex_index]
        n = vx.normal
        f = min(1.0, max(0.0, 0.5 - n.y * 2.5))
        if vx.co.z > head_z and depth > 0:
            f *= min(1.0, max(0.0, (mid_y - vx.co.y) / (0.2 * depth) + 0.5))
        wt.data[loop.index].color = (f, f, f, 1)
    return {"flat": tex_mat("fit_flat", imgs, lit=False).name, "shade": tex_mat("fit_shade", imgs, lit=True).name}


def tex_mat(name: str, imgs: dict, lit: bool) -> bpy.types.Material:
    m = guide.new_mat(name)
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    cols, alphas = {}, {}
    for key, img in imgs.items():
        uv = nt.nodes.new("ShaderNodeUVMap")
        uv.uv_map = key
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        t.interpolation = "Closest" if not lit else "Linear"
        nt.links.new(uv.outputs[0], t.inputs[0])
        cols[key], alphas[key] = t.outputs[0], t.outputs[1]
    # front share = w*a_front / (w*a_front + (1-w)*a_back): where one picture has no figure (its edge), use the other
    w = nt.nodes.new("ShaderNodeVertexColor")
    w.layer_name = "front_w"

    def op(kind, a, b):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = kind
        for i, x in enumerate((a, b)):
            if isinstance(x, float):
                n.inputs[i].default_value = x
            else:
                nt.links.new(x, n.inputs[i])
        return n.outputs[0]
    wf = op("MULTIPLY", w.outputs[0], alphas["front"])
    wb = op("MULTIPLY", op("SUBTRACT", 1.0, w.outputs[0]), alphas["back"])
    share = op("DIVIDE", wf, op("ADD", op("ADD", wf, wb), 1e-4))
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(share, mix.inputs[0])
    nt.links.new(cols["back"], mix.inputs[6])
    nt.links.new(cols["front"], mix.inputs[7])
    if lit:
        b = nt.nodes.new("ShaderNodeBsdfPrincipled")
        b.inputs["Roughness"].default_value = 0.75
        nt.links.new(mix.outputs[2], b.inputs["Base Color"])
        nt.links.new(b.outputs[0], out.inputs[0])
    else:
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(mix.outputs[2], em.inputs[0])
        nt.links.new(em.outputs[0], out.inputs[0])
    return m


# ---------------------------------------------------------------- 5. arms down to the mannequin rest pose

def arms_to_rest(o, arm) -> None:
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="POSE")
    pb = arm.pose.bones
    for s in ("Left", "Right"):
        b = pb[s + "UpperArm"]
        h, t, _ = guide.BONES[s + "UpperArm"]
        want = (Vector(t) - Vector(h)).normalized()
        have = (b.bone.tail_local - b.bone.head_local).normalized()
        q = have.rotation_difference(want)                 # world rotation
        rest = b.bone.matrix_local.to_quaternion()
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = rest.inverted() @ q @ rest
    bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode="OBJECT")
    # bake the bent mesh, then make the bent skeleton the new rest
    bpy.context.view_layer.objects.active = o
    mod = next(m for m in o.modifiers if m.type == "ARMATURE")
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    mod = o.modifiers.new("rig", "ARMATURE")
    mod.object = arm


# ---------------------------------------------------------------- check picture

def check_render(o, arm, out: Path) -> None:
    """Front view: the model see-through grey, the skeleton as red sticks."""
    sc = bpy.context.scene
    red = guide.flat_mat("bone", (1, 0.1, 0.1))
    for b in arm.data.bones:
        stick = guide.mesh_obj("bone_" + b.name, guide.cone(0.014, 0.007, b.head_local, b.tail_local, 8))
        stick.data.materials.append(red)
    ghost = guide.new_mat("ghost")
    nt = ghost.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs[0].default_value = (0.5, 0.5, 0.5, 1)
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs[0].default_value = 0.35
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    o.data.materials.clear()
    o.data.materials.append(ghost)
    cam = bpy.data.cameras.new("chk")
    cam.type, cam.ortho_scale = "ORTHO", 2.0
    co = bpy.data.objects.new("chk", cam)
    sc.collection.objects.link(co)
    co.location = (0, -6, 0.9)
    co.rotation_euler = (math.radians(90), 0, 0)
    sc.camera = co
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 4
    sc.cycles.transparent_max_bounces = 32
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 768
    out.mkdir(parents=True, exist_ok=True)
    sc.render.filepath = str(out / "fit_check.png")
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- main

def main() -> None:
    unit_file, model, front, back, out, check = cli()
    unit = json.loads(unit_file.read_text())
    fit = unit.get("fit", {})
    bpy.ops.wm.read_factory_settings(use_empty=True)
    o = load_model(model, float(fit.get("height_m", 1.72)), float(fit.get("yaw", 0)))
    dirs = {"Left": find_arm(o, +1), "Right": find_arm(o, -1)}
    for s, (d, reach) in dirs.items():
        print(f"{s} arm: {math.degrees(math.atan2(abs(d.x), -d.z)):.0f} deg from straight down, reach {reach:.2f} m", flush=True)
    arm = make_fitted_armature(dirs)
    if check:
        check_render(o, arm, out)
        print("wrote", out / "fit_check.png")
        return
    bind(o, arm)
    hem_off_arms(o, arm)
    mats = project_colours(o, front, back, out / "fit")
    arms_to_rest(o, arm)
    o["mats"] = mats
    o["color"], o["mask"] = next(iter(unit["colors"])), "body"
    parts = [o] + guide.build_props(arm, unit)
    guide.render_all(unit, arm, parts, out)


if __name__ == "__main__":
    main()
