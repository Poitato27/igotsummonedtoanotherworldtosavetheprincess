## What you keep between runs (GDD sections 4 and 10): Renown, castle and building levels, bonds, hearts,
## run counts. Saved to user://profile.json. The Game autoload holds the one in use: Game.profile.
## Call save() after every change. Saves are safe from crashes (SafeFile: temp file, rename, a .bak to fall
## back on).
class_name Profile
extends RefCounted

const PATH := "user://profile.json"
## 2: normal_wins and the run history.
const VERSION: int = 2
## Runs kept in run_history.
const HISTORY: int = 10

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
## Runs won on Normal or harder (Story wins don't count): castle level 4 needs one (GDD section 6).
var normal_wins: int = 0
## The last HISTORY runs, newest first: {"seed": String, "advisor": String, "difficulty": int, "won": bool,
## "night": int, "renown": int, "renown_rows": Array, "log": RunState.night_log}. last_run() is the newest.
var run_history: Array[Dictionary] = []
## The highest night any run reached (10 for a won run). "Reach night 4 once" opens castle level 2.
var best_night: int = 0
## The tutorial run is played (or skipped). GDD section 7.
var tutorial_done: bool = false
# r3tut: the guided start (GDD section 7). guided: this profile gets the tutorial, the tips and the paced buys.
# True for a new player (load_or_new with no file); false for profiles made in code (tests) and for players
# from before the tutorial. castle_built: the build tutorial is done (the Barracks, Bank and Training Field
# stand). tips_seen: tip ids already shown (Tips). buys_open: building buys a guided player can use (Pacing).
# pace: what Pacing opened in the run going now: {"run": seed, "count": int, "night": int}.
var guided: bool = false
var castle_built: bool = true
var tips_seen: Array[String] = []
var buys_open: Array[String] = []
var pace: Dictionary = {}
## Highest difficulty level opened by wins (GDD section 6): 0 = none yet. A win on Normal opens 1, a win on
## level N opens N + 1. Levels 2 and up also need castle level 4 (difficulty_is_open()).
var difficulty_open: int = 0
## Where save() writes. Tests point this somewhere else.
var path: String = PATH


static func load_or_new(p_path: String = PATH) -> Profile:
	var p := Profile.new()
	p.path = p_path
	var data: Variant = SafeFile.read_json(p_path)
	if data is Dictionary:
		var d: Dictionary = data
		if int(d.get("version", 1)) > VERSION:
			push_warning("Profile: %s is from a newer build (version %d)" % [p_path, int(d.get("version", 1))])
		p.from_dict(d)
	else:   # r3tut: a new player gets the guided start
		p.guided = true
		p.castle_built = false
	return p


func save() -> void:
	SafeFile.write_json(path, to_dict(), "\t")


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
			normal_wins += 1
			difficulty_open = clampi(maxi(difficulty_open, r.difficulty + 1), 0, RunState.MAX_DIFFICULTY)
	var rows: Array = []
	for row: Dictionary in r.renown_rows():
		rows.append({"label": row["label"], "value": row["value"]})
	run_history.push_front({"seed": str(r.run_seed), "advisor": String(r.advisor), "difficulty": r.difficulty,
			"won": r.won(), "night": r.night, "renown": r.renown_earned(), "renown_rows": rows,
			"log": r.night_log.duplicate(true)})
	while run_history.size() > HISTORY:
		run_history.pop_back()
	save()


## The run that ended last (run_history's newest), or {} before the first.
func last_run() -> Dictionary:
	return run_history[0] if not run_history.is_empty() else {}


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
		return "Win on Danger %d to open" % (level - 1)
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
		"normal_wins": normal_wins,
		"run_history": run_history.duplicate(true),
		"best_night": best_night,
		"tutorial_done": tutorial_done,
		"difficulty_open": difficulty_open,
		"guided": guided, "castle_built": castle_built, "tips_seen": tips_seen.duplicate(),   # r3tut
		"buys_open": buys_open.duplicate(), "pace": pace.duplicate(),   # r3tut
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
	# Profiles from before normal_wins: a won run that opened difficulty 1 was on Normal or harder.
	normal_wins = int(d.get("normal_wins", 1 if int(d.get("difficulty_open", 0)) >= 1 else 0))
	run_history = []
	var hist: Variant = d.get("run_history", [])
	if hist is Array:
		for h: Variant in hist:
			if h is Dictionary and run_history.size() < HISTORY:
				run_history.append(_history_in(h))
	best_night = clampi(int(d.get("best_night", 0)), 0, RunState.NIGHTS)
	tutorial_done = bool(d.get("tutorial_done", false))
	difficulty_open = clampi(int(d.get("difficulty_open", 0)), 0, RunState.MAX_DIFFICULTY)
	# r3tut: players from before the tutorial (runs played) are past it; a saved profile with no runs yet
	# still gets the guided start.
	var fresh: bool = runs_played == 0 and not tutorial_done
	guided = bool(d.get("guided", fresh))
	castle_built = bool(d.get("castle_built", not fresh))
	if not d.has("guided") and runs_played > 0:
		tutorial_done = true
	tips_seen = []
	for t: Variant in d.get("tips_seen", []):
		tips_seen.append(str(t))
	buys_open = []
	for b: Variant in d.get("buys_open", []):
		buys_open.append(str(b))
	var pc: Variant = d.get("pace", {})
	pace = {}
	if pc is Dictionary and not (pc as Dictionary).is_empty():
		pace = {"run": str(pc.get("run", "")), "count": int(pc.get("count", 0)), "night": int(pc.get("night", 0)), "id": str(pc.get("id", ""))}


static func _history_in(h: Dictionary) -> Dictionary:
	var rows: Array = []
	var src: Variant = h.get("renown_rows", [])
	if src is Array:
		for row: Variant in src:
			if row is Dictionary:
				rows.append({"label": str(row.get("label", "")), "value": int(row.get("value", 0))})
	return {"seed": str(h.get("seed", "")), "advisor": str(h.get("advisor", "")), "difficulty": int(h.get("difficulty", 0)),
			"won": bool(h.get("won", false)), "night": int(h.get("night", 0)), "renown": int(h.get("renown", 0)),
			"renown_rows": rows, "log": RunState.log_in(h.get("log", []))}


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
