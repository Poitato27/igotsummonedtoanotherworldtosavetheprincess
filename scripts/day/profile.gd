## Your profile (GDD §6, §7): kept between runs, never lost. Bond points per unit and the run count.
## Saved to user://profile.json. A lost run keeps its bond too.
class_name Profile
extends RefCounted

const PATH: String = "user://profile.json"

## Runs started so far (the next run is runs_started + 1).
var runs_started: int = 0
var runs_won: int = 0
## Bond points per unit id (all time).
var bonds: Dictionary[StringName, int] = {}
## One-line tips already shown (GDD §5: each tip shows once; all are on the Tips page later).
var tips_seen: PackedStringArray = PackedStringArray()
## Partner text lines already played (no repeat until every line of that kind in her set played, D65).
var lines_played: PackedStringArray = PackedStringArray()
## Bosses you have fought at least once (skip to result is off the first time).
var bosses_met: PackedStringArray = PackedStringArray()
## Chats (and their scenes) already played, by chats.csv key. Others that are open wait for a dawn.
var seen_chats: PackedStringArray = PackedStringArray()
## Romance options whose Heart 3 challenge is done (it saves).
var heart3_done: Array[StringName] = []
## Heart 3 backup (GDD §7): romance options that reached 60 points in an earlier run without the challenge.
## One later run with her as partner that wins 4+ fights with her on the board opens Heart 3 anyway.
var heart3_armed: Array[StringName] = []
## Heart 5 (GDD §7): romance options whose Heart 5 condition is met, and the two counters (they count only
## after Heart 4): boss wins with her on the board, and runs with her as partner that reached night 4.
var heart5_done: Array[StringName] = []
## Outfit picked in the Gallery per unit (GDD §7 bond rewards): 0 = first outfit, 1 = the Step 2 outfit.
var outfits: Dictionary[StringName, int] = {}
var heart5_boss_wins: Dictionary[StringName, int] = {}
var heart5_partner_runs: Dictionary[StringName, int] = {}
## Unlock Points to spend (GDD §6), unlocks bought (UnlockData ids), the free units from run 1,
## all points ever earned, and Title points (points earned after everything is bought).
var unlock_points: int = 0
var unlocked: PackedStringArray = PackedStringArray()
var free_units: Array[StringName] = []
## Castle Works ranks bought (GDD §6), by CastleWorkData id.
var works: Dictionary[StringName, int] = {}
var points_earned: int = 0
var title_points: int = 0
## Highest difficulty level beaten per partner (GDD §6; 0 = a win on Normal). Missing = never won with her.
var best_difficulty: Dictionary[StringName, int] = {}
## The player took the "Next run with Story help?" offer: the start menu starts on Story.
var story_next: bool = false
## Wins with Castle Works off ("Bare" mark, GDD §6): "partner:level".
var bare_wins: PackedStringArray = PackedStringArray()
## What each romance option remembers (GDD §7): {unit: {"asks": {template: n}, "worries": {night_effect: n},
## "h2": reply picked in her Heart 2 chat (0 or 1)}}. Plain strings so it saves as JSON.
var heart_memory: Dictionary = {}


## The outfit to show for this unit (0 = first). The Step 2 outfit only once Step 2 is open.
func outfit(id: StringName) -> int:
	return outfits.get(id, 0)


func bond(id: StringName) -> int:
	return bonds.get(id, 0)


## Counts one ask done ("asks") or one worry heard ("worries") with this unit.
func remember(unit: StringName, kind: String, what: String) -> void:
	if unit == &"" or what == "":
		return
	var m: Dictionary = heart_memory.get(String(unit), {})
	var c: Dictionary = m.get(kind, {})
	c[what] = int(c.get(what, 0)) + 1
	m[kind] = c
	heart_memory[String(unit)] = m


## Keeps your reply in her Heart 2 chat (only the first time it plays).
func remember_heart2(unit: StringName, pick: int) -> void:
	var m: Dictionary = heart_memory.get(String(unit), {})
	if not m.has("h2"):
		m["h2"] = pick
		heart_memory[String(unit)] = m


