## Day shop numbers (GDD §5, §7). Change them in data/day/day_config.tres, not in code.
class_name DayConfig
extends Resource

@export_group("Day shop")
## Hire = unit cost + this; the 2nd Hire in a day costs hire_second_extra more. Max 2 a day, cost 1-3 only.
@export var hire_extra: int = 2
@export var hire_second_extra: int = 2
@export var hire_limit: int = 2
@export var hire_max_cost: int = 3
@export var heal_amount: int = 6
@export var heal_prices: PackedInt32Array = PackedInt32Array([6, 9])
@export var scout_price: int = 4
@export var hang_out_prices: PackedInt32Array = PackedInt32Array([3, 5])
@export var hang_out_bond: int = 6
## Rested: the partner's extra start mana in every fight tonight.
@export var rested_mana: int = 20
## Every start-level cap (GDD §5).
@export var max_start_level: int = 7

@export_group("Events (GDD §5)")
@export var event_chance_pm: int = 500
@export var event_first_day: int = 2
@export var event_last_day: int = 4
@export var event_bond: int = 5
## A Quiet Word reply A: gold after fight 1. Reply B: free rerolls tonight.
@export var quiet_word_gold: int = 2
@export var quiet_word_rerolls: int = 1
## Traitor in the Walls ignored: chance per mille of no free shop before the big fight.
@export var traitor_risk_pm: int = 500

@export_group("Bonds (GDD §7)")
@export var bond_per_win: int = 1
@export var partner_bond_per_win: int = 2
@export var bond_cap_per_run: int = 40
@export var normal_bar: int = 20
@export var normal_step: int = 10
@export var romance_bar: int = 100
@export var romance_heart: int = 20
## Romance options built as normal units until M6b (#6-#8): steps like a normal unit, bar 100.
@export var late_romance_from: int = 6
