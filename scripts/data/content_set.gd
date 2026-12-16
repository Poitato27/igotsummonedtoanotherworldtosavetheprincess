## Everything a mode needs, in one file (data/m1_content.tres for the fight prototype).
class_name ContentSet
extends Resource

@export var config: EconomyConfig
@export var units: Array[UnitData] = []
@export var traits: Array[TraitData] = []
@export var enemy_templates: Array[UnitData] = []
@export var enemy_types: Array[EnemyTypeData] = []
@export var night_effects: Array[NightEffectData] = []
@export var midnight_bonuses: Array[MidnightBonusData] = []
## Elite enemies for big fights and the mid-night elite (threat 2).
@export var elite_templates: Array[UnitData] = []
## Bosses (threat 4), in GDD order: the night-2 pair (one at random), then the night-4 boss (M4).
@export var boss_templates: Array[UnitData] = []
## Units you unlock (GDD §6): 2 free after run 1, 8 for Unlock Points. Never in the shop until unlocked.
@export var unlock_units: Array[UnitData] = []


func unit_by_id(id: StringName) -> UnitData:
	for u: UnitData in units:
		if u.id == id:
			return u
	for u: UnitData in unlock_units:
		if u.id == id:
			return u
	return null


## The shop's units: the starters plus the unlocked ones, in data order.
func pool(unlocked: PackedStringArray) -> Array[UnitData]:
	var out: Array[UnitData] = units.duplicate()
	for u: UnitData in unlock_units:
		if unlocked.has(String(u.id)):
			out.append(u)
	return out


func enemy_type_by_id(id: StringName) -> EnemyTypeData:
	for e: EnemyTypeData in enemy_types:
		if e.id == id:
			return e
	return null


func trait_by_id(id: StringName) -> TraitData:
	for t: TraitData in traits:
		if t.id == id:
			return t
	return null


func night_effect_by_id(id: StringName) -> NightEffectData:
	for e: NightEffectData in night_effects:
		if e.id == id:
			return e
	return null


func romance_options() -> Array[UnitData]:
	var out: Array[UnitData] = []
	for u: UnitData in units:
		if u.is_romance():
			out.append(u)
	out.sort_custom(func(a: UnitData, b: UnitData) -> bool: return a.romance_no < b.romance_no)
	return out
