## A building on the castle grounds (GDD section 6, "The 11 buildings"). Built and upgraded with Renown
## between runs; its buys are bought with gold in the day.
class_name BuildingData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## One letter or sign for its medallion on the grounds.
@export var glyph: String = ""
## What it does by itself, in one plain line.
@export var about: String = ""
## What each level does (index 0 = level 1).
@export var level_texts: PackedStringArray = PackedStringArray()
## Renown to build it (index 0), then to reach level 2 and 3. Empty for the Keep.
@export var costs: PackedInt32Array = PackedInt32Array()
## Free buildings start at level 1 (Keep, Barracks, Bank, Training Field).
@export var free: bool = false
@export var castle_level_needed: int = 1
@export var buys: Array[BuyData] = []
## Where its medallion sits on the grounds picture (1600 x 900).
@export var spot: Vector2 = Vector2.ZERO
## Its outline on the grounds picture: covered with a bare plot while it isn't built.
@export var plot: PackedVector2Array = PackedVector2Array()


func max_level() -> int:
	return maxi(1, costs.size())


func buy_by_id(buy_id: StringName) -> BuyData:
	for b: BuyData in buys:
		if b.id == buy_id:
			return b
	return null
