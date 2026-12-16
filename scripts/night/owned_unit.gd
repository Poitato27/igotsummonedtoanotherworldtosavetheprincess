## A unit you own tonight (on the bench or the board).
class_name OwnedUnit
extends RefCounted

var data: UnitData
var star: int = 1
## Unique per night (for logs and "your highest-cost unit" bonuses).
var uid: int = 0
## Gold paid for its bought copies: selling gives exactly this back (GDD §4).
var paid: int = 0
## Shop copies it holds (go back to the pool when it is sold): 1 / 3 / 9 by star.
var copies: int = 1
## The partner: can't be bought, sold or combined; uses 3-cost stats.
var is_partner: bool = false


func _init(p_data: UnitData = null, p_star: int = 1) -> void:
	data = p_data
	star = p_star
