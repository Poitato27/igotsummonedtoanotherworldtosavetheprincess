## Checks a unit model against the contract in docs/pipelines/unit-models.md: size, origin, budget,
## humanoid bone names and animation names. Used by tools/art/check_unit_model.gd and the tests.
class_name UnitModelCheck
extends RefCounted

const BONES: PackedStringArray = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
const ANIMS: PackedStringArray = ["idle", "walk", "attack", "cast", "hit", "die", "victory"]
## kind -> [max triangles, max materials, min height, max height, max footprint radius]
const LIMITS: Dictionary[String, Array] = {
	"unit": [10000, 1, 1.6, 1.9, 0.55],
	"romance": [15000, 2, 1.6, 1.9, 0.55],
	"big": [10000, 1, 1.6, 2.6, 0.8],
	"boss": [25000, 2, 1.6, 4.0, 1.2],
}


## Problems found (empty = the model passes). humanoid = false skips the bone names.
static func check(root: Node, kind: String = "unit", humanoid: bool = true) -> PackedStringArray:
	var out := PackedStringArray()
	var lim: Array = LIMITS.get(kind, LIMITS["unit"])
	var tris: int = 0
	var mats: Dictionary[RID, bool] = {}
	var box := AABB()
	var first: bool = true
	var skel: Skeleton3D = null
	var anim: AnimationPlayer = null
	var stack: Array[Array] = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D:
			xf = xf * (n as Node3D).transform
		if n is Skeleton3D and skel == null:
			skel = n
		if n is AnimationPlayer and anim == null:
			anim = n
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
			var mi: MeshInstance3D = n
			var mesh: Mesh = mi.mesh
			for sidx: int in mesh.get_surface_count():
				var arr: Array = mesh.surface_get_arrays(sidx)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				tris += (idx as PackedInt32Array).size() / 3 if idx != null else verts.size() / 3
				var m: Material = mi.get_active_material(sidx)
				if m != null:
					mats[m.get_rid()] = true
			var b: AABB = xf * mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		for c: Node in n.get_children():
			stack.append([c, xf])
	if first:
		out.append("No mesh in the file.")
		return out
	var height: float = box.size.y
	var foot: float = maxf(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z)))
	if absf(box.position.y) > 0.06:
		out.append("Origin is not at the feet: lowest point is %.2f m (want 0)." % box.position.y)
	if height < float(lim[2]) or height > float(lim[3]):
		out.append("Height %.2f m is outside %.2f-%.2f m." % [height, lim[2], lim[3]])
	if foot > float(lim[4]) + 0.35:
		out.append("Reaches %.2f m from the origin; footprint radius should be at most %.2f m (weapons may stick out a little)." % [foot, lim[4]])
	if tris > int(lim[0]):
		out.append("%d triangles; budget is %d." % [tris, lim[0]])
	if mats.size() > int(lim[1]):
		out.append("%d materials; budget is %d." % [mats.size(), lim[1]])
	if skel == null:
		out.append("No skeleton (rig) found.")
	elif humanoid:
		var missing := PackedStringArray()
		for bone: String in BONES:
			if skel.find_bone(bone) < 0:
				missing.append(bone)
		if not missing.is_empty():
			out.append("Missing humanoid bones: %s." % ", ".join(missing))
	if anim == null:
		out.append("No animations found.")
	else:
		var gone := PackedStringArray()
		for a: String in ANIMS:
			if not anim.has_animation(a):
				gone.append(a)
		if not gone.is_empty():
			out.append("Missing animations: %s." % ", ".join(gone))
	return out


## Facts for the report: triangles and size.
static func summary(root: Node) -> String:
	var tris: int = 0
	var box := AABB()
	var first: bool = true
	var stack: Array[Array] = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is Node3D:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mesh: Mesh = (n as MeshInstance3D).mesh
			for sidx: int in mesh.get_surface_count():
				var arr: Array = mesh.surface_get_arrays(sidx)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				tris += (idx as PackedInt32Array).size() / 3 if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var b: AABB = xf * mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		for c: Node in n.get_children():
			stack.append([c, xf])
	return "%d triangles, %.2f m tall, %.2f x %.2f m wide" % [tris, box.size.y, box.size.x, box.size.z]
