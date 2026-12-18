## A text entry on parchment (title menu, pause menu): IM Fell ink, dashed rule under it, optional small
## line under the text. Focused: a darker band in a gold frame with an iron pointer on the left, so it reads
## from the couch. Disabled: faded ink, so it never looks like the focused row.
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
	return Vector2(Period.TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 80.0, font_size * 1.55 + (22.0 if sub != "" else 0.0))


func _draw() -> void:
	if lit():
		var band := Period.round_rect(Rect2(Vector2(6, 3), size - Vector2(12, 6)), 8.0)
		draw_colored_polygon(band, Color(0.45, 0.28, 0.08, 0.3))
		Period.outline(self, band, Period.GOLD_DARK, 3.0)
		Period.outline(self, Period.grow(band, -3.0), Color(Period.GOLD, 0.8), 1.5)
		# iron pointer with a gold edge, on the left
		var cy0: float = size.y * 0.5
		var tip := PackedVector2Array([Vector2(14, cy0 - 11), Vector2(32, cy0), Vector2(14, cy0 + 11)])
		draw_colored_polygon(Period.grow(tip, 2.0), Period.GOLD)
		draw_colored_polygon(tip, Period.IRON)
	var col: Color = Period.INK
	if disabled:
		col = Color(Period.INK3, 0.5)
	elif lit():
		col = Period.RED_TEXT
	var cy: float = size.y * 0.5 - (11.0 if sub != "" else 0.0)
	if align_left:
		var asc: float = Period.TITLE_FONT.get_ascent(font_size)
		draw_string(Period.TITLE_FONT, Vector2(18, cy + asc * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
	else:
		Period.text_centered(self, Period.TITLE_FONT, font_size, text, Vector2(size.x * 0.5, cy), col)
	if sub != "":
		Period.text_centered(self, Period.BOLD_FONT, Period.CAPTION, sub, Vector2(size.x * 0.5, cy + font_size * 0.62), Color(Period.INK2, 0.5) if disabled else Period.INK2)
	if rule:
		Period.dashed(self, Vector2(size.x * 0.06, size.y - 1), Vector2(size.x * 0.94, size.y - 1), Color(Period.INK3, 0.45), 3.0, 3.0, 1.0)
