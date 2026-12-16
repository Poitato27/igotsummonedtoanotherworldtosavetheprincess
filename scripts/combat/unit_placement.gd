## A unit put on a hex before a fight (yours or an enemy).
class_name UnitPlacement
extends RefCounted

var data: UnitData
var star: int = 1
var hex: int = Hex.INVALID
## Stats come from this cost (0 = the unit's own cost). The partner always uses 3-cost stats.
var stat_cost: int = 0
## Extra start mana (Rested, Mana Crystals).
var start_mana: int = 0
## % bonuses from things that are not units (Night Effect, Midnight Bonus, relics), per mille,
## indexed by Stat.Kind. Already cut to the buff limit by the night. Empty = none.
var bonus_pm: PackedInt32Array = PackedInt32Array()


func _init(p_data: UnitData = null, p_star: int = 1, p_hex: int = Hex.INVALID) -> void:
	data = p_data
	star = p_star
	hex = p_hex


func bonus(stat: Stat.Kind) -> int:
	return bonus_pm[stat] if stat < bonus_pm.size() else 0


func cost_for_stats() -> int:
	return stat_cost if stat_cost > 0 else data.cost
