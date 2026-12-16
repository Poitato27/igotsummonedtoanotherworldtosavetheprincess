## A Midnight Bonus (GDD §4): after fight ceil(F / 2) the game rolls 1 of 10 at random. Always good,
## never repeats in a run, and never rolled when it would do nothing.
class_name MidnightBonusData
extends Resource

enum Kind {
	GOLD,               ## +value gold
	LEVEL,              ## +1 level now (not at level 7 or 8)
	WAR_BANNER,         ## the class with the most different units on the board last fight gets +1 trait count
	FREE_2STAR,         ## a free 2-star copy of a random 2-cost unit from tonight's units (uses 3 copies)
	FREE_REROLLS,       ## the next `value` rerolls are free
	PICK_FREE,          ## pick 1 of 3 shop units (cost 3 or less), 2 free copies (needs a pick card: M4)
	HEALTH_BOOST,       ## your highest-cost unit gets +value per mille health tonight (limited)
	REINFORCEMENTS,     ## 2 free copies of your highest-cost 1-star unit (cost 3 or less)
	ARMORY,             ## your units deal +value per mille attack damage tonight (limited)
	HEART3_RALLY,       ## your partner's Heart 3 trait gets +1 trait count tonight, while she is on the board
}

@export var id: StringName = &""
@export var kind: Kind = Kind.GOLD
@export var value: int = 0
## Who gave it ("the steward").
@export var giver: String = ""
## Data check: max 120 characters. {partner} and {trait} are filled in.
@export_multiline var card_text: String = ""
## Off until its milestone (PICK_FREE needs the pick card from M4).
@export var enabled: bool = true
