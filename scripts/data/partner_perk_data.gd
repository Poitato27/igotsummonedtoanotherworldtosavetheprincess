## A partner perk (GDD §7): a side-grade for your partner, picked at dawn of day 3 for the rest of
## the run. Each romance option has 2: one opens at Heart 2, one at Heart 4. Built from the shared
## effects (buff, shield-like damage cut). Words come from writing/partner_perks.csv by `id`.
class_name PartnerPerkData
extends Resource

enum Kind {
	## +`value` per mille on `stat` while she stands in the front row (counts toward the +30% limit).
	FRONT_ROW_STAT,
	## Once a fight, when she drops under `below_pm` of her health, she takes `value` per mille less
	## damage for `ticks`.
	LOW_HEALTH_GUARD,
	## +`value` per mille on `stat` while she stands in the back row (counts toward the +30% limit).
	BACK_ROW_STAT,
	## She starts every fight with +`value` mana.
	START_MANA,
	## +`value` gold after every fight won with her on the board.
	GOLD_PER_WIN,
	## Your other units with trait `trait_id` get +`value` per mille on `stat` (counts toward the +30% limit).
	ALLY_TRAIT_STAT,
}

@export var id: StringName = &""
## The romance option this perk belongs to.
@export var unit: StringName = &""
## The heart that opens it (2 or 4).
@export var heart: int = 2
@export var display_name: String = ""
@export var kind: Kind = Kind.FRONT_ROW_STAT
@export var stat: Stat.Kind = Stat.Kind.NONE
@export var value: int = 0
@export var below_pm: int = 0
@export var ticks: int = 0
## ALLY_TRAIT_STAT: the trait that gets the bonus.
@export var trait_id: StringName = &""
@export var icon: String = "heart"


func card_text() -> String:
	var w: Dictionary = WritingTable.find("partner_perks.csv", "id", String(id))
	return str(w.get("card_text", display_name))
