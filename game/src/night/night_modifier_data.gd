## A night modifier (GDD section 5, "Night modifiers"). Its rule is applied by NightRules, by id.
class_name NightModifierData
extends Resource

enum Kind { MIXED, HURTS, HELPS }

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line for the Tonight panel. "{v}" is replaced by `shown`.
@export var rule: String = ""
@export var kind: Kind = Kind.MIXED
## The rule's number, as the code uses it (per mille for %, flat otherwise; 0 = none).
@export var value: int = 0
## The same number as the player reads it, for "{v}".
@export var shown: int = 0

## The rule line with its number filled in.
var rule_text: String:
	get:
		return rule.replace("{v}", str(shown))
