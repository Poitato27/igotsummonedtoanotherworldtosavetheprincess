## One unit (yours or an enemy template). Base stats come from EconomyConfig by cost and role (GDD §4),
## so a unit file only says who it is, not its numbers.
class_name UnitData
extends Resource

enum Role { MELEE, KNIGHT, ARCHER, MAGE, ROGUE, CLERIC }

@export var id: StringName = &""
@export var display_name: String = ""
@export_range(1, 5) var cost: int = 1
@export var role: Role = Role.MELEE
## 1 origin + 1-2 classes. M1 units may have no origin (only Royal Guard is in M1).
@export var origin: TraitData
@export var classes: Array[TraitData] = []
@export var ability: AbilityData
## Enemy templates only: threat counts toward castle damage when it survives (normal 1, elite 2, boss 4).
@export var is_enemy: bool = false
@export var threat: int = 1
## Ticks per hex step. 0 = use EconomyConfig.move_ticks.
@export var move_ticks: int = 0
## Placeholder look until the art pass.
@export var color: Color = Color.WHITE
@export var short_name: String = ""


func traits() -> Array[TraitData]:
	var out: Array[TraitData] = []
	if origin != null:
		out.append(origin)
	out.append_array(classes)
	return out


func has_trait(trait_id: StringName) -> bool:
	for t: TraitData in traits():
		if t.id == trait_id:
			return true
	return false


func is_ranged() -> bool:
	return role == Role.ARCHER or role == Role.MAGE
