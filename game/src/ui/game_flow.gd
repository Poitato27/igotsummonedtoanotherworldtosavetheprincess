## Autoload "Game": holds the current run and moves between screens. Also owns the pause menu
## (Esc / Start opens it on every screen but the title).
extends Node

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
## Settings that live for the session (no save file yet).
var fight_speed: float = 1.0
## Fights won this run (for the run end screen).
var fights_won: int = 0

var _pause: Node
var _paid_run: RunState


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	content = load("res://data/content.tres")
	profile = Profile.load_or_new()
	_load_saved_run()
	get_tree().root.theme = Period.theme()


func has_run() -> bool:
	return run != null and not run.is_over()


## difficulty: -1 = Story, 0 = Normal, 1..5 = difficulty levels (RunState.difficulty).
func new_run(advisor: StringName, difficulty: int = RunState.NORMAL) -> void:
	run = RunState.new(content, int(Time.get_unix_time_from_system()), advisor, difficulty)
	run.use_castle(Castle.levels(profile), profile.castle_level)
	fights_won = 0
	# A run opens in a fight: night 0, the first night, before the first day (GDD section 4).
	night = run.start_night()
	watch_run()
	goto(NIGHT)


func start_night() -> void:
	night = run.start_night()
	watch_run()
	goto(NIGHT)


## After fight 5 (or when the castle falls): the boon pick after the night 5 boss, the next day, or
## the run end screen.
func end_night() -> void:
	night = null
	if run.has_method("end_night"):
		run.call("end_night")
	if run.is_over():
		goto(RUN_END)
	elif run.boon_pending:
		goto(BOON)
	else:
		goto(DAY)


# ---------------------------------------------------------------- saving (GDD section 10)

## Opens the saved run where it was: the boon pick, the night's prep (a fight in progress starts
## again from its prep), or the day.
func continue_run() -> void:
	if run == null:
		_load_saved_run()
	if run == null:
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


## Where Continue goes, for the title: "Night 3 · fight 2", "Night 4 · day".
func continue_line() -> String:
	if not has_run():
		return "No run going"
	_drop_done_night()
	if run.boon_pending:
		return "Night 5 · boon"
	if run.night == 0:
		return "First night · fight %d of %d" % [mini(night.fight, night.fights()) if night != null else 1, RunState.FIRST_NIGHT_FIGHTS]
	if night != null:
		return "Night %d · fight %d" % [run.night, mini(night.fight, 5)]
	return "Night %d · day" % run.night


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
	fights_won = r.fights_won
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


func _on_run_changed() -> void:
	if run == null:
		return
	if run.is_over():
		_pay_run_end()
		return
	RunSave.save(run)


## Run end: Renown into the profile, runs played / won, and the save is gone.
func _pay_run_end() -> void:
	if run == null or run == _paid_run:
		return
	_paid_run = run
	profile.add_run(run)
	RunSave.delete()


func goto(path: String) -> void:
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
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("restore_focus"):
		scene.call("restore_focus")
