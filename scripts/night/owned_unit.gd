## A unit you own tonight (on the bench or the board).
class_name OwnedUnit
extends RefCounted

var data: UnitData
var star: int = 1


func _init(p_data: UnitData = null, p_star: int = 1) -> void:
	data = p_data
	star = p_star
