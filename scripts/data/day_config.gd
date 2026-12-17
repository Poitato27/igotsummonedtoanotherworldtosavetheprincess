## Day shop numbers (GDD §5, §7). Change them in data/day/day_config.tres, not in code.
class_name DayConfig
extends Resource

@export_group("Day shop")
## Hire = a 2★ unit for 3 x cost + hire_extra (GDD §5). Max hire_limit a day, cost 1..hire_max_cost
## (+1 with Hiring Sergeant).
@export var hire_extra: int = 2
@export var hire_limit: int = 1
@export var hire_max_cost: int = 2
@export var heal_amount: int = 6
## Breach (GDD §3): while Breached at dawn, the first Heal Castle that day costs this and heals this.
@export var breach_heal_price: int = 3
@export var breach_heal_amount: int = 8
@export var heal_prices: PackedInt32Array = PackedInt32Array([5, 8])
## War Chest (GDD §3): at Start Night on days 1-3 you carry at most this much gold; the rest waits in the
## castle coffers until the next dawn. 0 = off. war_chest_day4: the cap also on day 4.
@export var war_chest: int = 25
## A relic pick with no relic that can show gives this much gold instead (GDD §4).
@export var empty_relic_gold: int = 5
@export var war_chest_day4: bool = false
@export var scout_price: int = 4
@export var hang_out_prices: PackedInt32Array = PackedInt32Array([3, 5])
@export var hang_out_bond: int = 6
## A non-partner Hang Out: that unit has this many more copies in the shop tonight.
@export var hang_out_copies: int = 2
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
## From run 3 (asks on): her hearts come mostly from her asks, so a win gives her +1 (GDD §7).
@export var partner_bond_per_win_late: int = 1
@export var bond_cap_per_run: int = 40
@export var normal_bar: int = 20
@export var normal_step: int = 10
@export var romance_bar: int = 100
@export var romance_heart: int = 20
## Romance options built as normal units until M6b (#6-#8): steps like a normal unit, bar 100.
@export var late_romance_from: int = 6
