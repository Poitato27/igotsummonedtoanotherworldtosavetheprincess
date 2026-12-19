## Every piece of gear (data/gear/gear.tres). Exported builds can't scan folders, so new pieces
## are added there.
class_name GearSet
extends Resource

const PATH: String = "res://data/gear/gear.tres"

static var _default: GearSet

@export var gear: Array[GearData] = []


static func default() -> GearSet:
	if _default == null:
		_default = load(PATH)
	return _default


func by_id(id: StringName) -> GearData:
	for g: GearData in gear:
		if g.id == id:
			return g
	return null


## The piece with this id in the default set, or null.
static func find(id: StringName) -> GearData:
	if id == &"":
		return null
	return default().by_id(id)


## The pieces an enemy type's elites wear (2 in the MVP), in set order.
func for_type(enemy_type: StringName) -> Array[GearData]:
	var out: Array[GearData] = []
	for g: GearData in gear:
		if g.enemy_type == enemy_type:
			out.append(g)
	return out
