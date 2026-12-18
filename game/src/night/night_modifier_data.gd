## A night modifier (GDD section 5, "Night modifiers"). Its rule is applied by NightRules, by id.
class_name NightModifierData
extends Resource

enum Kind { MIXED, HURTS, HELPS }

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line for the Tonight panel.
@export var rule_text: String = ""
@export var kind: Kind = Kind.MIXED
