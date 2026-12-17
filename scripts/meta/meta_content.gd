## Everything between runs (GDD §6), in one file: data/meta/meta_content.tres.
class_name MetaContent
extends Resource

## Castle Works (GDD §6), in Roll of Arms order: Walls, Reserve, Tithe, Drill Yard.
@export var castle_works: Array[CastleWorkData] = []
## Relics 5-8 and 4 starting perks you buy with Unlock Points, in the order the page lists them.
@export var unlocks: Array[UnlockData] = []
## Points per price tier: 1 = a relic (15), 2 = a starting perk (25).
@export var prices: PackedInt32Array = PackedInt32Array([15, 25])
## No units are ever given or bought (GDD §4: the same 20 every run). Kept empty for old saves.
@export var free_after_run_1: Array[StringName] = []

## Starting perks (GDD §6), in menu order. Free ones first.
@export var starting_perks: Array[StartingPerkData] = []

@export_group("Unlock Points (GDD §6)")
@export var per_fight_won: int = 1
@export var per_night_survived: int = 3
@export var per_boss_beaten: int = 5
@export var for_run_win: int = 15
## The floor (GDD §6): this many points in your first `floor_runs` runs, otherwise 0. Give up run skips it.
@export var floor_points: int = 15
@export var floor_runs: int = 3
## Difficulty bonus: 1 + this x level (per mille). Easy / Assist: easy_pm.
@export var per_difficulty_pm: int = 100
@export var easy_pm: int = 1000


@export_group("Difficulty (GDD §6)")
## Levels 1-5; each adds its rule on top of the ones below.
@export var max_difficulty: int = 5
@export var easy_castle_health: int = 60
## Level 1: enemy budget x1.1, and this on nights 2-3 instead.
@export var l1_budget_pm: int = 1100
@export var l1_budget_mid_pm: int = 1150
## Level 2: max castle health -15 (from your max, so Walls still count) and Heal Castle costs more.
@export var l2_castle_less: int = 15
@export var l2_heal_prices: PackedInt32Array = PackedInt32Array([7, 10])
## Level 3: Reroll costs this.
@export var l3_reroll_price: int = 3
## Level 4: enemy budget x this, multiplied with level 1's.
@export var l4_budget_pm: int = 1120
## Level 5: no retry on the final boss, and enemy health +this per mille.
@export var l5_enemy_health_pm: int = 50


func unlock(id: StringName) -> UnlockData:
	for u: UnlockData in unlocks:
		if u.id == id:
			return u
	return null


func starting_perk(id: StringName) -> StartingPerkData:
	for p: StartingPerkData in starting_perks:
		if p.id == id:
			return p
	return null


func work(id: StringName) -> CastleWorkData:
	for w: CastleWorkData in castle_works:
		if w.id == id:
			return w
	return null


## Every Castle Works rank, relic and perk together (GDD §6: 715).
func total_price() -> int:
	var t: int = 0
	for w: CastleWorkData in castle_works:
		for p: int in w.prices:
			t += p
	for u: UnlockData in unlocks:
		t += price(u)
	return t


func price(u: UnlockData) -> int:
	return prices[clampi(u.tier, 1, prices.size()) - 1]


## Every target that needs an unlock (it is locked unless the profile has it).
func locked_targets() -> PackedStringArray:
	var out := PackedStringArray()
	for u: UnlockData in unlocks:
		out.append(String(u.target))
	return out
