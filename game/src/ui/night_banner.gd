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
## One short text per pip (that fight's wave), shown when the mouse points at the shield. Empty: no tips.
var pip_tips: PackedStringArray = PackedStringArray()
## The run map (day screen): each night's kind (&"calm", &"normal", &"hard", &"boss", &"final"), parallel
## to `pips`. Each kind has its own shield shape and color. Empty = plain shields (the night screen).
var pip_kinds: Array[StringName] = []:
	set(v):
		pip_kinds = v
		queue_redraw()

const DISC_C := Vector2(76, 70)
const DISC_R: float = 60.0
const PIP_W: float = 34.0
## x of the first pip shield (the day screen tests and hover use it).
const PIP_X0: float = 76.0 + 60.0 + 22.0
const BAND_Y0: float = 36.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Takes the mouse only over the shields (for their tips), so the board under the rest still gets it.
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(620, 140)


## The shield rect of pip i, in this control's space.
func pip_rect(i: int) -> Rect2:
	return Rect2(DISC_C.x + DISC_R + 22.0 + i * PIP_W, BAND_Y0 + 7.0, 22.0, 28.0)


## Which pip is at p, or -1.
func pip_at(p: Vector2) -> int:
	for i: int in pips.size():
		if pip_rect(i).grow_individual(6, 6, 6, 6).has_point(p):
			return i
	return -1


func _has_point(p: Vector2) -> bool:
	return not pip_tips.is_empty() and pip_at(p) >= 0


func _get_tooltip(at: Vector2) -> String:
	var i: int = pip_at(at)
	return pip_tips[i] if i >= 0 and i < pip_tips.size() else ""


func _draw() -> void:
	var c := DISC_C
	var r: float = DISC_R
	# banner behind the disc
	var pip_w: float = PIP_W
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
	for i: int in pips.size():
		_shield(pip_rect(i), pips[i], pip_kinds[i] if i < pip_kinds.size() else &"")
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


func _shield(r: Rect2, p: Pip, kind: StringName = &"") -> void:
	var col: Color = Color("2a1a10")
	match kind:
		&"calm":
			col = Color("3d5a3a")
		&"hard":
			col = Color("7a3a12")
		&"boss", &"final":
			col = Color("5a1410")
	match p:
		Pip.DONE:
			col = Color("efe0bd")
		Pip.NOW:
			col = Period.GOLD
		Pip.ELITE:
			col = Color("5a1410")
	var pts: PackedVector2Array
	match kind:
		&"calm":   # small round-bottomed shield
			pts = Period.round_rect(Rect2(r.position + Vector2(2, 5), r.size - Vector2(4, 8)), 8.0)
		&"hard":   # shield with a spiked top
			pts = Period.shield_poly(Rect2(r.position + Vector2(0, 4), r.size - Vector2(0, 4)))
			var spikes := PackedVector2Array([r.position + Vector2(0, 6), r.position + Vector2(4, -1), r.position + Vector2(8, 5), r.position + Vector2(11, -3), r.position + Vector2(14, 5), r.position + Vector2(18, -1), r.position + Vector2(22, 6)])
			draw_colored_polygon(Period.grow(spikes, 1.5), Color("120a05"))
			draw_colored_polygon(spikes, col)
		&"boss", &"final":   # bigger shield with a crown
			var big := r.grow(3.0)
			pts = Period.shield_poly(Rect2(big.position + Vector2(0, 6), big.size - Vector2(0, 6)))
			var crown := PackedVector2Array([big.position + Vector2(2, 9), big.position + Vector2(2, 0), big.position + Vector2(8, 5), big.position + Vector2(14, -3), big.position + Vector2(20, 5), big.position + Vector2(26, 0), big.position + Vector2(26, 9)])
			draw_colored_polygon(Period.grow(crown, 1.5), Color("120a05"))
			draw_colored_polygon(crown, Period.GOLD)
		_:
			pts = Period.shield_poly(r)
	draw_colored_polygon(Period.grow(pts, 2.0), Color("120a05"))
	draw_colored_polygon(pts, col)
	if kind == &"hard" and p != Pip.DONE:
		# a small "!" so hard reads without color too
		Period.text_centered(self, Period.XBOLD_FONT, 16, "!", r.get_center() + Vector2(0, 3), Period.CREAM if p != Pip.NOW else Period.INK)
