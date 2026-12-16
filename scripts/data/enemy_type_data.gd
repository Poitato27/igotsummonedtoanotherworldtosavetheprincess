## Enemy type: a reskin of the one shared enemy set (GDD §4) with one rule each:
## Raiders +20% attack speed and +20% attack damage for the first 5 s; Engineers +20 armor and
## -10% attack speed; Ambushers jump onto your ranged units and prefer them; Shieldwall takes 20%
## less damage from abilities.
class_name EnemyTypeData
extends Resource

enum TargetRule { NONE, BACKLINE_FIRST }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var style: String = ""
## Short rule text for the night card.
@export var rule_text: String = ""
@export var target_rule: TargetRule = TargetRule.NONE
## Can't roll when tonight's buffed trait is one of these (trait ids).
@export var counter_tags: Array[StringName] = []
## Reskin numbers on top of the shared enemy set (per mille, flat armor).
@export var health_pm: int = 1000
@export var armor_bonus: int = 0
@export var attack_speed_pm: int = 1000
## Extra attack damage (per mille) for the first `early_ticks` ticks of a fight.
@export var early_attack_pm: int = 1000
@export var early_ticks: int = 0
## Damage taken from abilities (per mille).
@export var ability_taken_pm: int = 1000
@export var move_ticks: int = 0
@export var name_prefix: String = ""
@export var color: Color = Color.WHITE
