## All number tables in one place (GDD §8 "All tables are in one EconomyConfig").
## Every number is a starting number: change it here (data/config/economy.tres), not in code.
## Percentages are per mille (1000 = 100%). Times are in ticks (20 per second).
class_name EconomyConfig
extends Resource

@export_group("Fight clock (GDD §8a)")
@export var ticks_per_second: int = 20
@export var max_ticks: int = 700
@export var max_ticks_boss: int = 900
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

@export_group("Nights and waves (GDD §3)")
@export var fights_per_night: PackedInt32Array = PackedInt32Array([6, 7, 7, 8])
@export var base_start_level: PackedInt32Array = PackedInt32Array([3, 4, 5, 5])
@export var max_level: int = 8
@export var elite_budget_pm: int = 1400
@export var boss_budget_pm: int = 1500
@export var max_enemies_over_level: int = 2


## Budget(N, f) = 6 + 4f + (N - 1)(f + 2), before the elite/boss multiplier.
func budget_raw(night: int, fight: int) -> int:
	return 6 + 4 * fight + (night - 1) * (fight + 2)


func fights_in_night(night: int) -> int:
	return fights_per_night[clampi(night, 1, 4) - 1]


func planned_level(night: int, fight: int) -> int:
	return mini(base_start_level[clampi(night, 1, 4) - 1] + ((fight - 1) >> 1), max_level)


func max_enemies(night: int, fight: int) -> int:
	return planned_level(night, fight) + max_enemies_over_level

