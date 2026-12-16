## Everything a mode needs, in one file (data/m1_content.tres for the fight prototype).
class_name ContentSet
extends Resource

@export var config: EconomyConfig
@export var units: Array[UnitData] = []
@export var traits: Array[TraitData] = []
@export var enemy_templates: Array[UnitData] = []
@export var enemy_types: Array[EnemyTypeData] = []


func unit_by_id(id: StringName) -> UnitData:
	for u: UnitData in units:
		if u.id == id:
			return u
	return null


func enemy_type_by_id(id: StringName) -> EnemyTypeData:
	for e: EnemyTypeData in enemy_types:
		if e.id == id:
			return e
	return null
