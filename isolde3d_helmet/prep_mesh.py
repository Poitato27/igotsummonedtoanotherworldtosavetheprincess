"""Import the TRELLIS GLB, join, scale to 1.72 m with feet at z=0, decimate, save .blend,
and render front + side ortho pictures with a known pixel scale (for placing joints).
blender -b -P prep_mesh.py -- in.glb out_dir
"""
import sys, math, os
import bpy
from mathutils import Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
H = 1.72
RATIO = 0.12   # decimate 700k -> ~84k faces
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
m = bpy.context.view_layer.objects.active
# unparent, keep transform
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.context.scene.objects):
    if o != m:
        bpy.data.objects.remove(o)
vs = [v.co for v in m.data.vertices]
lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
s = H / (hi.z - lo.z)
cx, cy = (lo.x + hi.x) / 2, (lo.y + hi.y) / 2
for v in m.data.vertices:
    v.co = Vector(((v.co.x - cx) * s, (v.co.y - cy) * s, (v.co.z - lo.z) * s))
m.data.update()
dec = m.modifiers.new("dec", "DECIMATE"); dec.ratio = RATIO
bpy.ops.object.modifier_apply(modifier="dec")
m.name = "Isolde"
print("FACES", len(m.data.polygons))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "isolde_mesh.blend"))

sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.render.resolution_x, sc.render.resolution_y = 1000, 1000
sc.render.film_transparent = False
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.35, 0.35, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 1.5
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.0
# 1000 px = 2.0 m, picture centre = (0, z=0.86)
for name, loc, rot in [("front", (0, -5, 0.86), (math.radians(90), 0, 0)),
                       ("side", (5, 0, 0.86), (math.radians(90), 0, math.radians(90)))]:
    cam.location = loc; cam.rotation_euler = rot
    sc.render.filepath = os.path.join(out, f"ortho_{name}.png")
    bpy.ops.render.render(write_still=True)
print("SCALE 500 px per m; front: px_x = 500 + x*500, px_y = 500 - (z-0.86)*500; side: px_x = 500 + y*500")
