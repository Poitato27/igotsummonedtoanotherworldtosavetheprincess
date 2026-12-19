## A building's medallion on the castle grounds: an iron disc with its sign, its name on a ribbon,
## a gold dot when there's something to buy. Grey with a stake when it isn't built yet.
class_name CastleSpot
extends PeriodButton

const R: float = 31.0

var building: BuildingData
var built: bool = true
## Something to buy or build here right now.
var dot: bool = false
## Blue ribbons between runs, red in the day.
var blue: bool = false
var selected: bool = false:
	set(v):
		selected = v
		queue_redraw()


func _init() -> void:
	super._init()
	custom_minimum_size = Vector2(170, 112)
	size = custom_minimum_size


## Hover only lights it; the panel follows clicks and the controller, not the mouse passing by.
func _on_hover() -> void:
	queue_redraw()


func center_offset() -> Vector2:
	return Vector2(size.x * 0.5, R + 6.0)


func _draw() -> void:
	var c: Vector2 = center_offset()
	var hot: bool = lit() or selected
	for i: int in 5:
		draw_circle(c + Vector2(0, 5), R + 6.0 - i * 1.4, Color(0, 0, 0, 0.12))
	if hot:
		draw_circle(c, R + 7.0, Color(Period.GOLD, 0.55))
	var rim: Color = Color("c9a24a") if built else Color("8a8478")
	var face: Color = Color("2b201a") if built else Color("4a4640")
	draw_circle(c, R + 3.0, Color(0, 0, 0, 0.7))
	draw_circle(c, R + 1.5, rim)
	draw_circle(c, R - 2.5, face)
	draw_circle(c + Vector2(-4, -5), R - 9.0, face.lightened(0.08))
	if built:
		Period.text_centered(self, Period.TITLE_FONT, 30, building.glyph, c + Vector2(0, -1), Period.CREAM, Color(0, 0, 0, 0.8))
	else:
		# A surveyor's stake with a little flag: a plot waiting for a building.
		draw_line(c + Vector2(-2, 15), c + Vector2(-2, -14), Color("d8c8a8"), 3.0)
		if Living.enabled:   # the little flag flutters
			Living.watch(self)
			Living.pennant(self, c + Vector2(-1, -14), 15.0, 10.0, Color("b8392c") if not blue else Color("3d62b0"), Living.clock(self))
		else:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-1, -14), c + Vector2(14, -9), c + Vector2(-1, -4)]), Color("b8392c") if not blue else Color("3d62b0"))
		draw_line(c + Vector2(-10, 15), c + Vector2(8, 15), Color("d8c8a8"), 2.0)
	if hot:
		draw_arc(c, R + 6.0, 0, TAU, 48, Period.GOLD, 3.0, true)
	if dot:
		var d: Vector2 = c + Vector2(R * 0.78, -R * 0.78)
		draw_circle(d, 9.0, Color(0, 0, 0, 0.6))
		draw_circle(d, 7.5, Period.GOLD)
		draw_circle(d + Vector2(-1.5, -1.5), 3.0, Color("fff0b0"))
		if Living.enabled:   # gold to spend here: the dot sparkles
			Living.watch(self)
			Living.sparkle(self, d, 9.0, Living.clock(self), 18.0, 0.25, 0.3)
	elif built and Living.enabled:   # the gold rim catches a sparkle now and then
		Living.watch(self)
		Living.sparkle(self, c + Vector2(-R * 0.62, -R * 0.62), R * 0.5, Living.clock(self), 19.0, 0.1, 0.3)
	var w: float = Period.TITLE_FONT.get_string_size(building.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 34.0
	var ry: float = c.y + R + 14.0
	if built:
		Ribbon.paint(self, Vector2(c.x, ry), w, 28.0, building.display_name, 19, blue)
	else:
		var band: PackedVector2Array = Period.round_rect(Rect2(c.x - w * 0.5, ry - 14.0, w, 28.0), 5.0)
		draw_colored_polygon(band, Color(0.18, 0.16, 0.14, 0.85))
		Period.outline(self, band, Color("8a8478"), 1.5)
		Period.text_centered(self, Period.TITLE_FONT, 19, building.display_name, Vector2(c.x, ry), Color("d8d0c0"))
