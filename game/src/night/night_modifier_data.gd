## A night modifier (GDD section 5, "Night modifiers"). Its rule is one of the shared effects below,
## applied by NightState by effect (not by id), so a new modifier is data only.
class_name NightModifierData
extends Resource

enum Kind { MIXED, HURTS, HELPS }
## What `value` does tonight. RANGED_RANGE_LESS: every ranged unit (both sides) has `value` less range.
## ARCHER_RANGE_MORE: your Archers get `value` more range. MANA_COST_MORE: every ability costs `value` more
## mana. BURN_PM: burns deal `value` per mille. ENEMY_ATTACK_SPEED_PM: enemies attack `value` per mille
## faster. CLERIC_HEALING_PM: your Clerics heal `value` per mille more. EXTRA_ENEMIES: `value` more
## enemies in each wave. GOLD_PER_WIN: `value` more gold for each fight you win.
enum Effect { NONE, RANGED_RANGE_LESS, ARCHER_RANGE_MORE, MANA_COST_MORE, BURN_PM, ENEMY_ATTACK_SPEED_PM, CLERIC_HEALING_PM, EXTRA_ENEMIES, GOLD_PER_WIN }

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line for the Tonight panel. "{v}" is replaced by `shown`.
@export var rule: String = ""
@export var kind: Kind = Kind.MIXED
@export var effect: Effect = Effect.NONE
## The rule's number, as the code uses it (per mille for %, flat otherwise; 0 = none).
@export var value: int = 0
## The same number as the player reads it, for "{v}".
@export var shown: int = 0

## The rule line with its number filled in.
var rule_text: String:
	get:
		return rule.replace("{v}", str(shown))
