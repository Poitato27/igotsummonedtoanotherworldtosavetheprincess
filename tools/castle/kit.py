"""Blender geometry for every castle kit piece (runs inside Blender, or Python with the bpy module).

Each piece is one mesh, drawn around the centre of its footprint, in metres, z up, front (door side) toward -y.
The build script (build.py) turns and places it on the grid. Sizes on the grid and the sockets are in pieces.py;
keep the two in step when you add a piece.

Add a piece:
  1. a line in pieces.PIECES (size in cells, sockets),
  2. a function here named like the piece, that draws into a Part,
  3. a colour in check.COLOURS for the top-down plan.
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

from pieces import CELL

# Few, plain materials: the painted layer gives the final look, the render only has to read clearly.
# name: (sRGB colour, roughness, metallic)
PALETTE = {
    "stone":      ((0.66, 0.62, 0.55), 0.9, 0.0),
    "stone_dark": ((0.42, 0.40, 0.37), 0.9, 0.0),
    "plaster":    ((0.90, 0.84, 0.72), 0.9, 0.0),
    "wood":       ((0.36, 0.23, 0.13), 0.8, 0.0),
    "roof_red":   ((0.62, 0.24, 0.16), 0.7, 0.0),
    "roof_slate": ((0.30, 0.35, 0.44), 0.6, 0.0),
    "gold":       ((0.92, 0.70, 0.25), 0.35, 0.7),
    "cobble":     ((0.62, 0.59, 0.54), 0.95, 0.0),
    "square":     ((0.72, 0.69, 0.63), 0.95, 0.0),
    "dirt":       ((0.50, 0.39, 0.27), 1.0, 0.0),
    "grass":      ((0.36, 0.50, 0.24), 1.0, 0.0),
    "yard":       ((0.52, 0.52, 0.34), 1.0, 0.0),
    "leaf":       ((0.24, 0.42, 0.18), 0.9, 0.0),
    "dark":       ((0.07, 0.06, 0.05), 0.9, 0.0),
    "water":      ((0.20, 0.33, 0.42), 0.15, 0.0),
    "banner":     ((0.20, 0.30, 0.62), 0.8, 0.0),
}


def _lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


# "plain": flat colours (for painting over). "painted": hand-painted-looking surfaces made from shader nodes
# (stone blocks, roof tiles, cobbles, soft colour blotches), for rendering the game picture straight from Blender.
STYLE = "plain"

# name: (where the pattern lies, pattern, brick width, row height, mortar size, colour spread)
#   where: "wall" = on upright faces, "floor" = on the ground; pattern: "brick" or "blotch"
PATTERN = {
    "stone":      ("wall", "brick", 0.95, 0.48, 0.035, 0.10),
    "stone_dark": ("wall", "brick", 0.80, 0.40, 0.035, 0.08),
    "plaster":    ("wall", "blotch", 0, 0, 0, 0.06),
    "wood":       ("wall", "brick", 0.25, 3.0, 0.02, 0.10),
    "roof_red":   ("wall", "brick", 0.42, 0.30, 0.05, 0.12),
    "roof_slate": ("wall", "brick", 0.40, 0.28, 0.05, 0.10),
    "cobble":     ("floor", "brick", 0.40, 0.32, 0.06, 0.08),
    "square":     ("floor", "brick", 0.50, 0.42, 0.05, 0.08),
    "dirt":       ("floor", "blotch", 0, 0, 0, 0.10),
    "grass":      ("floor", "blotch", 0, 0, 0, 0.12),
    "yard":       ("floor", "blotch", 0, 0, 0, 0.10),
    "leaf":       ("wall", "blotch", 0, 0, 0, 0.15),
}


def _shift(c, f):
    return tuple(min(1.0, max(0.0, x * f)) for x in c)


def _painted(m, name, col):
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    b = N.get("Principled BSDF")
    where, kind, bw, rh, mortar, spread = PATTERN[name]
    geo = N.new("ShaderNodeNewGeometry")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(geo.outputs["Position"], sep.inputs[0])
    comb = N.new("ShaderNodeCombineXYZ")
    if where == "wall":                      # walls run along x or y: lay the pattern on (x + y, z)
        add = N.new("ShaderNodeMath")
        L.new(sep.outputs[0], add.inputs[0])
        L.new(sep.outputs[1], add.inputs[1])
        L.new(add.outputs[0], comb.inputs[0])
        L.new(sep.outputs[2], comb.inputs[1])
    else:
        L.new(sep.outputs[0], comb.inputs[0])
        L.new(sep.outputs[1], comb.inputs[1])
    lin = _lin(col)
    # soft watercolour blotches: a brightness factor between 1 - spread and 1 + spread
    noise = N.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.35
    noise.inputs["Detail"].default_value = 3.0
    L.new(geo.outputs["Position"], noise.inputs["Vector"])
    fac = N.new("ShaderNodeMath")
    fac.operation = "MULTIPLY_ADD"
    L.new(noise.outputs["Fac"], fac.inputs[0])
    fac.inputs[1].default_value = 2 * spread
    fac.inputs[2].default_value = 1 - spread
    scale = N.new("ShaderNodeVectorMath")
    scale.operation = "SCALE"
    L.new(fac.outputs[0], scale.inputs["Scale"])
    if kind == "brick":
        br = N.new("ShaderNodeTexBrick")
        br.inputs["Scale"].default_value = 1.0
        br.inputs["Brick Width"].default_value = bw
        br.inputs["Row Height"].default_value = rh
        br.inputs["Mortar Size"].default_value = mortar
        br.inputs["Mortar Smooth"].default_value = 0.3
        br.inputs["Bias"].default_value = 0.0
        br.inputs["Color1"].default_value = (*_shift(lin, 0.92), 1)
        br.inputs["Color2"].default_value = (*_shift(lin, 1.06), 1)
        br.inputs["Mortar"].default_value = (*_shift(lin, 0.68), 1)
        L.new(comb.outputs[0], br.inputs["Vector"])
        L.new(br.outputs["Color"], scale.inputs[0])
    else:
        scale.inputs[0].default_value = lin
    L.new(scale.outputs[0], b.inputs["Base Color"])


def material(name):
    m = bpy.data.materials.get("kit_" + name)
    if m:
        return m
    col, rough, metal = PALETTE[name]
    m = bpy.data.materials.new("kit_" + name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*_lin(col), 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.diffuse_color = (*_lin(col), 1.0)
    if STYLE == "painted" and name in PATTERN:
        _painted(m, name, col)
    return m


class Part:
    """A bmesh with named materials. Every helper places things by their bottom centre."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def m(self, name):
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def _face(self, vs, mat):
        f = self.bm.faces.new(vs)
        f.material_index = self.m(mat)
        return f

    def box(self, x, y, z, sx, sy, sz, mat, rot=0.0):
        """Box with its bottom centre at (x, y, z), turned `rot` degrees about z."""
        r = Matrix.Rotation(math.radians(rot), 3, "Z")
        o = Vector((x, y, z))
        p = [o + r @ Vector((dx * sx / 2, dy * sy / 2, dz * sz)) for dz in (0, 1) for dy in (-1, 1) for dx in (-1, 1)]
        v = [self.bm.verts.new(q) for q in p]
        for idx in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
            self._face([v[i] for i in idx], mat)

    def cyl(self, x, y, z, r, h, mat, segs=16, r_top=None, cap=True, top_mat=None):
        """Upright cylinder (or cone/frustum with r_top) with its bottom centre at (x, y, z)."""
        r_top = r if r_top is None else r_top
        bot = [self.bm.verts.new((x + r * math.cos(a), y + r * math.sin(a), z))
               for a in (2 * math.pi * i / segs for i in range(segs))]
        if r_top <= 1e-4:
            tip = self.bm.verts.new((x, y, z + h))
            for i in range(segs):
                self._face([bot[i], bot[(i + 1) % segs], tip], mat)
        else:
            top = [self.bm.verts.new((x + r_top * math.cos(a), y + r_top * math.sin(a), z + h))
                   for a in (2 * math.pi * i / segs for i in range(segs))]
            for i in range(segs):
                j = (i + 1) % segs
                self._face([bot[i], bot[j], top[j], top[i]], mat)
            if cap:
                self._face(top, top_mat or mat)
        if cap:
            self._face(list(reversed(bot)), mat)

    def gable(self, x, y, z, sx, sy, h, mat, along="x", over=0.4, end_mat=None):
        """Gable roof: ridge along x (or y), eaves at height z, ridge at z + h, `over` metres of overhang."""
        if along == "y":
            sx, sy = sy, sx
        hx, hy = sx / 2 + over, sy / 2 + over
        pts = [(-hx, -hy, 0), (hx, -hy, 0), (hx, hy, 0), (-hx, hy, 0), (-hx, 0, h), (hx, 0, h)]
        if along == "y":
            pts = [(-py, px, pz) for px, py, pz in pts]
        v = [self.bm.verts.new((x + px, y + py, z + pz)) for px, py, pz in pts]
        self._face([v[0], v[1], v[5], v[4]], mat)
        self._face([v[2], v[3], v[4], v[5]], mat)
        self._face([v[1], v[2], v[5]], end_mat or mat)
        self._face([v[3], v[0], v[4]], end_mat or mat)
        self._face([v[3], v[2], v[1], v[0]], mat)

    def hip(self, x, y, z, sx, sy, h, mat, over=0.4):
        """Pyramid roof over a sx x sy box."""
        hx, hy = sx / 2 + over, sy / 2 + over
        c = [self.bm.verts.new((x + a, y + b, z)) for a, b in ((-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy))]
        t = self.bm.verts.new((x, y, z + h))
        for i in range(4):
            self._face([c[i], c[(i + 1) % 4], t], mat)
        self._face(list(reversed(c)), mat)

    def merlons(self, x0, y0, x1, y1, z, mat, size=0.55, gap=0.55, h=0.8, depth=0.5):
        """A row of battlements from (x0, y0) to (x1, y1) at height z."""
        L = math.hypot(x1 - x0, y1 - y0)
        n = max(1, int((L + gap) // (size + gap)))
        rot = math.degrees(math.atan2(y1 - y0, x1 - x0))
        for i in range(n):
            t = (i + 0.5) / n
            self.box(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z, size, depth, h, mat, rot)

    def ring_merlons(self, x, y, z, r, mat, n=8, h=0.8):
        for i in range(n):
            a = 2 * math.pi * i / n
            self.box(x + r * math.cos(a), y + r * math.sin(a), z, 0.6, 0.45, h, mat, math.degrees(a) + 90)

    def window(self, x, y, z, w, h, face="-y", mat="dark"):
        """A dark window slab on a wall that faces -y, +y, -x or +x (x, y = point on the wall)."""
        t = 0.12
        if face in ("-y", "+y"):
            self.box(x, y + (-t if face == "-y" else t) / 2, z, w, t * 2, h, mat)
        else:
            self.box(x + (-t if face == "-x" else t) / 2, y, z, t * 2, w, h, mat)

    def to_object(self, coll):
        me = bpy.data.meshes.new(self.name)
        self.bm.normal_update()
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(me)
        self.bm.free()
        for n in self.mats:
            me.materials.append(material(n))
        for poly in me.polygons:
            poly.use_smooth = False
        ob = bpy.data.objects.new(self.name, me)
        coll.objects.link(ob)
        return ob


H = CELL / 2  # half a cell


# ------------------------------------------------------------------------------------------- walls
def wall(p, state):
    p.box(0, 0, 0, CELL + 0.02, 2.0, 0.5, "stone_dark")          # footing
    p.box(0, 0, 0.5, CELL + 0.02, 1.7, 5.5, "stone")              # wall body
    p.merlons(-H, -0.65, H, -0.65, 6.0, "stone")                  # battlements, both faces
    p.merlons(-H, 0.65, H, 0.65, 6.0, "stone")


def tower(p, state):
    p.cyl(0, 0, 0, 2.5, 0.6, "stone_dark", segs=20)
    p.cyl(0, 0, 0.6, 2.3, 7.4, "stone", segs=20)
    p.cyl(0, 0, 8.0, 2.6, 0.5, "stone_dark", segs=20)             # crown
    p.ring_merlons(0, 0, 8.5, 2.35, "stone", n=10)
    for a in (0, 120, 240):
        r = math.radians(a + 30)
        p.box(2.28 * math.cos(r), 2.28 * math.sin(r), 4.5, 0.35, 0.3, 1.0, "dark", a + 120)   # arrow slits


def gate(p, state):
    p.box(-1.45, 0, 0, 1.1, 3.4, 8.5, "stone")                    # left and right pier
    p.box(1.45, 0, 0, 1.1, 3.4, 8.5, "stone")
    p.box(0, 0, 4.6, 1.8, 3.4, 3.9, "stone")                      # over the arch
    p.box(0, 0, 0, 1.8, 0.3, 4.6, "wood")                         # the gate doors, set back
    p.box(0, -1.75, 4.2, 1.9, 0.15, 0.5, "stone_dark")            # arch lintel
    p.merlons(-2.0, -1.55, 2.0, -1.55, 8.5, "stone")
    p.merlons(-2.0, 1.55, 2.0, 1.55, 8.5, "stone")
    p.box(0, -1.8, 6.0, 1.0, 0.08, 1.8, "banner")                 # banner over the gate


# ------------------------------------------------------------------------------------------- buildings
def keep(p, state):
    s = 3 * CELL - 2.5
    p.box(0, 0, 0, s + 0.6, s + 0.6, 0.8, "stone_dark")
    p.box(0, 0, 0.8, s, s, 12.0, "stone")
    p.box(0, 0, 12.8, s + 0.5, s + 0.5, 0.5, "stone_dark")
    hs = s / 2 + 0.1
    corners = ((-hs, -hs), (hs, -hs), (hs, hs), (-hs, hs))
    for i in range(4):
        (x0, y0), (x1, y1) = corners[i], corners[(i + 1) % 4]
        p.merlons(x0, y0, x1, y1, 13.3, "stone")
    for cx, cy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):             # corner turrets with pointed roofs
        x, y = cx * s / 2, cy * s / 2
        p.cyl(x, y, 0, 1.5, 15.0, "stone", segs=14)
        p.cyl(x, y, 15.0, 1.9, 4.0, "roof_slate", segs=14, r_top=0)
    p.box(0, -s / 2 - 0.05, 0.8, 2.2, 0.3, 3.4, "wood")             # door
    p.box(0, -s / 2 - 1.2, 0, 3.6, 2.2, 0.8, "stone_dark")          # steps
    for x in (-2.8, 2.8):
        for z in (5.0, 9.0):
            p.window(x, -s / 2, z, 0.8, 1.6)
    p.box(0, 0, 13.3, 0.15, 0.15, 6.0, "wood")                      # flag pole + flag
    p.box(0.9, 0, 17.8, 1.8, 0.06, 1.1, "banner")


def _house_body(p, sx, sy, h, wall_mat="plaster"):
    p.box(0, 0, 0, sx + 0.3, sy + 0.3, 0.5, "stone_dark")
    p.box(0, 0, 0.5, sx, sy, h, wall_mat)


def house(p, state):
    sx, sy, h = 6.2, 5.4, 3.6
    _house_body(p, sx, sy, h)
    for x in (-sx / 2, -sx / 6, sx / 6, sx / 2):                     # timber frame
        p.box(x, -sy / 2 - 0.05, 0.5, 0.22, 0.12, h, "wood")
    p.box(0, -sy / 2 - 0.05, 0.5 + h / 2, sx, 0.12, 0.2, "wood")
    p.gable(0, 0, 0.5 + h, sx, sy, 2.8, "roof_red", along="x", end_mat="plaster")
    p.box(-H, -sy / 2 - 0.05, 0.5, 1.1, 0.2, 2.1, "wood")            # door at cell 0 (left)
    p.window(1.6, -sy / 2, 2.0, 0.9, 0.9)
    p.box(1.6, 1.2, 3.5, 0.8, 0.8, 3.6, "stone_dark")               # chimney


def bank(p, state):
    sx, sy, h = 6.4, 6.4, 4.4
    p.box(0, 0, 0, sx + 0.6, sy + 0.6, 0.9, "stone")
    p.box(0, 0, 0.9, sx, sy, h, "plaster")
    for x in (-2.4, -0.8, 0.8, 2.4):                                 # columns at the front
        p.cyl(x, -sy / 2 - 0.5, 0.9, 0.22, h, "plaster", segs=8)
    p.box(0, -sy / 2 - 0.5, 0.9 + h, sx, 1.1, 0.4, "plaster")
    p.hip(0, 0, 0.9 + h, sx, sy, 3.2, "gold", over=0.5)
    p.cyl(0, 0, 0.9 + h + 2.6, 0.7, 1.4, "gold", segs=10)            # little cupola
    p.cyl(0, 0, 0.9 + h + 4.0, 0.9, 1.2, "gold", segs=10, r_top=0)
    p.box(H, -sy / 2 - 0.05, 0.9, 1.3, 0.2, 2.4, "wood")             # door at cell 1 (right)
    p.box(H, -sy / 2 - 1.2, 0, 2.0, 1.4, 0.9, "stone")               # steps


def hall(p, state):
    sx, sy, h = 3 * CELL - 1.6, 2 * CELL - 2.0, 4.2
    _house_body(p, sx, sy, h, "stone")
    p.gable(0, 0, 0.5 + h, sx, sy, 3.2, "roof_slate", along="x", end_mat="stone")
    p.box(0, -sy / 2 - 0.05, 0.5, 1.6, 0.2, 2.6, "wood")             # door at the middle cell
    for x in (-3.6, -1.9, 1.9, 3.6):
        p.window(x, -sy / 2, 2.0, 0.7, 1.2)
    p.box(0, -sy / 2 - 0.1, 3.4, 1.0, 0.08, 1.3, "banner")


def chapel(p, state):
    # bell tower at the front left (door cell 0), nave behind it
    tx, ty = -H, -CELL * 1.5 + 1.7
    p.box(0.6, 1.0, 0, 5.2, 9.0, 0.5, "stone_dark")
    p.box(0.6, 1.0, 0.5, 4.8, 8.6, 5.4, "plaster")
    p.gable(0.6, 1.0, 5.9, 4.8, 8.6, 3.0, "roof_slate", along="y", end_mat="plaster")
    for y in (-0.5, 1.8, 4.1):
        p.window(0.6 + 2.4, y, 2.4, 0.6, 2.0, face="+x")
    p.box(tx, ty, 0, 3.0, 3.0, 9.5, "plaster")
    p.box(tx, ty, 9.5, 3.3, 3.3, 0.4, "stone")
    p.window(tx, ty - 1.5, 7.2, 0.8, 1.4)
    p.hip(tx, ty, 9.9, 3.0, 3.0, 5.5, "roof_slate", over=0.15)
    p.box(tx, ty - 1.55, 0, 1.2, 0.2, 2.4, "wood")                   # door in the tower
    p.box(tx, ty, 15.4, 0.12, 0.12, 1.4, "gold")                     # small cross
    p.box(tx, ty, 16.2, 0.7, 0.12, 0.12, "gold")


def smithy(p, state):
    # stone workshop on the left, open shed with the forge on the right (door cell 1)
    p.box(-1.3, 0.4, 0, 4.6, 5.6, 0.5, "stone_dark")
    p.box(-1.3, 0.4, 0.5, 4.2, 5.2, 3.4, "stone")
    p.gable(-1.3, 0.4, 3.9, 4.2, 5.2, 2.2, "roof_slate", along="y", end_mat="stone")
    p.box(-2.6, 2.0, 3.0, 1.2, 1.2, 4.2, "stone_dark")               # big chimney
    for x, y in ((0.9, -2.2), (3.4, -2.2), (3.4, 2.6), (0.9, 2.6)):  # shed posts
        p.box(x, y, 0, 0.3, 0.3, 3.0, "wood")
    p.box(2.15, 0.2, 3.0, 3.2, 5.6, 0.25, "wood")                    # flat shed roof
    p.box(2.4, 1.2, 0, 1.6, 1.2, 1.1, "stone_dark")                  # forge
    p.box(2.0, -0.6, 0, 0.5, 0.5, 0.7, "dark")                       # anvil block
    p.box(2.0, -0.6, 0.7, 0.9, 0.35, 0.25, "dark")


def plot(p, state):
    s = 2 * CELL - 0.8
    p.box(0, 0, 0, s - 0.6, s - 0.6, 0.12, "dirt")
    for (x, y, sx, sy) in ((0, -s / 2, s, 0.6), (0, s / 2, s, 0.6), (-s / 2, 0, 0.6, s), (s / 2, 0, 0.6, s)):
        p.box(x, y, 0, sx, sy, 0.45, "stone")
    for x, y, r in ((-1.5, 1.2, 20), (1.1, 1.8, -35), (1.9, -0.8, 50)):  # a few loose stones
        p.box(x, y, 0.1, 0.7, 0.5, 0.35, "stone_dark", r)
    if state == "building":
        for x, y in ((-2.8, -2.8), (2.8, -2.8), (2.8, 2.8), (-2.8, 2.8)):
            p.box(x, y, 0, 0.18, 0.18, 4.0, "wood")
        p.box(0, -2.8, 3.8, 5.8, 0.18, 0.18, "wood")
        p.box(0, 2.8, 3.8, 5.8, 0.18, 0.18, "wood")
    p.box(-0.5, -s / 2 - 0.2, 0, 0.12, 0.12, 1.4, "wood")             # sign post at the front
    p.box(-0.5, -s / 2 - 0.25, 1.0, 0.9, 0.08, 0.5, "wood")


# ------------------------------------------------------------------------------------------- ground things
def road(p, state):
    p.box(0, 0, 0, CELL, CELL, 0.12, "cobble")


def square(p, state):
    p.box(0, 0, 0, CELL, CELL, 0.12, "square")


def well(p, state):
    p.box(0, 0, 0, CELL, CELL, 0.12, "square")
    p.cyl(0, 0, 0.12, 1.1, 0.9, "stone", segs=16, top_mat="water")
    p.cyl(0, 0, 0.12, 1.25, 0.25, "stone_dark", segs=16)
    for x in (-1.0, 1.0):
        p.box(x, 0, 1.0, 0.2, 0.2, 1.8, "wood")
    p.gable(0, 0, 2.8, 2.3, 1.4, 0.8, "roof_red", along="x", over=0.15)


def tree(p, state):
    p.cyl(0, 0, 0, 0.3, 2.2, "wood", segs=8)
    p.cyl(0, 0, 1.6, 1.9, 2.4, "leaf", segs=12, r_top=1.2)
    p.cyl(0, 0, 4.0, 1.2, 2.0, "leaf", segs=12, r_top=0)


DRAW = {f.__name__: f for f in (wall, tower, gate, keep, house, bank, hall, chapel, smithy, plot,
                                road, square, well, tree)}


def build_piece(kind, name, state, coll):
    p = Part(name)
    DRAW[kind](p, state)
    return p.to_object(coll)
