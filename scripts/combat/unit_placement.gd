## A unit put on a hex before a fight (yours or an enemy).
class_name UnitPlacement
extends RefCounted

var data: UnitData
var star: int = 1
var hex: int = Hex.INVALID


func _init(p_data: UnitData = null, p_star: int = 1, p_hex: int = Hex.INVALID) -> void:
	data = p_data
	star = p_star
	hex = p_hex
