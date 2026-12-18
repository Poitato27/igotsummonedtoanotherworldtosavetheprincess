## Every unit and trait the game uses, in one list (data/content.tres). Exported builds can't scan
## folders reliably, so new content is added here.
class_name ContentSet
extends Resource

@export var config: FightConfig
@export var units: Array[UnitData] = []
@export var traits: Array[TraitData] = []


func unit_by_id(id: StringName) -> UnitData:
	for u: UnitData in units:
		if u.id == id:
			return u
	return null


func trait_by_id(id: StringName) -> TraitData:
	for t: TraitData in traits:
		if t.id == id:
			return t
	return null


func units_of_cost(cost: int) -> Array[UnitData]:
	var out: Array[UnitData] = []
	for u: UnitData in units:
		if u.cost == cost:
			out.append(u)
	return out
