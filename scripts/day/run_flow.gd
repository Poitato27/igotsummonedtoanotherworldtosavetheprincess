## The full run between screens (GDD §3): partner pick -> [day ->] night -> "Run saved" -> day -> night ...
## -> run end. Holds the run while scenes change, and saves it: the run as it was at the start of the
## current day or night, plus that day's actions or that night's input log (so a load replays exactly).
## The free nights from the start menu ("Play a night", the tutorial) don't use this.
class_name RunFlow
extends RefCounted

const SAVE_PATH: String = "user://run_full.json"
const VERSION: int = 1
const NIGHT_SCENE: String = "res://scenes/night/night_screen.tscn"
const DAY_SCENE: String = "res://scenes/day/day_screen.tscn"
const MENU_SCENE: String = "res://scenes/menus/start_menu.tscn"

static var run: RunState
static var day: DayState
static var profile: Profile
## Tests turn this off so they never touch the player's files.
static var saving: bool = true
static var profile_path: String = Profile.PATH
static var save_path: String = SAVE_PATH
## Unlock Points the last finished run gave (the run-end screen shows them), and the free units it gave.
static var last_points: int = 0
static var last_free_units: Array[StringName] = []


static func active() -> bool:
	return run != null


static func content() -> ContentSet:
	return load("res://data/run1_content.tres")


static func day_content() -> DayContent:
	return load("res://data/day_content.tres")


static func meta() -> MetaContent:
	return load("res://data/meta/meta_content.tres")


## Starting perks the start menu offers for the next run with this partner (GDD §6).
static func open_starting_perks(p: Profile, partner: StringName, veteran: bool) -> Array[StartingPerkData]:
	var dc: DayContent = day_content()
	var next_run: int = dc.features.effective_run(p.runs_started + 1, veteran)
	return MetaRules.open_starting_perks(meta(), p, content().unit_by_id(partner), dc.config, next_run >= dc.features.level_up_from)


## Starts a new run and returns the scene to open (night 1 on run 1, else day 1).
## works_on = the run-start toggle "Castle Works: All / Off" (GDD §6).
static func new_run(partner: StringName, veteran: bool = false, seed: int = 0, perk: StringName = &"",
		difficulty: int = 0, easy: bool = false, works_on: bool = true, assist: Array[int] = []) -> String:
	profile = Profile.load_or_new(profile_path) if saving else Profile.new()
	_quit_saved_run()
	var s: int = seed if seed != 0 else int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	run = RunState.start(content(), day_content(), profile, partner, s, veteran)
	run.closed = MetaRules.closed_for(meta(), profile)
	var no_works: Dictionary[StringName, int] = {}
	run.set_castle_works(meta(), profile.works if works_on else no_works)
	run.bare = not works_on and not profile.works.is_empty()
	for p: StartingPerkData in open_starting_perks(profile, partner, veteran):
		if p.id == perk:
			run.set_starting_perk(p)
	MetaRules.set_difficulty(meta(), run, mini(difficulty, MetaRules.max_open_difficulty(meta(), profile, partner)), easy)
	# Assist [castle, enemy per mille, retry] (GDD §6): any of it puts the run on Normal.
	if assist.size() == 3 and (assist[0] > 0 or assist[1] != 1000 or assist[2] > 0):
		if run.difficulty >= 2:
			run.castle_max += meta().l2_castle_less
			run.castle_health += meta().l2_castle_less
		run.set_assist(assist[0], assist[1], assist[2])
	profile.runs_started += 1
	profile.story_next = false
	_save_profile()
	return _enter_phase()


## The scene for the run's current phase (the day, the night, or the run end, which the day screen shows).
static func _enter_phase() -> String:
	day = null
	match run.phase:
		RunState.Phase.DAY:
			day = DayState.new(run)
			save_day()
			return DAY_SCENE
		RunState.Phase.NIGHT:
			if not run.night_retried:
				run.keep_dawn_save()
			var o: NightOptions = NightOptions.from_dict(run.night_opts) if not run.night_opts.is_empty() else run.night_options()
			run.night_opts = o.to_dict()
			NightScreen.pending_options = o
			return NIGHT_SCENE
	_save_run_end()
	return DAY_SCENE


## The relic pick at the end of a night, then "Run saved".
static func pick_relic(id: StringName) -> void:
	if run.pick_relic(id):
		save_day()


static func pick_perk(id: StringName) -> void:
	if run.pick_perk(id):
		save_day()


