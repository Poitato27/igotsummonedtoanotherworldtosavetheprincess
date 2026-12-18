## The day screen's first-time tips (GDD section 7, R1-DAY-N11): on the first visit, Ready to buy and Start
## night; then one tip for each buy the first time it's on the list (the one Pacing opened today included);
## and from day 2, the Hang Out. scenes/day.gd calls check() when it opens and when a tip closes.
class_name DayTips
extends RefCounted


static func check(scene: Control) -> void:
	if not Tips.on() or Tips.busy() or scene == null or not scene.is_inside_tree():
		return
	var run: RunState = scene.get("run")
	if run == null:
		return
	for t: Array in due(scene, run):
		if Tips.show(scene, t[0], t[1]):
			return


## [[tip id, what to light (a Callable)], ...] in the order they show.
static func due(scene: Control, run: RunState) -> Array[Array]:
	var out: Array[Array] = []
	var buys: Control = scene.get("_buys")
	out.append(["day_buys", func() -> Rect2: return _rect(buys)])
	if buys != null:
		for c: Node in buys.get_children():
			if c.is_queued_for_deletion() or not c.has_meta(&"buy_id"):
				continue
			var row := c as Control
			out.append(["buy_" + String(c.get_meta(&"buy_id")), func() -> Rect2: return _rect(row)])
		var opened: String = str(scene.get("_opened"))
		if opened != "":
			out.append(["buy_" + opened, func() -> Rect2: return _rect(_link(buys))])
	var start: Control = scene.get("_start")
	out.append(["day_start", func() -> Rect2: return _rect(start)])
	var hang: Control = scene.get("_hang")
	if run.night >= 2 and hang != null and hang.is_visible_in_tree():
		out.append(["hang_out", func() -> Rect2: return _rect(hang)])
	var left: Array[Array] = []
	for t: Array in out:
		if Tips.would_show(t[0]):
			left.append(t)
	return left


static func _rect(c: Control) -> Rect2:
	return c.get_global_rect() if c != null and is_instance_valid(c) and c.is_visible_in_tree() else Rect2()


## The "See all in the castle grounds." line.
static func _link(buys: Control) -> Control:
	for i: int in range(buys.get_child_count() - 1, -1, -1):
		var c: Node = buys.get_child(i)
		if not c.is_queued_for_deletion() and c is BaseButton and not c.has_meta(&"buy_id"):
			return c as Control
	return buys
