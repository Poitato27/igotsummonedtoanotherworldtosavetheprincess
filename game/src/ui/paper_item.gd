## A text entry on parchment (title menu, pause menu): IM Fell ink, red when focused, dashed rule
## under it, optional small line under the text.
@tool
class_name PaperItem
extends PeriodButton

@export var sub: String = "":
	set(v):
		sub = v
		update_minimum_size()
		queue_redraw()
@export var font_size: int = 32
@export var rule: bool = true
@export var align_left: bool = false


func _get_minimum_size() -> Vector2:
	return Vector2(Period.TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 40.0, font_size * 1.55 + (22.0 if sub != "" else 0.0))


func _draw() -> void:
	if lit():
		var band := Period.round_rect(Rect2(Vector2(6, 3), size - Vector2(12, 6)), 6.0)
		draw_colored_polygon(band, Color(0.55, 0.36, 0.12, 0.13))
	var col: Color = Period.INK
	if disabled:
		col = Color(Period.INK3, 0.75)
	elif lit():
		col = Period.RED_TEXT
	var cy: float = size.y * 0.5 - (11.0 if sub != "" else 0.0)
	if align_left:
		var asc: float = Period.TITLE_FONT.get_ascent(font_size)
		draw_string(Period.TITLE_FONT, Vector2(18, cy + asc * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
	else:
		Period.text_centered(self, Period.TITLE_FONT, font_size, text, Vector2(size.x * 0.5, cy), col)
	if sub != "":
		Period.text_centered(self, Period.BOLD_FONT, Period.CAPTION, sub, Vector2(size.x * 0.5, cy + font_size * 0.62), Period.INK2)
	if rule:
		Period.dashed(self, Vector2(size.x * 0.06, size.y - 1), Vector2(size.x * 0.94, size.y - 1), Color(Period.INK3, 0.45), 3.0, 3.0, 1.0)
