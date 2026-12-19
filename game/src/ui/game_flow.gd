## Autoload "Game": holds the current run and moves between screens. Also owns the pause menu
## (Esc / Start opens it on every screen but the title).
extends Node

## A setting changed (Settings key, e.g. "fight_speed", "auto_continue", "reduced_motion").
signal settings_changed(key: String)

const TITLE := "res://scenes/title.tscn"
const NEW_RUN := "res://scenes/new_run.tscn"
const DAY := "res://scenes/day.tscn"
const NIGHT := "res://scenes/night.tscn"
const RUN_END := "res://scenes/run_end.tscn"
const CASTLE := "res://scenes/castle.tscn"
const BOON := "res://scenes/boon.tscn"
const PAUSE := "res://scenes/pause_menu.tscn"
const HEROINES: Array[StringName] = [&"isolde", &"maren", &"greta", &"elodie", &"sera", &"wren", &"kes", &"astrid"]

var content: ContentSet
## What you keep between runs (user://profile.json).
var profile: Profile
var run: RunState
var night: NightState
## The player's settings (user://settings.json). Change them with set_setting(), which saves, applies and
## emits settings_changed.
var settings: Settings
## The fight speed setting (x1, x2, x4), kept as a property for the night screen.
var fight_speed: float:
	get:
		return settings.fight_speed() if settings != null else 1.0
	set(v):
		set_setting("fight_speed", v)
## Set by continue_run() when it played a fight you had quit in: finish_fight()'s answer plus "fight"
## (its number) and "night". The night screen can show it once and clear it. {} when none.
var resumed_result: Dictionary = {}

var _pause: Node
var _paid_run: RunState
var _save_queued: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	content = load("res://data/content.tres")
	settings = Settings.load_or_new()
	apply_settings()
	profile = Profile.load_or_new()
	_load_saved_run()
	get_tree().root.theme = Period.theme()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_flush_save()


# ---------------------------------------------------------------- settings (GDD section 10)

## Changes one setting: saves the file, applies it and emits settings_changed. No-op when unchanged.
func set_setting(key: String, value: Variant) -> void:
	if settings == null:
		settings = Settings.new()
	if not settings.set_value(key, value):
		return
	settings.save()
	apply_settings(key)
	settings_changed.emit(key)


## Puts settings into effect: window mode, volumes (Master, Music, SFX and Voice buses) and text size. Empty
## key: all of them (at start).
func apply_settings(key: String = "") -> void:
	if settings == null:
		return
	if (key == "" or key == "fullscreen") and DisplayServer.get_name() != "headless":
		var want: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED
		var now: DisplayServer.WindowMode = DisplayServer.window_get_mode()
		var is_full: bool = now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if is_full != settings.fullscreen():
			DisplayServer.window_set_mode(want)
	if key == "" or key.ends_with("_volume"):
		_set_bus(&"Master", settings.master_volume())
		_set_bus(&"Music", settings.music_volume())
		_set_bus(&"SFX", settings.sfx_volume())
		_set_bus(&"Voice", settings.voice_volume())
	if key == "" or key == "reduced_motion":
		Living.reduced = settings.reduced_motion()
	if key == "" or key == "text_size":
		Period.set_text_scale(settings.text_scale())
		if is_inside_tree():
			get_tree().root.theme = Period.theme()


## Sets a bus volume (0..1), making the Music, SFX and Voice buses (sent to Master) when they aren't there yet.
func _set_bus(bus: StringName, linear: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, &"Master")
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, linear)))


func has_run() -> bool:
	return run != null and not run.is_over()


## difficulty: -1 = Story, 0 = Normal, 1..5 = difficulty levels (RunState.difficulty).
func new_run(advisor: StringName, difficulty: int = RunState.NORMAL) -> void:
	run = RunState.new(content, int(Time.get_unix_time_from_system()), advisor, difficulty)
	run.use_castle(Castle.levels(profile), profile.castle_level)
	if settings is Settings and (settings as Settings).gear_every_run():
		run.gear_mode = CastleGear.FORCED_ON   # the gear test switch
	# A run opens in a fight: night 0, the first night, before the first day (GDD section 4).
	night = run.start_night()
	watch_run()
	goto(NIGHT)


