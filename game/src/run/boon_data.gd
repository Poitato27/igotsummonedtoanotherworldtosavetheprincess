## A boon (GDD section 6, "Boons"): a bonus that lasts the rest of the run. From the night 5 boss (pick 1 of
## 3) and the Chapel. Small boons (small = true) are weaker and come only from the picks after nights 2 and
## 7. Every boon is built from the same few shared hooks below.
class_name BoonData
extends Resource

## Which of your units a stat or mana boon helps.
enum Who { ALL, COST_1, COST_2_OR_LESS, MELEE, RANGED, TRAIT }

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line: what it does.
@export var text: String = ""
## One or two letters for the round badge.
@export var glyph: String = ""
@export var color: Color = Color("8a5a2b")
## A small boon: offered only after nights 2 and 7 (RunState.SMALL_BOON_NIGHTS), never by the boss or the Chapel.
@export var small: bool = false

@export_group("Units")
@export var who: Who = Who.ALL
## For Who.TRAIT.
@export var trait_id: StringName = &""
@export var stat: Stat.Kind = Stat.Kind.NONE
## Per mille, added to UnitPlacement.bonus_pm.
@export var stat_pm: int = 0
@export var start_mana: int = 0

@export_group("Gold and castle")
@export var gold_now: int = 0
@export var gold_per_win: int = 0
@export var gold_per_loss: int = 0
## Max castle health up, and the same amount healed right away.
@export var castle_max: int = 0

@export_group("Fight")
## Your first unit to fall each fight comes back with this much of its max health (per mille).
@export var revive_first_pm: int = 0


func helps(u: UnitData) -> bool:
	match who:
		Who.ALL:
			return true
		Who.COST_1:
			return u.cost == 1
		Who.COST_2_OR_LESS:
			return u.cost <= 2
		Who.MELEE:
			return not u.is_ranged()
		Who.RANGED:
			return u.is_ranged()
		Who.TRAIT:
			return u.has_trait(trait_id)
	return false


## Adds this boon's unit bonus to one of your units before a fight.
func apply(p: UnitPlacement) -> void:
	if not helps(p.data):
		return
	if stat != Stat.Kind.NONE and stat_pm != 0:
		p.add_bonus(stat, stat_pm)
	p.start_mana += start_mana
