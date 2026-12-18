## Tonight's enemy type (GDD section 5, "Enemy types"): one rule on top of the shared enemy bodies.
## Elites carry the rule twice (FightSetup / UnitPlacement.rule_x).
class_name EnemyTypeData
extends Resource

enum TargetRule { NONE, BACKLINE_FIRST }

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line for the Tonight panel.
@export var rule_text: String = ""
@export var target_rule: TargetRule = TargetRule.NONE
## Numbers on top of the shared enemy bodies (per mille, flat armor).
@export var health_pm: int = 1000
@export var armor_bonus: int = 0
@export var attack_speed_pm: int = 1000
## Extra attack damage (per mille) for the first `early_ticks` ticks of a fight.
@export var early_attack_pm: int = 1000
@export var early_ticks: int = 0
## Damage taken from abilities (per mille).
@export var ability_taken_pm: int = 1000
@export var move_ticks: int = 0
## Casters: ability power (per mille) and extra start mana.
@export var ability_power_pm: int = 1000
@export var start_mana: int = 0
@export var color: Color = Color.WHITE
## Short names for this type's bodies, by cost 1..5 (melee, ranged). Shown in fights instead of the body's own.
@export var melee_names: PackedStringArray = PackedStringArray()
@export var ranged_names: PackedStringArray = PackedStringArray()