## New run, from the title or the castle grounds. A run that is still going is only given up after a
## yes: "Give up your run on night N?" Yes pays its Renown, then the Start a run screen opens.
func ask_new_run(from: Node = null) -> ConfirmBox:
	if not has_run():
		if Tutorial.needed(profile):   # r3tut: a new player's first run is the tutorial run (or skip it)
			TutorialFlow.offer(from)   # r3tut
			return null   # r3tut
		if Tutorial.building(profile):   # r3tut: the build tutorial comes before run 1
			goto(CASTLE)   # r3tut
			return null   # r3tut
		goto(NEW_RUN)
		return null
	var q: String = "Give up your run on night %d? You still get its Renown." % run.night
	return ConfirmBox.ask(from, q, func() -> void:
		give_up_run()
		ask_new_run(from))   # r3tut: the tutorial checks above


## Ends the run that is going now: its Renown goes into the profile (Profile.add_run) and the save is gone.
func give_up_run() -> void:
	if not has_run():
		return
	_pay_run_end()
	run = null
	night = null


func start_night() -> void:
	night = run.start_night()
	watch_run()
	goto(NIGHT)


## After fight 5 (or when the castle falls): the boon pick (after the night 5 boss, or the small one after
## nights 2 and 7), the next day, or the run end screen.
func end_night() -> void:
	night = null
	if run is TutorialRun and run.is_over():   # r3tut: Isolde's Heart 1, then the run end
		TutorialFlow.end_night(get_tree().current_scene)   # r3tut
		return   # r3tut
	if run.is_over():
		goto(RUN_END)
	elif run.boon_pending:
		goto(BOON)
	else:
		goto(DAY)


# ---------------------------------------------------------------- saving (GDD section 10)

## Opens the saved run where it was: the boon pick, the night's prep, or the day. A fight you quit in
## is played to its end first (same board and seed, so the same result; no free retry), and its result
## is left in resumed_result.
func continue_run() -> void:
	if run == null:
		_load_saved_run()
	if run == null:
		return
	resumed_result = {}
	if night != null and night.fight_started and not night.is_over():
		_resolve_started_fight()
		if run.is_over():
			_on_run_changed()
			goto(RUN_END)
			return
	_drop_done_night()
	if night == null and run.night == 0 and not run.is_over():
		night = run.start_night()
		watch_run()
	if run.boon_pending:
		goto(BOON)
	elif night != null:
		goto(NIGHT)
	else:
		goto(DAY)


## Plays the fight that was in progress when the game was left (NightState.resolve_started_fight), with
## its bond for a win, and keeps the answer in resumed_result.
func _resolve_started_fight() -> void:
	var fight_no: int = night.fight
	var n: int = run.night
	var out: Dictionary = night.resolve_started_fight()
	if out.is_empty():
		return
	var res: Dictionary = (out["result"] as Dictionary).duplicate()
	if bool(res.get("won", false)):
		res["bond"] = Bond.fight_won(profile, run, Bond.ids_on_board(out["setup"]))
	res["fight"] = fight_no
	res["night"] = n
	resumed_result = res


## Where Continue goes, for the title: "Night 3, fight 2", "Day 4".
func continue_line() -> String:
	if not has_run():
		return "No run going"
	_drop_done_night()
	if run.boon_pending:
		return "Night %d: pick your boon" % run.boon_from_night
	if run.night == 0:
		return "Night 0, fight %d of %d" % [mini(night.fight, night.fights()) if night != null else 1, run.fights_in_night(0)]   # r3tut
	if night != null and night.fight_started:
		return "Night %d, back into fight %d" % [run.night, mini(night.fight, 5)]
	if night != null:
		return "Night %d, fight %d" % [run.night, mini(night.fight, 5)]
	return "The day before night %d" % run.night


