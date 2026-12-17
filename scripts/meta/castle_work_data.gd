## One Castle Works upgrade (GDD §6), bought rank by rank with Unlock Points. Makes every later run easier;
## your 20 units never change.
class_name CastleWorkData
extends Resource

enum Effect {
	WALLS,       ## +value max castle health per rank
	RESERVE,     ## +value start gold per rank
	TITHE,       ## +value night pay per rank
	DRILL_YARD,  ## +value per mille base health and attack for all your units per rank
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var effect: Effect = Effect.WALLS
## Unlock Points per rank: [rank 1, rank 2]. One entry = 1 rank only.
@export var prices: PackedInt32Array = PackedInt32Array()
## Effect per rank (added up over the ranks you own).
@export var value: int = 0
## One short line for the Roll of Arms, e.g. "+5 max castle health per rank".
@export var text: String = ""
## The hub prop it adds (G3).
@export var prop: String = ""


func max_rank() -> int:
	return prices.size()


func price_for(next_rank: int) -> int:
	return prices[next_rank - 1] if next_rank >= 1 and next_rank <= prices.size() else 0
