## Top-left of the day and night screens: a big round disc ("Day 3" / "Night 3") with a red cloth
## banner of shields behind it (nights of the run, or fights of the night) and a short line of text.
@tool
class_name NightBanner
extends Control

enum Pip { DONE, NOW, FUTURE, ELITE }

@export var caption: String = "Night":
	set(v):
		caption = v
		queue_redraw()
@export var number: int = 1:
	set(v):
		number = v
		queue_redraw()
@export var gold_disc: bool = false:   # day = warm gold disc, night = deep blue
	set(v):
		gold_disc = v
		queue_redraw()
@export var line: String = "":
	set(v):
		line = v
		queue_redraw()
var pips: Array[Pip] = []:
	set(v):
		pips = v
		queue_redraw()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(620, 140)


func _draw() -> void:
	var c := Vector2(76, 70)
	var r: float = 60.0
	# banner behind the disc
	var pip_w: float = 34.0
	var text_w: float = Period.XBOLD_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL).x
	var x0: float = c.x + 40.0
	var x1: float = c.x + r + 18.0 + pips.size() * pip_w + text_w + 46.0
	var y0: float = 36.0
	var y1: float = 80.0
	var band := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1 - 22.0, (y0 + y1) * 0.5), Vector2(x1, y1), Vector2(x0, y1)])
	Period.shadow(self, band, Vector2(0, 5), 6.0, 0.6)
	var a := PackedVector2Array([Vector2(x0, y0), Vector2(x1 - 30.0, y0), Vector2(x1 - 30.0, y1), Vector2(x0, y1)])
	var b := PackedVector2Array([Vector2(x1 - 30.0, y0), Vector2(x1, y0), Vector2(x1 - 22.0, (y0 + y1) * 0.5), Vector2(x1, y1), Vector2(x1 - 30.0, y1)])
	Period.fill(self, a, Period.Mat.CLOTH_RED)
	Period.fill(self, b, Period.Mat.CLOTH_RED)
	draw_line(Vector2(x0, y0 + 2), Vector2(x1 - 4, y0 + 2), Color(1, 1, 1, 0.15), 2.0)
	Period.dashed(self, Vector2(x0 + 10, y1 - 5), Vector2(x1 - 30, y1 - 5), Color(Period.GOLD, 0.45), 5.0, 4.0, 1.2)
	var px: float = c.x + r + 22.0
	for p: Pip in pips:
		_shield(Rect2(px, y0 + 7, 22, 28), p)
		px += pip_w
	var ty: float = (y0 + y1) * 0.5 + 6.0
	draw_string(Period.XBOLD_FONT, Vector2(px + 4, ty + 1), line, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Color(0, 0, 0, 0.7))
	draw_string(Period.XBOLD_FONT, Vector2(px + 4, ty - 1), line, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.CREAM)
	# the disc
	for i: int in 5:
		draw_circle(c + Vector2(0, 6), r + 7.0 - i * 1.5, Color(0, 0, 0, 0.14))
	draw_circle(c, r + 4.0, Color("2c2b2e"))
	draw_circle(c, r + 2.5, Color("c9a35a"))
	var inner: Color = Color("2d4f9a") if not gold_disc else Color("d08a3a")
	var outer: Color = Color("142a5a") if not gold_disc else Color("8a4a1a")
	for i: int in 12:
		var t: float = float(i) / 12.0
		draw_circle(c + Vector2(-10, -12) * t, r * (1.0 - t * 0.85), outer.lerp(inner.lightened(0.15), t))
	Period.text_centered(self, Period.TITLE_FONT, 22, caption, c + Vector2(0, -22), Period.CREAM, Color(0, 0, 0, 0.5))
	Period.text_centered(self, Period.TITLE_FONT, 50, str(number), c + Vector2(0, 16), Period.CREAM, Color(0, 0, 0, 0.6))


func _shield(r: Rect2, p: Pip) -> void:
	var pts := Period.shield_poly(r)
	var col: Color = Color("2a1a10")
	match p:
		Pip.DONE:
			col = Color("efe0bd")
		Pip.NOW:
			col = Period.GOLD
		Pip.ELITE:
			col = Color("5a1410")
	draw_colored_polygon(Period.grow(pts, 2.0), Color("120a05"))
	draw_colored_polygon(pts, col)
