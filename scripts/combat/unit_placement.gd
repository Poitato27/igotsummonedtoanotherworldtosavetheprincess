## A unit put on a hex before a fight (yours or an enemy).
class_name UnitPlacement
extends RefCounted

var data: UnitData
var star: int = 1
var hex: int = Hex.INVALID
## Stats come from this cost (0 = the unit's own cost). The partner always uses 3-cost stats.
var stat_cost: int = 0
## Your partner (her ask and her cut-in read it).
var is_partner: bool = false
## Extra start mana (Rested, Mana Crystals).
var start_mana: int = 0
## % bonuses from things that are not units (Night Effect, Midnight Bonus, relics), per mille,
## indexed by Stat.Kind. Already cut to the buff limit by the night. Empty = none.
var bonus_pm: PackedInt32Array = PackedInt32Array()
## Base health and attack per mille, after stars and before % bonuses (Drill Yard, partner levers; GDD §8a).
var base_health_pm: int = 1000
## Enemies: how many times tonight's enemy-type rule applies (elites x2, GDD §3).
var rule_x: int = 1
## Iron Wall: damage taken per mille (900 = 10% less).
var taken_pm: int = 1000
## Field Medic: the first heal of the fight × this.
var first_heal_x: int = 1
var base_attack_pm: int = 1000
## Last Stand-style guard (partner perk): once a fight, under `guard_below_pm` health, take
## `guard_cut_pm` less damage for `guard_ticks`. 0 = none.
var guard_below_pm: int = 0
var guard_cut_pm: int = 0
var guard_ticks: int = 0


func _init(p_data: UnitData = null, p_star: int = 1, p_hex: int = Hex.INVALID) -> void:
	data = p_data
	star = p_star
	hex = p_hex


func bonus(stat: Stat.Kind) -> int:
	return bonus_pm[stat] if stat < bonus_pm.size() else 0


func cost_for_stats() -> int:
	return stat_cost if stat_cost > 0 else data.cost
