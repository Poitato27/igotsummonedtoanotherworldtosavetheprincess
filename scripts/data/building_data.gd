## A castle building (GDD §5). Bought level by level in the day shop's Castle tab; lasts the whole run.
class_name BuildingData
extends Resource

enum Effect { NIGHT_PAY, START_LEVEL, DAWN_HEAL, FREE_FIRST_REROLL }

@export var id: StringName = &""
@export var display_name: String = ""
## Gold per level: [level 1, level 2]. One entry = 1 level only.
@export var prices: PackedInt32Array = PackedInt32Array()
@export var effect: Effect = Effect.NIGHT_PAY
## Effect value at each level (total, not added): e.g. Treasury night pay 13, 18.
@export var values: PackedInt32Array = PackedInt32Array()
## What it does, per level, short (max 60 characters each, GDD §5 "Tonight:" line).
@export var level_text: PackedStringArray = PackedStringArray()
## Needs an unlock (Market, M5). Hidden until then.
@export var needs_unlock: bool = false
@export var icon: String = "castle"


func max_level() -> int:
	return prices.size()


func price_for(next_level: int) -> int:
	return prices[next_level - 1] if next_level >= 1 and next_level <= prices.size() else 0


func value_at(level: int) -> int:
	return values[level - 1] if level >= 1 and level <= values.size() else 0
