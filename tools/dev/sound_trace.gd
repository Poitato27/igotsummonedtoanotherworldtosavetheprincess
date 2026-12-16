## Plays the tutorial night by script, headless, and prints every sound that starts, with the time.
## A quick way to check the sound hooks without listening:
##   godot --headless --path . -s tools/dev/sound_trace.gd
extends SceneTree

var _t0: int = 0
var _counts: Dictionary[String, int] = {}


func _initialize() -> void:
	_run.call_deferred()


func _on_played(id: String) -> void:
	_counts[id] = _counts.get(id, 0) + 1
	if _counts[id] <= 3:
		print("%6.2f s  %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, id])


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	var am: Node = root.get_node("AudioManager")
	am.played.connect(_on_played)
	NightScreen.saving = false
	var menu: Node = (load("res://scenes/menus/start_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(10)
	menu.queue_free()
	NightScreen.pending_options = Tutorial.options()
	var ns: NightScreen = (load("res://scenes/night/night_screen.tscn") as PackedScene).instantiate()
	root.add_child(ns)
	await _frames(10)
	ns._enter_prep()
	await _frames(5)
	ns._tutor_next()
	ns._tutor_next()
	for slot: int in 3:
		ns.prep.point_at_shop(slot)
		ns.prep.confirm()
		await _frames(3)
	ns._tutor_next()
	ns.prep.reroll()
	await _frames(3)
	ns._start_fight()
	var guard: int = 0
	while ns.mode == NightScreen.Mode.FIGHT and guard < 6000:
		await process_frame
		guard += 1
	await _frames(5)
	print("--- counts (only the first 3 of each are listed above)")
	var keys: Array[String] = _counts.keys()
	keys.sort()
	for k: String in keys:
		print("%-12s %d" % [k, _counts[k]])
	quit()
