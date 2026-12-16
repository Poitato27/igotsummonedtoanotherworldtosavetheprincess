## One thing you can buy with Unlock Points (GDD §6): a unit, a relic, a building or a starting perk.
## Until it is bought, its target is kept out of the game (shop, relic picks, day shop, perk pick).
class_name UnlockData
extends Resource

enum Kind { UNIT, RELIC, BUILDING, STARTING_PERK }

@export var id: StringName = &""
@export var kind: Kind = Kind.UNIT
## The id of the unit, relic, building or starting perk.
@export var target: StringName = &""
## Price tier 1-3 (MetaContent.prices: 15 / 25 / 40 points).
@export_range(1, 3) var tier: int = 1
## The name shown on the Unlocks page.
@export var display_name: String = ""
## One short line for the Unlocks page.
@export var text: String = ""
