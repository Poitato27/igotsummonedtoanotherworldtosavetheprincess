## Autoload "Game": holds the current run and moves between screens. Also owns the pause menu
## (Esc / Start opens it on every screen but the title).
extends Node

const TITLE := "res://scenes/title.tscn"
const NEW_RUN := "res://scenes/new_run.tscn"
const DAY := "res://scenes/day.tscn"
const NIGHT := "res://scenes/night.tscn"
const RUN_END := "res://scenes/run_end.tscn"
const CASTLE := "res://scenes/castle.tscn"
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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	content = load("res://data/content.tres")
	profile = Profile.load_or_new()
	get_tree().root.theme = Period.theme()


func has_run() -> bool:
	return run != null and not run.is_over()


func new_run(advisor: StringName, story_mode: bool) -> void:
	run = RunState.new(content, int(Time.get_unix_time_from_system()), advisor, story_mode)
	run.use_castle(Castle.levels(profile), profile.castle_level)
	night = null
	fights_won = 0
	goto(DAY)


func start_night() -> void:
	night = run.start_night()
	goto(NIGHT)


## After fight 5 (or when the castle falls): the next day, or the run end screen.
func end_night() -> void:
	night = null
	if run.has_method("end_night"):
		run.call("end_night")
	goto(RUN_END if run.is_over() else DAY)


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