## A night that's over (you quit on its last result) goes on to the day.
func _drop_done_night() -> void:
	if night != null and (night.is_over() or run.night_state != night):
		night = null


func _load_saved_run() -> void:
	if content == null:
		content = load("res://data/content.tres")
	var r: RunState = RunSave.load_run(content)
	if r == null:
		return
	run = r
	night = r.night_state if r.night_state != null and not r.night_state.is_over() else null
	watch_run()


## Saves the run after every change from now on (buy, sell, move, reroll, lock, day buy, fight
## result, night start and end). Pays Renown and deletes the save when the run ends.
func watch_run() -> void:
	if run == null:
		return
	if not run.changed.is_connected(_on_run_changed):
		run.changed.connect(_on_run_changed)
	if night != null and not night.changed.is_connected(_on_run_changed):
		night.changed.connect(_on_run_changed)
	_on_run_changed()


## Every change asks for a save; the run is written once, at the end of the frame (one write per action
## even when the night and the run both change).
func _on_run_changed() -> void:
	if run == null:
		return
	if run.is_over():
		_pay_bond_due()
		_pay_run_end()
		return
	if not _save_queued:
		_save_queued = true
		_flush_save.call_deferred()


## Writes the queued save now (also on quit).
func _flush_save() -> void:
	if not _save_queued:
		return
	_save_queued = false
	if run == null or run.is_over():
		return
	_pay_bond_due()
	RunSave.save(run)


## Bond from castle buys (the Champion's nights, the Dinner: RunState.bond_due), into the profile.
func _pay_bond_due() -> void:
	if run == null or run.bond_due.is_empty() or profile == null:
		return
	for id: StringName in run.bond_due:
		Bond.add(profile, run, id, int(run.bond_due[id]))
	run.bond_due.clear()
	profile.save()


## Run end: Renown into the profile, runs played / won, and the save is gone.
func _pay_run_end() -> void:
	if run == null or run == _paid_run:
		return
	_paid_run = run
	if run is TutorialRun:   # r3tut: no Renown and not a run played
		Tutorial.pay(profile)   # r3tut
	else:
		profile.add_run(run)
	RunSave.delete()


## Where a move to `path` really goes: a boon still to pick comes before the day, from any screen (Back
## to the wall on the castle grounds, Continue).
func route(path: String) -> String:
	if path == DAY and run != null and run.boon_pending and not run.is_over():
		return BOON
	return path


func goto(path: String) -> void:
	path = route(path)
	close_pause()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)


func quit_to_title() -> void:
	goto(TITLE)


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed("pause"):
		return
	var scene: Node = get_tree().current_scene
	if scene == null or scene.scene_file_path == TITLE:
		return
	get_viewport().set_input_as_handled()
	if _pause != null:
		close_pause()
	else:
		open_pause()


func open_pause() -> void:
	if _pause != null:
		return
	_pause = (load(PAUSE) as PackedScene).instantiate()
	get_tree().root.add_child(_pause)
	get_tree().paused = true


func close_pause() -> void:
	if _pause == null:
		return
	_pause.queue_free()
	_pause = null
	get_tree().paused = false
	# Focus goes back to the overlay on top (a Hang Out, a yes / no box), else to the screen.
	var top: Node = top_overlay()
	if top != null:
		top.call("restore_focus")
		return
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("restore_focus"):
		scene.call("restore_focus")


## The overlay laid last over the screen (group "focus_overlay"), or null.
func top_overlay() -> Node:
	var top: Node = null
	for n: Node in get_tree().get_nodes_in_group(&"focus_overlay"):
		var c := n as CanvasItem
		if c == null or c.is_queued_for_deletion() or not c.is_visible_in_tree() or not c.has_method("restore_focus"):
			continue
		top = n
	return top
