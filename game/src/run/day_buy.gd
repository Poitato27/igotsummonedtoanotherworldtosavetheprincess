## One line in the day screen's "Ready to buy" list. Buy it with RunState.buy_day(id).
class_name DayBuy
extends RefCounted

var id: StringName = &""
var display_name: String = ""
## What it does, in one plain line.
var effect_text: String = ""
var price: int = 0
## Building id (game/data/buildings/).
var building: StringName = &""
## &"night" (lasts tonight), &"run" (rest of the run) or &"now" (a one-off buy: happens right away).
var kind: StringName = &"run"
## False when you can't buy it right now (not enough gold, or waiting). `why_not` says why.
var can_buy: bool = true
var why_not: String = ""
## Gold you still need for it (0 when you have enough or something else stops it).
var need_gold: int = 0
## What you pick when you buy it (&"" = nothing; see CastleBuys.options()).
var pick: StringName = &""
## A power buy (costs extra as the 3rd, 4th, 5th buy of the day).
var power: bool = true


func _init(p_id: StringName = &"", p_name: String = "", p_text: String = "", p_price: int = 0, p_building: StringName = &"", p_kind: StringName = &"run") -> void:
	id = p_id
	display_name = p_name
	effect_text = p_text
	price = p_price
	building = p_building
	kind = p_kind