func to_dict() -> Dictionary:
	var b: Dictionary = {}
	for k: StringName in bonds:
		b[String(k)] = bonds[k]
	return {"runs_started": runs_started, "runs_won": runs_won, "bonds": b, "tips_seen": Array(tips_seen), "lines_played": Array(lines_played), "bosses_met": Array(bosses_met),
		"seen_chats": Array(seen_chats), "heart3_done": heart3_done.map(func(x: StringName) -> String: return String(x)),
		"heart3_armed": heart3_armed.map(func(x: StringName) -> String: return String(x)),
		"unlock_points": unlock_points, "unlocked": Array(unlocked),
		"free_units": free_units.map(func(x: StringName) -> String: return String(x)),
		"points_earned": points_earned, "title_points": title_points, "works": _keys_to_str(works),
		"best_difficulty": _keys_to_str(best_difficulty), "bare_wins": Array(bare_wins), "story_next": story_next,
		"heart5_done": heart5_done.map(func(x: StringName) -> String: return String(x)),
		"heart5_boss_wins": _keys_to_str(heart5_boss_wins), "heart5_partner_runs": _keys_to_str(heart5_partner_runs),
		"outfits": _keys_to_str(outfits), "heart_memory": heart_memory}


static func from_dict(d: Dictionary) -> Profile:
	var p := Profile.new()
	p.runs_started = int(d.get("runs_started", 0))
	p.runs_won = int(d.get("runs_won", 0))
	p.tips_seen = PackedStringArray(d.get("tips_seen", []))
	p.lines_played = PackedStringArray(d.get("lines_played", []))
	p.bosses_met = PackedStringArray(d.get("bosses_met", []))
	p.seen_chats = PackedStringArray(d.get("seen_chats", []))
	for x: Variant in d.get("heart3_done", []):
		p.heart3_done.append(StringName(str(x)))
	for x: Variant in d.get("heart3_armed", []):
		p.heart3_armed.append(StringName(str(x)))
	p.unlock_points = int(d.get("unlock_points", 0))
	p.unlocked = PackedStringArray(d.get("unlocked", []))
	for x: Variant in d.get("free_units", []):
		p.free_units.append(StringName(str(x)))
	p.points_earned = int(d.get("points_earned", 0))
	var wk: Dictionary = d.get("works", {})
	for k: Variant in wk:
		p.works[StringName(str(k))] = int(wk[k])
	p.title_points = int(d.get("title_points", 0))
	p.bare_wins = PackedStringArray(d.get("bare_wins", []))
	p.story_next = bool(d.get("story_next", false))
	var bd: Dictionary = d.get("best_difficulty", {})
	for k: Variant in bd:
		p.best_difficulty[StringName(str(k))] = int(bd[k])
	for x: Variant in d.get("heart5_done", []):
		p.heart5_done.append(StringName(str(x)))
	var hb: Dictionary = d.get("heart5_boss_wins", {})
	for k: Variant in hb:
		p.heart5_boss_wins[StringName(str(k))] = int(hb[k])
	var hp: Dictionary = d.get("heart5_partner_runs", {})
	for k: Variant in hp:
		p.heart5_partner_runs[StringName(str(k))] = int(hp[k])
	var of: Dictionary = d.get("outfits", {})
	for k: Variant in of:
		p.outfits[StringName(str(k))] = int(of[k])
	p.heart_memory = (d.get("heart_memory", {}) as Dictionary).duplicate(true)
	var b: Dictionary = d.get("bonds", {})
	for k: Variant in b:
		p.bonds[StringName(str(k))] = int(b[k])
	return p


static func _keys_to_str(x: Dictionary[StringName, int]) -> Dictionary:
	var o: Dictionary = {}
	for k: StringName in x:
		o[String(k)] = x[k]
	return o


static func load_or_new(path: String = PATH) -> Profile:
	return from_dict(SaveSystem.read(path))


func save(path: String = PATH) -> bool:
	return SaveSystem.write(path, to_dict())
