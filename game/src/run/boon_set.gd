## Every boon in the game (data/boons/boons.tres). Exported builds can't scan folders, so new boons are
## added here.
class_name BoonSet
extends Resource

const PATH: String = "res://data/boons/boons.tres"

static var _default: BoonSet

@export var boons: Array[BoonData] = []


static func default() -> BoonSet:
	if _default == null:
		_default = load(PATH)
	return _default


func by_id(id: StringName) -> BoonData:
	for b: BoonData in boons:
		if b.id == id:
			return b
	return null
