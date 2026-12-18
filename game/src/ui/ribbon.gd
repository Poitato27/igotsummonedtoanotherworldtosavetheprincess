## Cloth ribbon with notched, folded tails and gold stitching. Used for panel titles and the name on
## the unit sheet; as a node it centres itself in its own rect.
@tool
class_name Ribbon
extends Control

@export var text: String = "":
	set(v):
		text = v
		queue_redraw()
@export var font_size: int = 30
@export var blue: bool = false:
	set(v):
		blue = v
		queue_redraw()
@export var width: float = 0.0   # 0 = fit the text


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	return Vector2(_w(), font_size * 1.7)


func _w() -> float:
	if width > 0.0:
		return width
	return Period.TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 100.0


func _draw() -> void:
	paint(self, Vector2(size.x * 0.5, (size.y - font_size * 1.7) * 0.5 + font_size * 0.85), _w(), font_size * 1.7, text, font_size, blue)


## Paints a ribbon whose band is centred on (center.x, center.y) — center.y is the band's middle.
static func paint(ci: CanvasItem, center: Vector2, w: float, h: float, text: String, size: int, is_blue: bool) -> void:
	var mat: Period.Mat = Period.Mat.CLOTH_BLUE if is_blue else Period.Mat.CLOTH_RED
	var x0: float = center.x - w * 0.5
	var x1: float = center.x + w * 0.5
	var y0: float = center.y - h * 0.5
	var y1: float = center.y + h * 0.5
	var tail: float = h * 0.55
	var drop: float = h * 0.28
	# folded tails behind the band, a little lower
	var lt := PackedVector2Array([Vector2(x0 + tail, y0 + drop), Vector2(x0 + tail, y1 + drop),
		Vector2(x0 - tail * 0.6, y1 + drop), Vector2(x0 - tail * 0.15, (y0 + y1) * 0.5 + drop), Vector2(x0 - tail * 0.6, y0 + drop)])
	var rt := PackedVector2Array([Vector2(x1 - tail, y0 + drop), Vector2(x1 + tail * 0.6, y0 + drop),
		Vector2(x1 + tail * 0.15, (y0 + y1) * 0.5 + drop), Vector2(x1 + tail * 0.6, y1 + drop), Vector2(x1 - tail, y1 + drop)])
	for t: PackedVector2Array in [lt, rt]:
		Period.shadow(ci, t, Vector2(0, 4), 5.0, 0.5)
		Period.fill(ci, t, mat, 1.0, Color(0.55, 0.5, 0.5))
		Period.outline(ci, t, Color(0, 0, 0, 0.5), 1.0)
	var notch: float = w * 0.035
	var band := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1 - notch, center.y),
		Vector2(x1, y1), Vector2(x0, y1), Vector2(x0 + notch, center.y)])
	Period.shadow(ci, band, Vector2(0, 5), 6.0, 0.55)
	# draw_polygon needs convex input for the textured fill; split the notched band in two halves
	var left := PackedVector2Array([Vector2(x0, y0), Vector2(center.x, y0), Vector2(center.x, y1), Vector2(x0, y1), Vector2(x0 + notch, center.y)])
	var right := PackedVector2Array([Vector2(center.x, y0), Vector2(x1, y0), Vector2(x1 - notch, center.y), Vector2(x1, y1), Vector2(center.x, y1)])
	Period.fill(ci, left, mat)
	Period.fill(ci, right, mat)
	ci.draw_line(Vector2(x0 + notch * 0.4, y0 + 2), Vector2(x1 - notch * 0.4, y0 + 2), Color(1, 1, 1, 0.18), 2.0)
	ci.draw_line(Vector2(x0 + notch * 0.4, y1 - 2), Vector2(x1 - notch * 0.4, y1 - 2), Color(0, 0, 0, 0.3), 3.0)
	Period.dashed(ci, Vector2(x0 + w * 0.06, y1 - 6), Vector2(x1 - w * 0.06, y1 - 6), Color(Period.GOLD, 0.55), 5.0, 4.0, 1.5)
	Period.dashed(ci, Vector2(x0 + w * 0.06, y0 + 5), Vector2(x1 - w * 0.06, y0 + 5), Color(Period.GOLD, 0.35), 5.0, 4.0, 1.2)
	var shade := Color("3a0c08") if not is_blue else Color("0c1430")
	Period.text_centered(ci, Period.TITLE_FONT, size, text, center + Vector2(0, -1), Period.CREAM, shade)
