r"""Guide pictures for four-legged units (wolf, boar, bear) from a full 3D model, like fit.py does for people.

    blender -b -P tools/units/beast.py -- UNIT.json MODEL.glb OUT_DIR [--check]
    (or, with `pip install bpy`:  python tools/units/beast.py -- ...)

Animals have no arms to pose, so there is no rig: the whole model hangs rigidly on the guide skeleton's Hips bone
and each pose in the unit file only turns the Hips (pitch the body nose-down to bite, nose-up to rear back, roll
to flinch). Everything else (camera, facings, the five picture kinds, anchors.json) is guide.render_all, so the
paint, check and prep steps work unchanged. The model gets one flat fur colour; the paint pass (i2i85 with the
animal's picture as reference) brings back the real colours.

MODEL.glb   TRELLIS.2 shape from a SIDE-view picture of the animal standing (model.py apose with the unit's
            "apose_look" text, then model.py shape). Only its shape is used.
Unit file:  "fit": {"height_m": top of the back, "length_axis": "x" or "y" (which way the body is long in the
            .glb), "flip": true if it then faces the wrong way}. Run with --check first: OUT_DIR/fit_check.png
            shows the model from the side and from above with a red arrow where the head should point.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guide  # noqa: E402
import fit  # noqa: E402


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    check = "--check" in a
    a = [x for x in a if not x.startswith("--")]
    return Path(a[0]), Path(a[1]), Path(a[2]), check


def place(o, f: dict) -> None:
    """Turn the body so its length runs along Y with the head towards -Y (the way guide.py units face)."""
    xs = [v.co.x for v in o.data.vertices]
    ys = [v.co.y for v in o.data.vertices]
    axis = f.get("length_axis") or ("x" if max(xs) - min(xs) > max(ys) - min(ys) else "y")
    yaw = (90 if axis == "x" else 0) + (180 if f.get("flip") else 0)
    if yaw:
        o.data.transform(Matrix.Rotation(math.radians(yaw), 4, "Z"))
    # centre the body over the origin (feet stay on z = 0)
    vs = o.data.vertices
    cx = (max(v.co.x for v in vs) + min(v.co.x for v in vs)) / 2
    cy = (max(v.co.y for v in vs) + min(v.co.y for v in vs)) / 2
    o.data.transform(Matrix.Translation((-cx, -cy, 0)))
    o.data.update()


def check_render(o, out: Path) -> None:
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 4
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 768, 768
    arrow = bpy.data.objects.new("arrow", bpy.data.meshes.new("arrow"))
    import bmesh
    bm = bmesh.new()
    guide.beam(Vector((0, 0, 0.05)), Vector((0, -1.4, 0.05)), 0.06, 0.06)(bm)
    bm.to_mesh(arrow.data)
    bm.free()
    m = bpy.data.materials.new("red")
    m.diffuse_color = (1, 0, 0, 1)
    arrow.data.materials.append(m)
    sc.collection.objects.link(arrow)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sc.collection.objects.link(sun)
    cam = bpy.data.cameras.new("chk")
    cam.type, cam.ortho_scale = "ORTHO", 3.2
    co = bpy.data.objects.new("chk", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    out.mkdir(parents=True, exist_ok=True)
    for name, loc, rot in (("side", (6, 0, 0.6), (90, 0, 90)), ("top", (0, 0, 6), (0, 0, 0))):
        co.location = loc
        co.rotation_euler = [math.radians(r) for r in rot]
        sc.render.filepath = str(out / f"fit_check_{name}.png")
        bpy.ops.render.render(write_still=True)


def main() -> None:
    unit_file, model, out, check = cli()
    unit = json.loads(unit_file.read_text())
    f = unit.get("fit", {})
    bpy.ops.wm.read_factory_settings(use_empty=True)
    o = fit.load_model(model, float(f.get("height_m", 1.0)), 0.0)
    place(o, f)
    if check:
        check_render(o, out)
        print("wrote", out / "fit_check_side.png", out / "fit_check_top.png")
        return
    arm = guide.make_armature()
    # hang the model on the Hips bone, rigidly, so turning Hips turns the whole animal around the hip spot
    guide.attach(o, arm, "Hips", "fur", "body")
    o.matrix_world = Matrix()
    hips = arm.data.bones["Hips"]
    o.matrix_parent_inverse = (arm.matrix_world @ hips.matrix_local @ Matrix.Translation((0, hips.length, 0))).inverted()
    o.data.materials.clear()
    guide.render_all(unit, arm, [o], out)


if __name__ == "__main__":
    main()
