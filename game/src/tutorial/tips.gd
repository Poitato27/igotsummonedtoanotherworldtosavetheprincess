## First-time tips (GDD section 7): one at a time on the real screen. The thing a tip is about is lit, the
## rest dims, and one sentence explains it; any press goes on. Each tip shows once per profile
## (Profile.tips_seen), and every tip you've seen is listed on the title's Tips page.
## The words are in data/text/tips.json so the writer can change them.
##   Tips.show(self, "bench", rect_or_control_or_callable)
## A tip asked for while another is up waits its turn. Tips only show for a guided profile (Profile.guided,
## a new player); profiles made in code (tests) never see them.
class_name Tips
extends RefCounted

const PATH := "res://data/text/tips.json"

## Off: no tip shows for anyone (dev tools).
static var enabled: bool = true
## Test hook: the profile tips read and write (else Game.profile).
static var profile_override: Profile

static var _data: Dictionary = {}
## Waiting tips: [host (Node), id (String), target (Variant)].
static var _queue: Array[Array] = []
static var _layer: TipLayer


# ---------------------------------------------------------------- the words

static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			_data = d
	return _data


static func _tips() -> Dictionary:
	var t: Variant = data().get("tips", {})
	return t if t is Dictionary else {}


## Every tip id, in the file's order.
static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _tips():
		out.append(str(k))
	return out


static func text(id: String) -> String:
	var t: Variant = _tips().get(id, {})
	return str((t as Dictionary).get("text", "")) if t is Dictionary else ""


## The tip's short name, for the Tips page.
static func title(id: String) -> String:
	var t: Variant = _tips().get(id, {})
	return str((t as Dictionary).get("name", id)) if t is Dictionary else id


## A tutorial line from the file ("offer", "end_title", ...), with {key} filled from `fill`.
static func line(key: String, fill: Dictionary = {}) -> String:
	var t: Variant = data().get("tutorial", {})
	var s: String = str((t as Dictionary).get(key, "")) if t is Dictionary else ""
	for k: Variant in fill:
		s = s.replace("{%s}" % str(k), str(fill[k]))
	return s


# ---------------------------------------------------------------- seen

static func profile() -> Profile:
	if profile_override != null:
		return profile_override
	var tree := Engine.get_main_loop() as SceneTree
	var g: Node = tree.root.get_node_or_null(^"Game") if tree != null else null
	var p: Variant = g.get("profile") if g != null else null
	return p if p is Profile else null


## Tips show for this player now.
static func on() -> bool:
	var p: Profile = profile()
	return enabled and p != null and p.guided


static func seen(id: String) -> bool:
	var p: Profile = profile()
	return p != null and p.tips_seen.has(id)


## Marks a tip seen without showing it (the build tutorial teaches some buys itself).
static func mark(id: String) -> void:
	var p: Profile = profile()
	if p == null or p.tips_seen.has(id):
		return
	p.tips_seen.append(id)
	p.save()


## Tips this player has seen, in the file's order: [[name, text], ...]. For the Tips page.
static func seen_list() -> Array[Array]:
	var out: Array[Array] = []
	for id: String in ids():
		if seen(id):
			out.append([title(id), text(id)])
	return out


## True when the tip would show now (on, not seen, not waiting already).
static func would_show(id: String) -> bool:
	if not on() or seen(id) or text(id) == "":
		return false
	for q: Array in _queue:
		if q[1] == id:
			return false
	return true


# ---------------------------------------------------------------- showing

## Shows a tip the first time: lit `target` (a Control, a Rect2 on screen, a Callable that returns either,
## or null for no light), over `host`. Returns true when it shows now or later.
static func show(host: Node, id: String, target: Variant = null) -> bool:
	if host == null or not would_show(id):
		return false
	_queue.append([host, id, target])
	_pump.call_deferred()
	return true


## A tip is on the screen now.
static func showing() -> bool:
	return _layer != null and is_instance_valid(_layer) and not _layer.is_queued_for_deletion()


## Something is up or waiting.
static func busy() -> bool:
	return showing() or not _queue.is_empty()


static func _pump() -> void:
	if showing():
		return
	_layer = null
	while not _queue.is_empty():
		var q: Array = _queue.pop_front()
		if not is_instance_valid(q[0]):
			continue
		var host: Node = q[0]
		if not host.is_inside_tree() or host.is_queued_for_deletion():
			continue
		var id: String = q[1]
		if seen(id):
			continue
		mark(id)
		_layer = TipLayer.open(host, text(id), _rect_of(q[2]))
		_layer.closed.connect(func() -> void:
			_layer = null
			_pump.call_deferred()
			# the screen may have the next tip ready (it has a tips_next())
			if _queue.is_empty() and is_instance_valid(host) and host.has_method("tips_next"):
				host.call_deferred("tips_next"))
		return


## Clears every waiting tip and closes the one on the screen (screen changes, tests).
static func clear() -> void:
	_queue.clear()
	if showing():
		_layer.close()
	_layer = null


static func _rect_of(target: Variant) -> Rect2:
	var t: Variant = target
	if t is Callable:
		t = (t as Callable).call()
	if t is Control and is_instance_valid(t) and (t as Control).is_visible_in_tree():
		return (t as Control).get_global_rect()
	if t is Rect2:
		return t
	return Rect2()
