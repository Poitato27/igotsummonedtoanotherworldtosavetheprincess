## Everything between runs (GDD §6), in one file: data/meta/meta_content.tres.
class_name MetaContent
extends Resource

## The 18 unlocks, in the order the Unlocks page lists them.
@export var unlocks: Array[UnlockData] = []
## Points per price tier.
@export var prices: PackedInt32Array = PackedInt32Array([15, 25, 40])
## Given free at the end of run 1 (shown in the run-end screen's Unlock Points row).
@export var free_after_run_1: Array[StringName] = [&"elven_ranger", &"elven_druid"]

## Starting perks (GDD §6), in menu order. Free ones first.
@export var starting_perks: Array[StartingPerkData] = []

@export_group("Unlock Points (GDD §6)")
@export var per_fight_won: int = 1
@export var per_night_survived: int = 3
@export var per_boss_beaten: int = 5
@export var for_run_win: int = 15
## The floor: this many points if you won at least `floor_fights` fights, or in your first `floor_runs` runs.
@export var floor_points: int = 8
@export var floor_fights: int = 4
@export var floor_runs: int = 3
## Difficulty bonus: 1 + this x level (per mille). Easy: easy_pm.
@export var per_difficulty_pm: int = 100
@export var easy_pm: int = 750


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


func price(u: UnlockData) -> int:
	return prices[clampi(u.tier, 1, prices.size()) - 1]


## Every target that needs an unlock (it is locked unless the profile has it).
func locked_targets() -> PackedStringArray:
	var out := PackedStringArray()
	for u: UnlockData in unlocks:
		out.append(String(u.target))
	return out
