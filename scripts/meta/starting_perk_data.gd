## A starting perk (GDD §6): pick 1 per run on the start menu. Each is worth about 15 gold.
## Full Coffers and Fortified are free from the start; the others are unlocks; Sworn Shield is per romance
## option and opens at her Heart 5.
class_name StartingPerkData
extends Resource

enum Kind {
	START_GOLD,          ## Full Coffers: +value gold at the start
	EARLY_LEVEL,         ## Veteran: +value start level on nights 1..value2
	CASTLE_HEALTH,       ## Fortified: +value max castle health
	CHEAP_LEVEL_UP,      ## Tactician: Level Up costs half (rounded down)
	FREE_SCOUT_GOLD,     ## Spymaster (cut for 1.0): Scout is free and +value gold at the start
	HALF_FIRST_BUILDING, ## Master Builder: the run's first value building levels cost half (rounded down)
	MORE_RELIC_CHOICES,  ## Collector: relic picks show +value choices
	SWORN_SHIELD,        ## Sworn Shield: as partner she is 2★ value night(s) before her partner_2star_night (min night 1)
}

@export var id: StringName = &""
@export var display_name: String = ""
## One short line for the start menu (max 60 characters).
@export var text: String = ""
@export var kind: Kind = Kind.START_GOLD
@export var value: int = 0
@export var value2: int = 0
## Open from the start (no unlock needed).
@export var free: bool = false
## Hidden until Level Up is on (Tactician).
@export var needs_level_up: bool = false
