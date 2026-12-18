## The castle grounds' tips (GDD section 7). Between runs: the build tutorial (build the Barracks, the Bank and
## the Training Field, one tip each, then what the 40 Renown is for). In the day: one tip for each buy the
## first time its building's panel shows it. src/castle/castle_grounds.gd calls check() after it opens,
## after every change and when a tip closes.
class_name CastleTips
extends RefCounted


static func check(scene: Control) -> void:
	if not Tips.on() or Tips.busy() or scene == null or not scene.is_inside_tree():
		return
	for t: Array in due(scene):
		if Tips.show(scene, t[0], t[1]):
			return


static func due(scene: Control) -> Array[Array]:
	var out: Array[Array] = []
	var p: Profile = scene.get("profile")
	if p == null:
		return out
	if bool(scene.get("day")):
		var body: Control = scene.get("_body")
		if body != null:
			for c: Node in body.get_children():
				if c.is_queued_for_deletion() or not c.has_meta(&"buy_id"):
					continue
				var row := c as Control
				out.append(["buy_" + String(c.get_meta(&"buy_id")), func() -> Rect2: return _rect(row)])
	else:
		var next: StringName = Tutorial.next_build(p)
		if Tutorial.building(p) and p.tutorial_done:
			out.append(["build_start", func() -> Rect2: return _spot_rect(scene, next)])
		for id: StringName in Tutorial.BUILD_ORDER:
			if p.building_level(id) > 0 or (p.castle_built and not Tutorial.building(p)):
				# what it does; the light goes on the next one to build (or on this one, last)
				var at: StringName = next if next != &"" else id
				out.append(["build_" + String(id), func() -> Rect2: return _spot_rect(scene, at)])
		if p.castle_built:
			var pill: Control = scene.get("_money_label")
			out.append(["build_done", func() -> Rect2: return _rect(pill.get_parent() as Control if pill != null else null)])
	var left: Array[Array] = []
	for t: Array in out:
		if Tips.would_show(t[0]):
			left.append(t)
	return left


static func _rect(c: Control) -> Rect2:
	return c.get_global_rect() if c != null and is_instance_valid(c) and c.is_visible_in_tree() else Rect2()


static func _spot_rect(scene: Control, id: StringName) -> Rect2:
	var s: Variant = scene.call("_spot", id)
	return _rect(s as Control) if s is Control else Rect2()