## A chat played (or skipped): it won't wait for a dawn again; the Gallery keeps it.
static func mark_chat_seen(chat_key: String, pick: int = -1) -> void:
	if profile == null:
		profile = Profile.load_or_new(profile_path) if saving else Profile.new()
	if pick >= 0 and chat_key.ends_with("_heart2"):
		profile.remember_heart2(StringName(chat_key.trim_prefix("chat_").trim_suffix("_heart2")), pick)
		_save_profile()
	if chat_key != "" and not profile.seen_chats.has(chat_key):
		profile.seen_chats.append(chat_key)
		_save_profile()


## Start Night in the day screen.
static func start_night() -> String:
	var o: NightOptions = day.start_night()
	run.keep_dawn_save()
	day = null
	if profile != null:
		run.write_bonds(profile)
		_save_profile()
	NightScreen.pending_options = o
	_write({"version": VERSION, "run": run.to_dict()})
	return NIGHT_SCENE


## The night screen saves through here between fights.
static func save_night(ns: NightState) -> void:
	_write({"version": VERSION, "run": run.to_dict(), "night": SaveSystem.make_save(run.content, ns)})


static func save_day() -> void:
	if day != null:
		_write({"version": VERSION, "run": run.to_dict(), "day": day.to_dict()})


## The night is over: take what carries over, keep the bond on the profile, save ("Run saved").
static func night_over(ns: NightState) -> void:
	run.finish_night(ns)
	if run.is_over() and not run.won and ns.castle.is_fallen() and run.can_retry_night():
		# Assist: the night plays again from its start (GDD §6).
		run = run.retry_night()
		_write({"version": VERSION, "run": run.to_dict()})
		return
	if profile == null:
		profile = Profile.load_or_new(profile_path) if saving else Profile.new()
	run.write_bonds(profile)
	if run.is_over() and run.won:
		profile.runs_won += 1
		MetaRules.record_win(profile, run)
	if run.is_over():
		_award_points(false)
		run.arm_backups(profile)
		run.fold_memory(profile)
	_save_profile()
	if run.is_over():
		_save_run_end()
	else:
		_write({"version": VERSION, "run": run.to_dict()})


## After "Run saved. Good place to stop.": [Next Day].
static func next_scene() -> String:
	return _enter_phase()


## The run-end screen was closed: the run is done, the save goes.
static func close_run() -> void:
	run = null
	day = null
	if saving and FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)


static func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Loads the saved run. Returns the scene to open, or "" if there is no save or it can't be used.
static func continue_run() -> String:
	var d: Dictionary = SaveSystem.read(save_path)
	if d.is_empty() or int(d.get("version", 0)) != VERSION:
		return ""
	var cs: ContentSet = content()
	run = RunState.from_dict(cs, day_content(), d.get("run", {}))
	profile = Profile.load_or_new(profile_path) if saving else Profile.new()
	day = null
	last_points = int(d.get("points", 0))
	last_free_units.clear()
	for x: Variant in d.get("free_units", []):
		last_free_units.append(StringName(str(x)))
	if run.phase == RunState.Phase.DAY:
		day = DayState.restore(run, d.get("day", {}))
		return DAY_SCENE
	if run.phase == RunState.Phase.NIGHT and d.has("night"):
		var ns: NightState = SaveSystem.restore(cs, d["night"])
		if ns == null:
			return ""
		NightScreen.pending_state = ns
		return NIGHT_SCENE
	return _enter_phase()


static func _save_run_end() -> void:
	_write({"version": VERSION, "run": run.to_dict(), "over": true, "points": last_points,
		"free_units": last_free_units.map(func(x: StringName) -> String: return String(x))})


## The run is over: Unlock Points (and on run 1 the 2 free units) go to the profile (GDD §6).
static func _award_points(quit: bool) -> void:
	var before: Array[StringName] = profile.free_units.duplicate()
	last_points = MetaRules.finish_run(meta(), profile, run, quit)
	last_free_units = profile.free_units.filter(func(x: StringName) -> bool: return not before.has(x))


## Starting a new run while one is saved and not over: that run counts as a loss, with no floor (GDD §6).
static func _quit_saved_run() -> void:
	if not saving or not FileAccess.file_exists(save_path):
		return
	var d: Dictionary = SaveSystem.read(save_path)
	if d.is_empty() or int(d.get("version", 0)) != VERSION or bool(d.get("over", false)):
		return
	var old: RunState = RunState.from_dict(content(), day_content(), d.get("run", {}))
	var keep: RunState = run
	run = old
	_award_points(true)
	run.fold_memory(profile)
	run = keep
	DirAccess.remove_absolute(save_path)


static func save_profile() -> void:
	_save_profile()


static func _save_profile() -> void:
	if saving and profile != null:
		profile.save(profile_path)


static func _write(d: Dictionary) -> void:
	if saving:
		SaveSystem.write(save_path, d)
