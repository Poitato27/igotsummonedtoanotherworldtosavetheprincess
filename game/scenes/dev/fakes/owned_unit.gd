## DEV FAKE of the LOGIC agent's OwnedUnit (contract API). Delete when the real one lands.
class_name OwnedUnit
extends RefCounted

var data: UnitData
var star: int = 1
var paid: int = 0


func _init(d: UnitData = null, s: int = 1, p: int = 0) -> void:
	data = d
	star = s
	paid = p
