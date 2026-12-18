## A small parchment disc with a number and a caption under it (Health / Attack / Range). Pointing at it
## says in plain words what the number means ("Range 1: hits enemies right next to this unit.").
class_name StatDisc
extends Control

var value: String = ""
var caption: String = ""


func _init(v: String = "", cap: String = "") -> void:
	value = v
	caption = cap
	custom_minimum_size = Vector2(84, 92)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = explain(cap, v)


func set_value(v: String) -> void:
	value = v
	tooltip_text = explain(caption, v)
	queue_redraw()


## Plain words for a stat disc.
static func explain(cap: String, v: String) -> String:
	match cap.to_lower():
		"health":
			return "Health %s: how much damage this unit can take before it falls." % v
		"attack":
			return "Attack %s: the damage of each normal hit, before the target's armor." % v
		"range":
			if v == "1":
				return "Range 1: hits enemies right next to this unit."
			return "Range %s: hits enemies up to %s hexes away." % [v, v]
	return ""


func _draw() -> void:
	var c := Vector2(size.x * 0.5, 30)
	var r: float = 27.0
	for i: int in 3:
		draw_circle(c + Vector2(0, 3), r + 4.0 - i, Color(0, 0, 0, 0.12))
	draw_circle(c, r + 3.0, Color("6a4a2a"))
	draw_circle(c, r + 1.5, Color("c9a35a"))
	Period.fill(self, Period.circle_poly(c, r, 40), Period.Mat.PARCH, 1.0, Color(1.06, 1.04, 1.0))
	Period.text_centered(self, Period.XBOLD_FONT, Period.LARGE if value.length() < 4 else Period.SMALL, value, c, Period.INK)
	Period.text_centered(self, Period.BOLD_FONT, Period.CAPTION, caption.to_upper(), Vector2(c.x, 80), Period.INK2)
