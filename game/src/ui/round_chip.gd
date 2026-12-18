## Round iron-rimmed chip with a picture (a Heraldry charge) or a glyph, and a caption under it (enemy
## type and night modifiers).
@tool
class_name RoundChip
extends Control

@export var glyph: String = "":
	set(v):
		glyph = v
		queue_redraw()
## Heraldry charge drawn instead of the glyph (&"" = the glyph).
@export var charge: StringName = &"":
	set(v):
		charge = v
		queue_redraw()
@export var caption: String = "":
	set(v):
		caption = v
		queue_redraw()
@export var chip_color: Color = Color("8e2a22"):
	set(v):
		chip_color = v
		queue_redraw()
@export var radius: float = 28.0
@export var dark_caption: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(maxf(radius * 2.0 + 12.0, Period.XBOLD_FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION).x + 8.0), radius * 2.0 + (30.0 if caption != "" else 8.0))


func _draw() -> void:
	var c := Vector2(size.x * 0.5, radius + 4.0)
	for i: int in 3:
		draw_circle(c + Vector2(0, 3), radius + 4.0 - i, Color(0, 0, 0, 0.15))
	draw_circle(c, radius + 2.5, Color("1a1214"))
	draw_circle(c, radius + 1.0, Color("c9b08a"))
	for i: int in 8:
		var t: float = float(i) / 8.0
		draw_circle(c + Vector2(-4, -5) * t, (radius - 2.0) * (1.0 - t * 0.8), chip_color.darkened(0.3).lerp(chip_color.lightened(0.2), t))
	if Heraldry.has(charge):
		Heraldry.draw(self, charge, c, radius * 0.58, Color("fbf3e0"))
	else:
		Period.text_centered(self, Period.XBOLD_FONT, int(radius * 0.95), glyph, c, Color("fbf3e0"), Color(0, 0, 0, 0.5))
	if caption != "":
		var col: Color = Period.INK if dark_caption else Period.CREAM
		Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION, caption, Vector2(c.x, c.y + radius + 14.0), col, Color(0, 0, 0, 0.0) if dark_caption else Color(0, 0, 0, 0.85))
