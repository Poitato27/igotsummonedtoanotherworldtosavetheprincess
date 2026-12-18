## All number tables in one place (GDD §8 "All tables are in one EconomyConfig").
## Every number is a starting number: change it here (data/config/economy.tres), not in code.
## Percentages are per mille (1000 = 100%). Times are in ticks (20 per second).
class_name EconomyConfig
extends Resource

@export_group("Fight clock (GDD §8a)")
@export var ticks_per_second: int = 20
@export var max_ticks: int = 700
@export var max_ticks_boss: int = 900

@export_group("Boss signature rules (GDD §4, §8a)")
## Brannoc the Ram: at this tick he charges your front row (the units that started in it):
## each takes his attack x charge_pm as damage (armor counts) and is stunned.
@export var boss_charge_tick: int = 200
@export var boss_charge_pm: int = 2000
@export var boss_charge_stun_ticks: int = 20
## Vex the Night Hunter: at this tick he jumps next to your highest-cost unit (ties: lowest id) and attacks it.
@export var boss_jump_tick: int = 60
## Lord Malgrave: every this many ticks his lowest-health unit gets a shield of shield_pm of his max health.
@export var boss_shield_every: int = 160
@export var boss_shield_pm: int = 150
@export var boss_shield_ticks: int = 80
## Elites carry tonight's enemy-type rule this many times (GDD §3; run 1 night 1: x1).
@export var elite_rule_x: int = 2
@export var overtime_tick: int = 500
@export var overtime_damage_pm: int = 1500
@export var attack_progress_full: int = 20000

@export_group("Base 1-star stats by cost 1..5 (GDD §4)")
@export var base_health: PackedInt32Array = PackedInt32Array([550, 650, 800, 950, 1100])
## Attack is 1.5x the GDD v1.5 table: at the old numbers 19-23% of fights ran out of time (sanity band: under 5%).
@export var base_attack: PackedInt32Array = PackedInt32Array([67, 82, 97, 120, 142])
## Attacks per second x1000.
@export var base_attack_speed: PackedInt32Array = PackedInt32Array([650, 700, 750, 800, 850])
@export var base_armor: PackedInt32Array = PackedInt32Array([25, 30, 35, 40, 45])
@export var base_mana_start: PackedInt32Array = PackedInt32Array([0, 0, 20, 30, 40])
@export var base_mana_max: PackedInt32Array = PackedInt32Array([60, 70, 80, 100, 120])

@export_group("Roles (GDD §4)")
@export var knight_health_pm: int = 1250
@export var knight_attack_pm: int = 800
@export var knight_armor_flat: int = 20
@export var ranged_health_pm: int = 750
@export var ranged_range: int = 4
@export var rogue_attack_pm: int = 1150
@export var rogue_health_pm: int = 900
@export var melee_range: int = 1
## Cleric-only units are ranged at range 2, health x0.9 (GDD §4; Ambushers skip them: they jump range 3+).
@export var cleric_range: int = 2
@export var cleric_health_pm: int = 900
## Ticks per hex step (GDD leaves move speed open; 10 ticks = 2 hexes per second, TFT-like).
@export var move_ticks: int = 10

@export_group("Stars 1/2/3 (GDD §4)")
@export var star_health_pm: PackedInt32Array = PackedInt32Array([1000, 1800, 3240])
@export var star_attack_pm: PackedInt32Array = PackedInt32Array([1000, 1500, 2250])
@export var star_ability_pm: PackedInt32Array = PackedInt32Array([1000, 1500, 2250])

@export_group("Mana (GDD §4)")
@export var mana_per_attack: int = 10
@export var mana_when_hit: int = 5
@export var mana_when_hit_cooldown_ticks: int = 10

@export_group("Castle health (GDD §3)")
@export var castle_health: int = 40
## Castle damage for a lost fight = night base + threat alive (big fight: 2 x base); by night 1..4 (D106 sweep).
@export var night_base: PackedInt32Array = PackedInt32Array([1, 2, 3, 4])

