## One unit (yours or an enemy body). Its numbers come from FightConfig by cost and role
## (GDD section 5, "How stats are made"), so a unit file only says who it is, not its numbers.
class_name UnitData
extends Resource

enum Role { MELEE, KNIGHT, ARCHER, MAGE, ROGUE, CLERIC }

@export var id: StringName = &""
## The one name shown in fights, the shop, the bench and every in-run screen (GDD section 5).
@export var short_name: String = ""
## Shown only in the full unit card, talk scenes, the Gallery and the glossary.
@export var full_name: String = ""
@export_range(1, 5) var cost: int = 1
@export var role: Role = Role.MELEE
## Two or three traits. The order is kept: it is the order the sim reads them in.
@export var traits: Array[TraitData] = []
@export var ability: AbilityData
## One of the 8 heroines (bond, hearts, Hang Out).
@export var is_heroine: bool = false
## Every character is an adult (GDD: all 19 or older). Checked by the data test.
@export var age: int = 0
## Enemy bodies only: threat counts toward castle damage when it survives (normal 1, elite 2, boss 4).
@export var is_enemy: bool = false
@export var threat: int = 1
## Ticks per hex step. 0 = use FightConfig.move_ticks.
@export var move_ticks: int = 0
## Health per mille on top of the cost tables (the Boar: 1250 = +25%). 1000 = no change.
@export var health_pm: int = 1000
## How the game's text points at this unit: &"she", &"he", &"it" (animals) or &"they" (plain enemy
## bodies). Most units are women, so &"she" is the default; Roland, Tobin, Dario and the male bosses say &"he".
@export var pronoun: StringName = &"she"
## Enemy bodies: which painted set in art/units/ they use (set by RunContent.body() from the enemy
## type and melee/ranged). Empty: the unit's own id.
@export var art_id: StringName = &""
## Stand-in color until the art is in.
@export var color: Color = Color.WHITE


func has_trait(trait_id: StringName) -> bool:
	for t: TraitData in traits:
		if t.id == trait_id:
			return true
	return false


## "her", "him", "it" or "them".
func object_pronoun() -> String:
	match pronoun:
		&"he":
			return "him"
		&"it":
			return "it"
		&"they":
			return "them"
	return "her"


func is_ranged() -> bool:
	return role == Role.ARCHER or role == Role.MAGE or role == Role.CLERIC
