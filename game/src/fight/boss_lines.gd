## Words for the boss moments (GDD section 5, "Bosses"): the boss card before a boss fight, the line on a
## lost boss fight, and Lord Malgrave's line before each boss fight and before the Final stand.
##
## Reads data/text/boss_lines.json when it is there, and falls back to the built-in lines below for any
## text it doesn't have (or when the file is missing). The file:
##
##     {"bosses": {"<boss id>": {"rule": "...", "answer": "...", "loss": "..."}},
##      "malgrave": {"<boss id>": ["...", "..."], "final_stand": ["..."]}}
##
## Boss ids are the unit ids: brannoc, vex, malgrave. A value can be one text or a list of texts; with a
## list, pick() takes one by a number the caller gives (the run seed), so it stays the same on a reload.
class_name BossLines
extends RefCounted

const PATH: String = "res://data/text/boss_lines.json"

const FALLBACK: Dictionary = {
	"bosses": {
		"brannoc": {
			"rule": "At the start he charges, pushes your front row back one hex and stuns it for 1 second.",
			"answer": "Put units with lots of health in front, and keep your healers behind them.",
			"loss": "Brannoc's charge broke your front row.",
		},
		"vex": {
			"rule": "Every 6 seconds she disappears and comes back behind your weakest unit in the back row.",
			"answer": "Keep a strong fighter near your back row, so she can't pick it off alone.",
			"loss": "Vex picked off your back row one by one.",
		},
		"malgrave": {
			"rule": "At half health he calls two elite guards and gets a shield of 20% of his health.",
			"answer": "Kill the guards fast, and keep your big spells for the second half.",
			"loss": "Malgrave's guards held the line until he won.",
		},
	},
	"malgrave": {
		"brannoc": ["Brannoc will open your gates for me. Try to keep up."],
		"vex": ["Vex hunts best in the dark. Lucky for her, it's always dark here."],
		"malgrave": ["So you made it to my door. Let's see how long your walls last."],
		"final_stand": ["Still standing? Then I'll knock it down myself."],
	},
}

static var _data: Variant = null


static func _file() -> Dictionary:
	if _data == null:
		_data = {}
		if FileAccess.file_exists(PATH):
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if j is Dictionary:
				_data = j
	return _data


## Drops the cached file (tests).
static func reload() -> void:
	_data = null


static func _lookup(src: Dictionary, group: String, id: String, key: String) -> Variant:
	var g: Variant = src.get(group)
	if not g is Dictionary:
		return null
	var e: Variant = (g as Dictionary).get(id)
	if key == "":
		return e
	if not e is Dictionary:
		return null
	return (e as Dictionary).get(key)


static func _text(v: Variant, n: int) -> String:
	if v is String:
		return v
	if v is Array and not (v as Array).is_empty():
		var a: Array = v
		var s: Variant = a[posmod(n, a.size())]
		return s if s is String else ""
	return ""


## One text: from the file if it has one, else the built-in line. "" if neither has it.
static func pick(group: String, id: String, key: String = "", n: int = 0) -> String:
	var t: String = _text(_lookup(_file(), group, id, key), n)
	if t == "":
		t = _text(_lookup(FALLBACK, group, id, key), n)
	return t


## The boss's rule in one line (the boss card).
static func rule(boss: UnitData) -> String:
	return pick("bosses", String(boss.id), "rule") if boss != null else ""


## How to beat it, in one line (the boss card).
static func answer(boss: UnitData) -> String:
	return pick("bosses", String(boss.id), "answer") if boss != null else ""


## The why line for a lost boss fight: it names the boss's rule.
static func loss(boss: UnitData) -> String:
	return pick("bosses", String(boss.id), "loss") if boss != null else ""


## Who speaks the boss card's quote: the boss itself when the writer's file has its intro, else Malgrave.
static func speaker(boss: UnitData, final_stand: bool) -> String:
	if boss == null:
		return ""
	var key: String = "final_stand" if final_stand else "intro"
	var id: String = "malgrave" if final_stand else String(boss.id)
	if _text(_lookup(_file(), "bosses", id, key), 0) != "":
		return "Lord Malgrave" if id == "malgrave" else boss.short_name
	return "Lord Malgrave"


## The boss's own line from the writer's file (bosses.<id>.intro / half / final_stand / defeat / victory), or "".
static func said(id: String, key: String) -> String:
	return _text(_lookup(_file(), "bosses", id, key), 0)


## The quote on the boss card: the boss's own intro (or Malgrave's Final stand line) from the writer's
## file; without it, what Lord Malgrave says before this boss fight.
static func malgrave(boss: UnitData, final_stand: bool, n: int = 0) -> String:
	if boss != null:
		var own: String = said("malgrave" if final_stand else String(boss.id), "final_stand" if final_stand else "intro")
		if own != "":
			return own
	if final_stand:
		return pick("malgrave", "final_stand", "", n)
	return pick("malgrave", String(boss.id), "", n) if boss != null else ""
