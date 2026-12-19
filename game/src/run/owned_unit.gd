## A unit you own (on the board or the bench).
class_name OwnedUnit
extends RefCounted

var data: UnitData
var star: int = 1
## Gold paid in total (selling gives this back). A free unit sells for 0.
var paid: int = 0
## Shop copies this unit stands for that never came out of the pool (Train recruit with too few copies
## left). Selling gives back only the copies really taken.
var short: int = 0
## The gear this unit wears (GearData id), or empty, and the night it was taken. One piece per unit.
var gear: StringName = &""
var gear_night: int = 0


func _init(p_data: UnitData = null, p_star: int = 1, p_paid: int = 0) -> void:
	data = p_data
	star = p_star
	paid = p_paid


## How many shop copies this unit stands for (1 / 3 / 9, less any it is short).
func copies() -> int:
	return maxi(0, [1, 3, 9][clampi(star, 1, 3) - 1] - short)
