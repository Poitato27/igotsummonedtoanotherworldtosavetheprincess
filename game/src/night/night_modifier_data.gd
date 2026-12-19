## A night modifier (GDD section 5, "Night modifiers"). Its rule is one of the shared effects below,
## applied by NightState by effect (not by id), so a new modifier is data only.
class_name NightModifierData
extends Resource

## The three kinds (GDD section 15): TWIST changes the fight for both sides, HURT is bad for you only,
## HELP is good for you only. A Hurt is mild or `heavy`; only heavy Hurts open hard nights.
enum Kind { TWIST, HURT, HELP }
## What `value` does tonight. RANGED_RANGE_LESS: every ranged unit (both sides) has `value` less range.
## ARCHER_RANGE_MORE: your Archers get `value` more range. MANA_COST_MORE: every ability costs `value` more
## mana. BURN_PM: burns deal `value` per mille. ENEMY_ATTACK_SPEED_PM: enemies attack `value` per mille
## faster. CLERIC_HEALING_PM: your Clerics heal `value` per mille more. EXTRA_ENEMIES: up to `value` more
## enemies in each wave (same budget). GOLD_PER_WIN: `value` more gold for each fight you win.
## MOVE_SLOWER_PM: every unit (both sides) takes `value` per mille longer per hex step.
## FINAL_RUSH_SOONER: the Final rush starts `value` seconds sooner.
## Heroine nights (only when `heroine` fights), on the `target` units: STAT_PM: `stat` changes by `value`
## per mille (and `stat_b` by `value_b`). ARMOR_FLAT: `value` more armor. SHIELD_PM: a shield of `value`
## per mille of max health at the start. START_MANA: `value` more mana at the start.
enum Effect { NONE, RANGED_RANGE_LESS, ARCHER_RANGE_MORE, MANA_COST_MORE, BURN_PM, ENEMY_ATTACK_SPEED_PM, CLERIC_HEALING_PM, EXTRA_ENEMIES, GOLD_PER_WIN, MOVE_SLOWER_PM, FINAL_RUSH_SOONER, STAT_PM, ARMOR_FLAT, SHIELD_PM, START_MANA }
## Who a heroine night's effect touches: all your units, only her, your front row (the row nearest the
## enemy), your back row, or every unit on both sides.
enum Target { YOURS, HER, FRONT_ROW, BACK_ROW, BOTH_SIDES }

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line for the Tonight panel. "{v}" is replaced by `shown`.
@export var rule: String = ""
@export var kind: Kind = Kind.TWIST
## A heavy Hurt (GDD section 15): only these open a hard night. Players only ever see "Hurt".
@export var heavy: bool = false
@export var effect: Effect = Effect.NONE
## A heroine night (GDD section 15, "Heroine nights"): the advisor who brings it. Its effect only works
## if she fights. Empty for a normal night modifier.
@export var heroine: StringName = &""
@export var target: Target = Target.YOURS
@export var stat: Stat.Kind = Stat.Kind.NONE
@export var stat_b: Stat.Kind = Stat.Kind.NONE
@export var value_b: int = 0
## The rule's number, as the code uses it (per mille for %, flat otherwise; 0 = none).
@export var value: int = 0
## The same number as the player reads it, for "{v}".
@export var shown: int = 0

## The rule line with its number filled in.
var rule_text: String:
	get:
		return rule.replace("{v}", str(shown))
