## A unit's ability, cast when its mana is full. Built only from EffectData (the 12 shared effects).
class_name AbilityData
extends Resource

enum Target { CURRENT_ENEMY, SELF, LOWEST_HEALTH_ALLY, FARTHEST_ENEMY_IN_RANGE }

@export var display_name: String = ""
## Shown on the unit card. Data check: max 90 characters.
@export_multiline var text: String = ""
@export var target: Target = Target.CURRENT_ENEMY
@export var effects: Array[EffectData] = []
