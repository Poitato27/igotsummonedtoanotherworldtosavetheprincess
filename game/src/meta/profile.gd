## What you keep between runs (GDD sections 4 and 10): Renown, castle and building levels, bonds, hearts,
## run counts. Saved to user://profile.json. The Game autoload holds the one in use: Game.profile.
## Call save() after every change.
class_name Profile
extends RefCounted

const PATH := "user://profile.json"
const VERSION: int = 1

var renown: int = 0
## 1..5
var castle_level: int = 1
## Building id -> level (0 = not built). The Keep starts at 1.
var buildings: Dictionary = {&"keep": 1}
## Unit id -> bond points.
var bond: Dictionary = {}
## Heroine id -> hearts seen (0..5).
var hearts_seen: Dictionary = {}
## Heroine id -> hearts earned but not played yet.
var hearts_ready: Dictionary = {}
var runs_won: int = 0
var runs_played: int = 0
## The highest night any run reached (10 for a won run). "Reach night 4 once" opens castle level 2.
var best_night: int = 0
var tutorial_done: bool = false
## Highest difficulty level opened by wins (GDD section 6): 0 = none yet. A win on Normal opens 1, a win on
## level N opens N + 1. Levels 2 and up also need castle level 4 (difficulty_is_open()).
var difficulty_open: int = 0
## Where save() writes. Tests point this somewhere else.
var path: String = PATH


static func load_or_new(p_path: String = PATH) -> Profile:
	var p := Profile.new()
	p.path = p_path
	if not FileAccess.file_exists(p_path):
		return p
	var f := FileAccess.open(p_path, FileAccess.READ)
	if f == null:
		return p
	var json := JSON.new()
	if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
		p.from_dict(json.data)
	return p


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Profile: can't write %s" % path)
		return
	f.store_string(JSON.stringify(to_dict(), "\t"))


func building_level(id: StringName) -> int:
	return int(buildings.get(id, 0))


## A run ended: its Renown, and one more run played (and won). Saves.
func add_run(r: RunState) -> void:
	renown += r.renown_earned()
	runs_played += 1
	best_night = maxi(best_night, RunState.NIGHTS if r.won() else r.night)
	if r.won():
		runs_won += 1
		if r.difficulty >= RunState.NORMAL:
			difficulty_open = clampi(maxi(difficulty_open, r.difficulty + 1), 0, RunState.MAX_DIFFICULTY)
	save()


## Castle level that levels 2-5 need.
const DIFFICULTY_CASTLE_LEVEL: int = 4


## Story and Normal are always open; level N once it's opened by a win (and castle level 4 for 2+).
func difficulty_is_open(level: int) -> bool:
	if level <= RunState.NORMAL:
		return level >= RunState.STORY
	if level > RunState.MAX_DIFFICULTY or level > difficulty_open:
		return false
	return level < 2 or castle_level >= DIFFICULTY_CASTLE_LEVEL


## How to open a locked level, for the Start a run screen ("" when it's open).
func difficulty_lock_text(level: int) -> String:
	if difficulty_is_open(level):
		return ""
	if level > difficulty_open:
		if level == 1:
			return "Win a run on Normal to open"
		return "Win on level %d to open" % (level - 1)
	return "Needs castle level %d" % DIFFICULTY_CASTLE_LEVEL


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"renown": renown,
		"castle_level": castle_level,
		"buildings": _out(buildings),
		"bond": _out(bond),
		"hearts_seen": _out(hearts_seen),
		"hearts_ready": _out(hearts_ready),
		"runs_won": runs_won,
		"runs_played": runs_played,
		"best_night": best_night,
		"tutorial_done": tutorial_done,
		"difficulty_open": difficulty_open,
	}


func from_dict(d: Dictionary) -> void:
	renown = int(d.get("renown", 0))
	castle_level = clampi(int(d.get("castle_level", 1)), 1, 5)
	buildings = _in(d.get("buildings", {}))
	if not buildings.has(&"keep"):
		buildings[&"keep"] = 1
	bond = _in(d.get("bond", {}))
	hearts_seen = _in(d.get("hearts_seen", {}))
	hearts_ready = _in(d.get("hearts_ready", {}))
	runs_won = int(d.get("runs_won", 0))
	runs_played = int(d.get("runs_played", 0))
	best_night = clampi(int(d.get("best_night", 0)), 0, RunState.NIGHTS)
	tutorial_done = bool(d.get("tutorial_done", false))
	difficulty_open = clampi(int(d.get("difficulty_open", 0)), 0, RunState.MAX_DIFFICULTY)


## StringName -> int for JSON (keys become String).
static func _out(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in src:
		out[String(k)] = int(src[k])
	return out


## JSON keys back to StringName, numbers back to int.
static func _in(src: Variant) -> Dictionary:
	var out: Dictionary = {}
	if src is Dictionary:
		for k: Variant in src:
			out[StringName(str(k))] = int(src[k])
	return out
