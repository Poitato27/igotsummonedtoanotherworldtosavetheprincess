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
## Bosses (GDD §4): one signature rule each, run inside the sim on fixed ticks.
enum BossRule { NONE, RAM_CHARGE, NIGHT_JUMP, DARK_SHIELD }
@export var boss_rule: BossRule = BossRule.NONE
## Ticks per hex step. 0 = use EconomyConfig.move_ticks.
@export var move_ticks: int = 0
## Placeholder look until the art pass.
@export var color: Color = Color.WHITE
@export var short_name: String = ""

@export_group("Cast (writing/roster.csv)")
## Shown under the name, e.g. "Knight-Commander".
@export var title: String = ""
## 1-8 for romance options, 0 for normal units.
@export var romance_no: int = 0
## Romance options only: the trait her Heart 3 challenge and Midnight Bonus use (GDD §7).
@export var heart3_trait: TraitData
## Data check: every character is an adult (romance options 21+).
@export var age: int = 0

@export_group("Partner fairness levers (GDD §7, D100)")
## Each changes only her as partner. Lever 1: health per mille (1000 = normal, steps of 50, 800-1400).
@export_range(800, 1400, 50) var partner_health_pm: int = 1000
## Lever 2: attack per mille (900-1150), only if lever 1 hits an end.
@export_range(900, 1150, 50) var partner_attack_pm: int = 1000
## Lever 3: the night she turns 2★ as partner (2-4; Sworn Shield: one night earlier).
@export_range(2, 4) var partner_2star_night: int = 3

@export_group("Old (M5)")
## Unused since GDD v1.9 (no unit unlocks). Kept so old .tres files load.
@export var needs_unlock: bool = false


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
	return role == Role.ARCHER or role == Role.MAGE or role == Role.CLERIC


## The name on small labels: the first name ("Sir Roland Ashford" -> "Roland").
func first_name() -> String:
	var parts: PackedStringArray = display_name.split(" ")
	if parts.size() > 1 and parts[0] == "Sir":
		return parts[1]
	return parts[0] if not parts.is_empty() else display_name


func is_romance() -> bool:
	return romance_no > 0
