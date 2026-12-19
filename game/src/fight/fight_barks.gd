## Fight barks (GDD section 8, "Talk scenes and lines"): a short line from a heroine on your board when she
## casts her spell for the first time in a fight (in about one fight in three), or when the team wins an elite
## fight. Never more than one per fight. After a won fight where a heroine reaches a new heart, she says her
## heart-reached line instead of any elite win line (that one isn't a bark, so it can follow one). Lines: data/text/barks.json. One FightBarks per fight.
class_name FightBarks
extends RefCounted

const FILE := "barks.json"
const FIRST_CAST := "first_cast"
const ELITE_WIN := "elite_win"
const HEART_REACHED := "heart_reached"
## A first-cast bark can come in one fight out of this many (the elite win bark always comes).
const CAST_ONE_IN: int = 3
const HEROINES: Array[StringName] = [&"isolde", &"maren", &"greta", &"elodie", &"sera", &"wren", &"kes", &"astrid"]

## True once this fight had its bark.
var said: bool = false
## True when this fight may have a first-cast bark.
var cast_fight: bool = false
var _rng := RandomNumberGenerator.new()


func _init(run_seed: int = 0, night: int = 0, fight: int = 0) -> void:
	_rng.seed = hash([run_seed, night, fight, "barks"])
	cast_fight = _rng.randi_range(1, CAST_ONE_IN) == 1


## The lines a heroine has for a moment (FIRST_CAST or ELITE_WIN). Empty when none are written.
static func lines(id: StringName, moment: String) -> Array[String]:
	var out: Array[String] = []
	var d: Variant = StoryText.data(FILE)
	if not (d is Dictionary):
		return out
	var by: Variant = ((d as Dictionary).get("lines", {}) as Dictionary).get(String(id), {})
	if by is Dictionary:
		for t: Variant in (by as Dictionary).get(moment, []):
			if t is String and String(t) != "":
				out.append(String(t))
	return out


## The voice key of line `i` (from 0): "bark_first_cast_1".
static func voice_key(moment: String, i: int) -> String:
	return "bark_%s_%d" % [moment, i + 1]


## A unit cast her spell for the first time this fight. {"id", "text", "voice"} when she barks, else {}.
func on_first_cast(id: StringName) -> Dictionary:
	if said or not cast_fight or not HEROINES.has(id):
		return {}
	return _pick(id, FIRST_CAST)


## The team won an elite fight. alive: unit ids still standing on your side. {"id", "text", "voice"} or {}.
func on_elite_win(alive: Array[StringName]) -> Dictionary:
	if said:
		return {}
	var who: Array[StringName] = []
	for id: StringName in alive:
		if HEROINES.has(id) and not who.has(id) and not lines(id, ELITE_WIN).is_empty():
			who.append(id)
	if who.is_empty():
		return {}
	return _pick(who[_rng.randi_range(0, who.size() - 1)], ELITE_WIN)


## A heroine on your side reached a new heart in this fight's win. {"id", "text", "voice"} or {}.
func on_heart_reached(id: StringName) -> Dictionary:
	if not HEROINES.has(id):
		return {}
	var was: bool = said
	var r: Dictionary = _pick(id, HEART_REACHED)
	said = said or was
	return r


func _pick(id: StringName, moment: String) -> Dictionary:
	var ls: Array[String] = lines(id, moment)
	if ls.is_empty():
		return {}
	var i: int = _rng.randi_range(0, ls.size() - 1)
	said = true
	return {"id": id, "text": ls[i], "voice": voice_key(moment, i)}
