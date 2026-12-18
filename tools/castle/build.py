"""Build a castle from a layout file: every piece its own Blender object, then render it from the day screen cameras.

    blender -b --factory-startup -P tools/castle/build.py -- castle/layouts/test.toml [--out DIR] [--cams iso,front]
            [--samples 48] [--size 1600x900] [--no-render]

(Or with the bpy Python module: python tools/castle/build.py castle/layouts/test.toml ...)

Writes to DIR (default out/castle/<layout name>):
  castle.blend        the whole castle. One object per piece, named by its id (keep, wall_x3_y1, ...), in a
                      collection per kind. Custom properties on each object: piece, at, turn. Re-running this
                      script overwrites the file: change the layout file, not the .blend.
  check.txt, plan.png the layout check (check.py) and a top-down map
  render_<cam>.png    the castle from that camera (the input for the painted layer, paint.py)
  map_<cam>.json      where each piece and each door lands on screen, in pixels (for click areas in the game)

Cameras (iso and front are orthographic, so a cell is the same size everywhere on screen):
  iso    turned 45 degrees, looking down at 40 degrees: like the castle grounds mock (grounds.jpg)
  front  straight on, looking down at 55 degrees: gate at the bottom, keep at the top, like a game board
  yard   a normal camera standing on the south wall, turned right, looking low across the yard to the far corner
A layout can change them: [camera.iso] yaw = 45, pitch = 40, zoom = 1.3 (1.0 = the whole castle fits);
[camera.yard] eye = [x, y, z], look = [x, y, z] (x and y in cells, z in metres), lens = 26
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Euler, Vector  # noqa: E402

import kit  # noqa: E402
from check import check, plan  # noqa: E402
from layout import load  # noqa: E402
from pieces import CELL, centre, sockets  # noqa: E402

CAMS = {"iso": {"yaw": 45.0, "pitch": 40.0, "zoom": 1.3}, "front": {"yaw": 0.0, "pitch": 55.0, "zoom": 1.05},
        # standing on the south wall, turned right toward the far corner: the castle grounds screen (Jorn 18 Dec)
        "yard": {"type": "persp", "eye": [1.3, 1.3, 22.0], "look": [10.0, 8.5, 0.0], "lens": 24.0}}


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    import argparse
    a = argparse.ArgumentParser()
    a.add_argument("layout")
    a.add_argument("--out")
    a.add_argument("--cams", default="iso,front")
    a.add_argument("--samples", type=int, default=48)
    a.add_argument("--size", default="1600x900")
    a.add_argument("--no-render", action="store_true")
    a.add_argument("--style", default="plain", choices=["plain", "painted"],
                   help="plain = flat colours (to paint over); painted = painted-looking surfaces and ink outlines")
    return a.parse_args(argv)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def coll(name, parent=None):
    c = bpy.data.collections.new(name)
    (parent or bpy.context.scene.collection).children.link(c)
    return c


def build(lay, backdrop=False):
    root = coll("castle")
    kinds = {}
    sock_c = coll("sockets", root)
    ink = coll("ink", root)                 # standing pieces again (same objects): the ones that get ink outlines
    for p in lay["pieces"]:
        k = p["piece"]
        if k not in kinds:
            kinds[k] = coll(k, root)
        ob = kit.build_piece(k, p["id"], p["state"], kinds[k])
        x, y = centre(p)
        ob.location = (x, y, 0)
        ob.rotation_euler = Euler((0, 0, math.radians(90 * p["turn"])))
        ob["piece"], ob["at"], ob["turn"] = k, list(p["at"]), p["turn"]
        if k not in ("road", "square"):
            ink.objects.link(ob)
        for i, (cell, (dx, dy), kind) in enumerate(sockets(p)):
            if kind == "wall?":
                continue
            e = bpy.data.objects.new(f"{p['id']}.{kind}{i}", None)
            e.empty_display_type = "SINGLE_ARROW"
            e.empty_display_size = 1.5
            e.location = ((cell[0] + 0.5 + dx * 0.5) * CELL, (cell[1] + 0.5 + dy * 0.5) * CELL, 0.2)
            e.rotation_euler = Euler((math.radians(-90), 0, math.atan2(dy, dx) - math.pi / 2))
            e["kind"] = kind
            sock_c.objects.link(e)
    # ground: grass that reaches well past the camera's view
    W, D = lay["size"]
    g = kit.Part("ground")
    g.box(W * CELL / 2, D * CELL / 2, -0.2, W * CELL * 4, D * CELL * 4, 0.2, "grass")
    g.box(W * CELL / 2, D * CELL / 2, -0.15, (W - 1.5) * CELL, (D - 1.5) * CELL, 0.17, "yard")
    g.to_object(root)
    if backdrop:
        hills(lay, root)
    return root


def hills(lay, root):
    """Soft green hills and tree clumps round the castle, for the low cameras that see the horizon."""
    import random
    W, D = lay["size"]
    cx, cy = W * CELL / 2, D * CELL / 2
    rnd = random.Random(7)
    h = kit.Part("hills")
    for i in range(28):
        a = 2 * math.pi * i / 28 + rnd.uniform(-0.08, 0.08)
        r = rnd.uniform(230, 330)
        h.cyl(cx + r * math.cos(a), cy + r * math.sin(a), -1, rnd.uniform(60, 110), rnd.uniform(6, 16),
              "grass" if i % 3 else "leaf", segs=20, r_top=rnd.uniform(8, 25))
    for i in range(60):                                       # tree clumps on the near fields
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(max(W, D) * CELL * 0.75, 160)
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        s = rnd.uniform(0.9, 1.6)
        h.cyl(x, y, 0, 0.35 * s, 2.4 * s, "wood", segs=6)
        h.cyl(x, y, 1.8 * s, 2.3 * s, 3.0 * s, "leaf", segs=10, r_top=1.2 * s)
        h.cyl(x, y, 4.6 * s, 1.4 * s, 2.2 * s, "leaf", segs=10, r_top=0)
    h.to_object(root)


def light(style="plain"):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("sky")
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    bg.inputs["Color"].default_value = (0.55, 0.65, 0.85, 1)
    bg.inputs["Strength"].default_value = 0.55 if style == "plain" else 0.9    # painted: softer, brighter shadows
    if style == "painted":                  # the camera sees a clear bright blue sky; the light stays as above
        sky = nt.nodes.new("ShaderNodeBackground")
        sky.inputs["Color"].default_value = (0.36, 0.62, 1.0, 1)
        sky.inputs["Strength"].default_value = 1.25
        path = nt.nodes.new("ShaderNodeLightPath")
        mix = nt.nodes.new("ShaderNodeMixShader")
        out = nt.nodes["World Output"]
        nt.links.new(path.outputs["Is Camera Ray"], mix.inputs[0])
        nt.links.new(bg.outputs[0], mix.inputs[1])
        nt.links.new(sky.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])
    sc.world = w
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.2 if style == "plain" else 3.6
    sun.color = (1.0, 0.9, 0.75)
    sun.angle = math.radians(6)
    o = bpy.data.objects.new("sun", sun)
    o.rotation_euler = Euler((math.radians(52), 0, math.radians(-35)))   # morning sun from the front left
    sc.collection.objects.link(o)


def camera(name, cfg, lay, res):
    if cfg.get("type") == "persp":
        return persp_camera(name, cfg)
    W, D = lay["size"]
    cx, cy = W * CELL / 2, D * CELL / 2
    yaw, pitch = math.radians(cfg["yaw"]), math.radians(cfg["pitch"])
    cam = bpy.data.cameras.new(name)
    cam.type = "ORTHO"
    ob = bpy.data.objects.new("cam_" + name, cam)
    bpy.context.scene.collection.objects.link(ob)
    ob.rotation_euler = Euler((math.pi / 2 - pitch, 0, yaw))
    fwd = ob.rotation_euler.to_matrix() @ Vector((0, 0, -1))
    ob.location = Vector((cx, cy, 6)) - fwd * 300
    cam.clip_end = 1000
    # fit: project the castle's corners into the camera and size the view to them
    m = ob.rotation_euler.to_matrix().transposed()
    xs, ys = [], []
    for x in (0, W * CELL):
        for y in (0, D * CELL):
            for z in (0, 18):
                v = m @ (Vector((x, y, z)) - ob.location)
                xs.append(v.x)
                ys.append(v.y)
    aspect = res[0] / res[1]
    w = max(max(xs) - min(xs), (max(ys) - min(ys)) * aspect)
    cam.ortho_scale = w / cfg.get("zoom", 1.0) * 0.98
    cam.shift_x = (max(xs) + min(xs)) / 2 / cam.ortho_scale
    cam.shift_y = (max(ys) + min(ys)) / 2 / cam.ortho_scale
    return ob


def persp_camera(name, cfg):
    """A normal (perspective) camera: eye and look are [x cell, y cell, z metres]; lens in mm (36 mm sensor)."""
    cam = bpy.data.cameras.new(name)
    cam.lens = cfg.get("lens", 28.0)
    cam.clip_end = 1000
    ob = bpy.data.objects.new("cam_" + name, cam)
    bpy.context.scene.collection.objects.link(ob)
    eye = Vector((cfg["eye"][0] * CELL, cfg["eye"][1] * CELL, cfg["eye"][2]))
    look = Vector((cfg["look"][0] * CELL, cfg["look"][1] * CELL, cfg["look"][2]))
    ob.location = eye
    ob.rotation_euler = (look - eye).to_track_quat("-Z", "Y").to_euler()
    return ob


def screen_map(cam, lay, res):
    from bpy_extras.object_utils import world_to_camera_view
    sc = bpy.context.scene
    bpy.context.view_layer.update()

    def px(v):
        c = world_to_camera_view(sc, cam, Vector(v))
        return [round(c.x * res[0], 1), round((1 - c.y) * res[1], 1)]

    out = {"size": list(res), "pieces": []}
    for p in lay["pieces"]:
        if p["piece"] in ("road", "square", "wall"):
            continue
        ob = bpy.data.objects[p["id"]]
        pts = [px(ob.matrix_world @ Vector(c)) for c in ob.bound_box]
        xs, ys = [q[0] for q in pts], [q[1] for q in pts]
        e = {"id": p["id"], "piece": p["piece"], "at": p["at"], "turn": p["turn"],
             "rect": [min(xs), min(ys), max(xs), max(ys)], "anchor": px((*centre(p), 0))}
        e["doors"] = [px(((c[0] + 0.5 + d[0] * 0.5) * CELL, (c[1] + 0.5 + d[1] * 0.5) * CELL, 0))
                      for c, d, k in sockets(p) if k == "door"]
        out["pieces"].append(e)
    return out


def gpu():
    """Use the graphics card for Cycles when there is one (OptiX, CUDA, HIP or Metal); else the CPU."""
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
    except KeyError:
        return False
    for kind in ("OPTIX", "CUDA", "HIP", "METAL", "ONEAPI"):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        prefs.get_devices()
        devs = [d for d in prefs.devices if d.type == kind]
        if devs:
            for d in prefs.devices:
                d.use = d.type == kind
            return True
    return False


def ink_lines(on):
    """Soft brown ink outlines round every piece (Freestyle), for the painted style."""
    sc = bpy.context.scene
    sc.render.use_freestyle = on
    bpy.context.view_layer.use_freestyle = on
    if not on:
        return
    sc.render.line_thickness_mode = "ABSOLUTE"
    sc.render.line_thickness = 1.3
    fs = bpy.context.view_layer.freestyle_settings
    ls = fs.linesets[0] if fs.linesets else fs.linesets.new("ink")
    ls.select_by_visibility = True
    ink = bpy.data.collections.get("ink")
    if ink:                                 # only standing pieces: no lines between road and square tiles
        ls.select_by_collection = True
        ls.collection = ink
    ls.select_silhouette = ls.select_border = ls.select_crease = True
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new("ink")
    ls.linestyle.color = (0.16, 0.10, 0.06)
    ls.linestyle.alpha = 0.75
    ls.linestyle.thickness = 1.3


def render(cam, path, res, samples):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.device = "GPU" if gpu() else "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in
                                                        type(sc.view_settings).bl_rna.properties["view_transform"].enum_items] else "Filmic"
    sc.view_settings.look = "None"
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    o = args()
    lay = load(o.layout)
    out = os.path.abspath(o.out or os.path.join("out", "castle", lay["name"]))
    os.makedirs(out, exist_ok=True)
    problems = check(lay)
    with open(os.path.join(out, "check.txt"), "w", encoding="utf8") as f:
        f.write("\n".join(t for _, t in problems) or "No problems.")
        f.write("\n")
    try:
        plan(lay, problems, os.path.join(out, "plan.png"))
    except ImportError:
        print("Pillow not found in this Python: no plan.png (run check.py --plan with normal Python)")
    print(f"{lay['name']}: {len(lay['pieces'])} pieces, {len(problems)} problem(s)")
    for _, t in problems:
        print("  -", t)

    clear()
    kit.STYLE = o.style
    cam_names = [c for c in o.cams.split(",") if c]
    build(lay, backdrop=any(dict(CAMS.get(c, {}), **lay["camera"].get(c, {})).get("type") == "persp"
                            for c in cam_names))
    light(o.style)
    ink_lines(o.style == "painted")
    res = tuple(int(v) for v in o.size.lower().split("x"))
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = res
    cams = {}
    for name in [c for c in o.cams.split(",") if c]:
        cfg = dict(CAMS.get(name, CAMS["iso"]))
        cfg.update(lay["camera"].get(name, {}))
        cams[name] = camera(name, cfg, lay, res)
    for name, cam in cams.items():
        bpy.context.scene.camera = cam
        with open(os.path.join(out, f"map_{name}.json"), "w", encoding="utf8") as f:
            json.dump(screen_map(cam, lay, res), f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "castle.blend"))
    print("saved", os.path.join(out, "castle.blend"))
    if not o.no_render:
        for name, cam in cams.items():
            render(cam, os.path.join(out, f"render_{name}.png"), res, o.samples)
            print("rendered", os.path.join(out, f"render_{name}.png"))


if __name__ == "__main__":
    main()
