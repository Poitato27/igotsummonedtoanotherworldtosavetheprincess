## Enemy type: a reskin of the one shared enemy set (GDD §4), with its own numbers and, for
## Ambushers, a special opening move (they jump onto your ranged units).
class_name EnemyTypeData
extends Resource

enum TargetRule { NONE, BACKLINE_FIRST }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var style: String = ""
@export var target_rule: TargetRule = TargetRule.NONE
## Can't roll when tonight's buffed trait is one of these (trait ids).
@export var counter_tags: Array[StringName] = []
## Reskin numbers on top of the shared enemy set (per mille, flat armor).
@export var health_pm: int = 1000
@export var armor_bonus: int = 0
@export var move_ticks: int = 0
@export var name_prefix: String = ""
@export var color: Color = Color.WHITE
