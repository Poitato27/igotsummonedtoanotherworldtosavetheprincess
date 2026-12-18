"""Cut a castle layout into layers, so each kit piece can be painted once and the castle put together from them.

    blender -b --factory-startup -P tools/castle/layers.py -- castle/layouts/test.toml [--out DIR] [--cam iso]
            [--samples 48] [--size 1600x900] [--sprite 1024]

(Or with the bpy Python module: python tools/castle/layers.py castle/layouts/test.toml ...)

Why: the camera is orthographic, so every copy of a piece with the same turn looks the same on screen. We render
each kind of piece once ("sprite"), paint it once, and paste it wherever the layout puts one. Moving a building
then only moves its sprite; nothing else gets repainted.

Writes to DIR (default out/castle/<layout name>/layers_<cam>):
  ground.png          grass, yard, roads and the square from the game camera, no pieces, no shadows
  ground_shadowed.png the same with the pieces' shadows on it (compose.py turns the two into a shadow layer)
  full.png            the whole castle in one render, to compare with
  sprites/<key>.png   one picture per kind of piece, alone, transparent background, rendered big for painting
                      (key = piece_t<turn>[_<state>], e.g. bank_t2, wall_t1)
  layers.json         the camera's grid (so compose.py can place pieces without Blender); for each sprite:
                      pixels per metre and where its anchor (the piece's centre on the ground) is;
                      for each placed piece: its sprite, where its anchor lands on screen, and its depth
Then: paint_pieces.py paints ground.png and the sprites, compose.py puts the castle together.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import build as B  # noqa: E402
from layout import load  # noqa: E402
from pieces import centre  # noqa: E402

FLAT = {"road", "square"}           # drawn into the ground layer


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    import argparse
    a = argparse.ArgumentParser()
    a.add_argument("layout")
    a.add_argument("--out")
    a.add_argument("--cam", default="iso")
    a.add_argument("--samples", type=int, default=48)
    a.add_argument("--size", default="1600x900")
    a.add_argument("--sprite", type=int, default=1024, help="longest side of a sprite render, in pixels")
    a.add_argument("--no-sprites", action="store_true", help="only the ground, shadow and full renders (after a move)")
    return a.parse_args(argv)


def key(p):
    k = f"{p['piece']}_t{p['turn']}"
    return k + (f"_{p['state']}" if p["state"] != "built" else "")


def setup_render(res, samples, transparent):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "GPU" if B.gpu() else "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = transparent
    sc.view_settings.view_transform = "AgX" if "AgX" in [
        i.identifier for i in type(sc.view_settings).bl_rna.properties["view_transform"].enum_items] else "Filmic"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA" if transparent else "RGB"


def shoot(cam, path):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def px_of(cam, res, v):
    from bpy_extras.object_utils import world_to_camera_view
    c = world_to_camera_view(bpy.context.scene, cam, Vector(v))
    return [c.x * res[0], (1 - c.y) * res[1]]


def main():
    o = args()
    lay = load(o.layout)
    out = os.path.abspath(o.out or os.path.join("out", "castle", lay["name"], f"layers_{o.cam}"))
    os.makedirs(os.path.join(out, "sprites"), exist_ok=True)
    res = tuple(int(v) for v in o.size.lower().split("x"))

    B.clear()
    B.build(lay)
    B.light()
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = res
    cfg = dict(B.CAMS.get(o.cam, B.CAMS["iso"]))
    cfg.update(lay["camera"].get(o.cam, {}))
    cam = B.camera(o.cam, cfg, lay, res)
    bpy.context.view_layer.update()
    sc = bpy.context.scene
    fwd = cam.matrix_world.to_3x3() @ Vector((0, 0, -1))
    ppm = res[0] / cam.data.ortho_scale                       # screen pixels per metre

    objs = {p["id"]: bpy.data.objects[p["id"]] for p in lay["pieces"]}
    ground = bpy.data.objects["ground"]
    standing = [objs[p["id"]] for p in lay["pieces"] if p["piece"] not in FLAT]
    for e in bpy.data.collections["sockets"].objects:
        e.hide_render = True

    setup_render(res, o.samples, False)
    shoot(cam, os.path.join(out, "full.png"))

    # ground: everything standing is gone; then the same with the pieces only casting shadows
    for ob in standing:
        ob.hide_render = True
    shoot(cam, os.path.join(out, "ground.png"))
    for ob in standing:
        ob.hide_render = False
        ob.visible_camera = False
    shoot(cam, os.path.join(out, "ground_shadowed.png"))
    for ob in standing:
        ob.visible_camera = True

    # placements
    placed = []
    for p in lay["pieces"]:
        if p["piece"] in FLAT:
            continue
        x, y = centre(p)
        placed.append({"id": p["id"], "piece": p["piece"], "sprite": key(p), "at": p["at"], "turn": p["turn"],
                       "anchor": [round(v, 2) for v in px_of(cam, res, (x, y, 0))],
                       "depth": round(-(Vector((x, y, 0)) @ fwd), 3)})

    # sprites: one per kind, rendered alone with its own camera (same angle, zoomed in)
    first = {}
    for p in lay["pieces"]:
        if p["piece"] not in FLAT:
            first.setdefault(key(p), p)
    for ob in list(objs.values()) + [ground]:
        ob.hide_render = True
    sprites = {}
    for k, p in ([] if o.no_sprites else first.items()):
        ob = objs[p["id"]]
        ob.hide_render = False
        corners = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
        m = cam.matrix_world.to_3x3().transposed()
        loc = [m @ (c - cam.location) for c in corners]
        xs, ys = [v.x for v in loc], [v.y for v in loc]
        w, h = max(xs) - min(xs), max(ys) - min(ys)
        pad = 0.08 * max(w, h) + 0.5
        w, h = w + 2 * pad, h + 2 * pad
        sres = (o.sprite, max(16, round(o.sprite * h / w))) if w >= h else (max(16, round(o.sprite * w / h)), o.sprite)
        scam_data = cam.data.copy()
        scam = bpy.data.objects.new("cam_sprite", scam_data)
        sc.collection.objects.link(scam)
        scam.rotation_euler = cam.rotation_euler.copy()
        cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
        scam.location = cam.location + cam.matrix_world.to_3x3() @ Vector((cx, cy, 0))
        scam_data.ortho_scale = max(w, h)
        scam_data.shift_x = scam_data.shift_y = 0
        sc.render.resolution_x, sc.render.resolution_y = sres
        bpy.context.view_layer.update()
        setup_render(sres, o.samples, True)
        shoot(scam, os.path.join(out, "sprites", k + ".png"))
        x, y = centre(p)
        sprites[k] = {"piece": p["piece"], "turn": p["turn"], "state": p["state"], "size": list(sres),
                      "ppm": round(sres[0] / scam_data.ortho_scale if sres[0] >= sres[1] else sres[1] / scam_data.ortho_scale, 4),
                      "anchor": [round(v, 2) for v in px_of(scam, sres, (x, y, 0))]}
        bpy.data.objects.remove(scam)
        ob.hide_render = True
    jpath = os.path.join(out, "layers.json")
    if o.no_sprites and os.path.exists(jpath):
        with open(jpath, encoding="utf8") as f:
            sprites = json.load(f)["sprites"]
    with open(jpath, "w", encoding="utf8") as f:
        o0, ox, oy = (px_of(cam, res, v) for v in ((0, 0, 0), (1, 0, 0), (0, 1, 0)))
        grid = {"origin": [round(v, 3) for v in o0],                 # screen pixel of the world point (0, 0, 0)
                "x": [round(ox[i] - o0[i], 4) for i in (0, 1)],      # screen pixels per metre along world x
                "y": [round(oy[i] - o0[i], 4) for i in (0, 1)],      # ... and along world y
                "forward": [round(v, 4) for v in fwd]}              # camera's view direction (for depth)
        json.dump({"layout": lay["name"], "camera": o.cam, "size": list(res), "ppm": round(ppm, 4), "grid": grid,
                   "sprites": sprites, "placed": placed}, f, indent=1)

    print(f"layers: {len(sprites)} sprites, {len(placed)} placed pieces -> {out}")


if __name__ == "__main__":
    main()