@export_group("Nights and waves (GDD §3)")
@export var fights_per_night: PackedInt32Array = PackedInt32Array([6, 7, 7, 8])
@export var base_start_level: PackedInt32Array = PackedInt32Array([3, 4, 5, 5])
@export var max_level: int = 8
@export var elite_budget_pm: int = 1400
@export var boss_budget_pm: int = 1500
@export var max_enemies_over_level: int = 2
## The boss takes this share of a boss fight's final budget (GDD §3: 40%); the rest buys normal enemies.
@export var boss_share_pm: int = 400
## Boss stat scale on top of sqrt(value / 5) (per mille; tuned by the D9 boss sim).
@export var boss_power_pm: int = 1000
## Bounty (GDD §3, from run 4): big-fight budget x1.25; win +8 gold; loss +3 castle damage.
@export var bounty_budget_pm: int = 1250
@export var gold_bounty_win: int = 8
@export var bounty_loss_damage: int = 3
## Boss beaten +5 gold; a final-boss retry gives +10 gold (GDD §3).
@export var gold_boss: int = 5
@export var gold_final_retry: int = 10
## Night tune on top of the table (per mille, nights 1-4), before the add-ons. Set by the M2b D9 sim
## (docs/m2b): data/config/economy.tres uses 1000 / 1120 / 1100 / 1000 with the M2b formula.
## Budget formula parts (see budget_raw).
@export var budget_base: int = 6
@export var budget_per_fight: int = 4
@export var budget_night_per_fight: int = 1
@export var budget_night_add: int = 2
@export var budget_pm_by_night: PackedInt32Array = PackedInt32Array([1000, 1000, 1000, 1000])

@export_group("Partner (GDD §7)")
## The partner always uses 3-cost stats. Her stars come from her partner_2star_night (UnitData).
@export var partner_stat_cost: int = 3
## Added to every wave budget: 3 at 1 star, 9 at 2 stars.
@export var partner_budget: PackedInt32Array = PackedInt32Array([3, 9, 27])

@export_group("Gold (GDD §3)")
@export var start_gold: int = 20
@export var night_pay: int = 8
@export var gold_per_fight: int = 5
@export var gold_per_win: int = 2
@export var gold_night_survived: int = 5
## Level Up (GDD §3): price = this x current level. Max per prep by run number 1, 2, 3, 4+ (0 = off).
@export var level_up_price_per_level: int = 2
@export var level_ups_per_prep_by_run: PackedInt32Array = PackedInt32Array([0, 1, 1, 2])
@export var reroll_price: int = 2

@export_group("Shop (GDD §4)")
@export var shop_slots: int = 5
@export var bench_size: int = 9
## Copies of each unit by cost 1..5, refilled every night.
@export var copies_by_cost: PackedInt32Array = PackedInt32Array([10, 15, 12, 10, 9])
## A Night Effect only rolls for a trait with this many units in your company (GDD §4).
@export var night_effect_min_units: int = 4
## Shop odds in % for cost 1..5, one row per level 3..8 (levels 1-2 use the level-3 row).
@export var shop_odds: Array[PackedInt32Array] = [
	PackedInt32Array([75, 25, 0, 0, 0]),
	PackedInt32Array([55, 30, 15, 0, 0]),
	PackedInt32Array([40, 35, 20, 5, 0]),
	PackedInt32Array([25, 35, 30, 10, 0]),
	PackedInt32Array([18, 27, 35, 18, 2]),
	PackedInt32Array([10, 18, 30, 30, 12]),
]

## A crit deals this much of the hit (Rogue, GDD §4). Dodge and crit chances never go past the max.
@export var crit_damage_pm: int = 1500
@export var max_chance_pm: int = 800

@export_group("Buff limit (GDD §4 stacking rule)")
## From things that are not units: max +1 trait count per trait per night, max +30% per stat.
@export var max_bonus_trait_count: int = 1
@export var max_stat_bonus_pm: int = 300


## Budget(N, f) = base + per_fight x f + (N - 1)(night_per_fight x f + night_add), before the
## elite/boss multiplier. GDD v1.7: 6 + 4f + (N - 1)(f + 2).
func budget_raw(night: int, fight: int) -> int:
	return budget_base + budget_per_fight * fight + (night - 1) * (budget_night_per_fight * fight + budget_night_add)


func fights_in_night(night: int) -> int:
	return fights_per_night[clampi(night, 1, 4) - 1]


func planned_level(night: int, fight: int) -> int:
	return mini(base_start_level[clampi(night, 1, 4) - 1] + ((fight - 1) >> 1), max_level)


func odds_row(level: int) -> PackedInt32Array:
	return shop_odds[clampi(level, 3, 8) - 3]


func level_ups_per_prep(run_number: int) -> int:
	return level_ups_per_prep_by_run[clampi(run_number, 1, level_ups_per_prep_by_run.size()) - 1]


func max_enemies(night: int, fight: int) -> int:
	return planned_level(night, fight) + max_enemies_over_level

