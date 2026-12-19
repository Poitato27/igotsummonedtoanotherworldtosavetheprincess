## A unit put on a hex before a fight (yours or an enemy).
class_name UnitPlacement
extends RefCounted

var data: UnitData
var star: int = 1
var hex: int = Hex.INVALID
## Extra start mana.
var start_mana: int = 0
## % bonuses from things that are not units (building buys, boons, night modifiers), per mille,
## indexed by Stat.Kind. Empty = none.
var bonus_pm: PackedInt32Array = PackedInt32Array()
## Enemies: how many times tonight's enemy type rule counts (elites x2).
var rule_x: int = 1
## Flat armor from buys (the Armory's Shield wall).
var armor_flat: int = 0
## Shield at fight start, per mille of max health, lasts the whole fight (the Chapel's Holy water).
var shield_pm: int = 0
## Gear (GearData.apply): the piece's id, its effect (GearData.Effect) and its two numbers. No gear
## (gear_effect 0) = the fight plays exactly as before.
var gear: StringName = &""
var gear_effect: int = 0
var gear_value: int = 0
var gear_ticks: int = 0


func _init(p_data: UnitData = null, p_star: int = 1, p_hex: int = Hex.INVALID) -> void:
	data = p_data
	star = p_star
	hex = p_hex


func bonus(stat: Stat.Kind) -> int:
	return bonus_pm[stat] if stat < bonus_pm.size() else 0


## Adds a % bonus (per mille) to one stat.
func add_bonus(stat: Stat.Kind, pm: int) -> void:
	if bonus_pm.size() <= stat:
		bonus_pm.resize(Stat.Kind.size())
	bonus_pm[stat] += pm


## Copies the gear onto another placement (the ghost elite's piece onto the real fight's elite).
func copy_gear_to(p: UnitPlacement) -> void:
	p.gear = gear
	p.gear_effect = gear_effect
	p.gear_value = gear_value
	p.gear_ticks = gear_ticks
