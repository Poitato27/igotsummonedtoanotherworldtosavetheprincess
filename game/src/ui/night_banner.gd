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
## The run map: the pip of the advisor's heroine night (-1 = none), drawn in her house color with a heart.
var heroine_pip: int = -1:
	set(v):
		heroine_pip = v
		queue_redraw()
var heroine_color: Color = Color.WHITE

const DISC_C := Vector2(76, 70)
const DISC_R: float = 60.0
const PIP_W: float = 34.0
## x of the first pip shield (the day screen tests and hover use it).
const PIP_X0: float = 76.0 + 60.0 + 22.0
const BAND_Y0: float = 36.0

## The pip the pad cursor is on (its tip shows under the banner), -1 = none.
var _pad_pip: int = -1
var _back_to: Control


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Takes the mouse only over the shields (for their tips), so the board under the rest still gets it.
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(620, 140)
	# Only takes focus while the pad reads the pips (pad_focus), so clicks and keys stay with the board.
	focus_mode = Control.FOCUS_NONE
	focus_exited.connect(func() -> void:
		_pad_pip = -1
		focus_mode = Control.FOCUS_NONE
		queue_redraw())


## True when the pips have tips to read.
func has_tips() -> bool:
	return not pip_tips.is_empty() and not pips.is_empty()


## Pad: puts the cursor on the pips (on this fight's) to read each wave's tip; left and right move,
## down, B or A give focus back to `back_to`. Returns false when there is nothing to read.
func pad_focus(back_to: Control = null) -> bool:
	if not has_tips():
		return false
	_back_to = back_to
	focus_mode = Control.FOCUS_ALL
	grab_focus()
	_pad_pip = maxi(0, pips.find(Pip.NOW))
	queue_redraw()
	return true


## The pip the pad cursor is on, or -1.
func pad_pip() -> int:
	return _pad_pip


func _gui_input(e: InputEvent) -> void:
	if _pad_pip < 0:
		return
	if e.is_action_pressed("ui_right", true):
		_pad_pip = mini(_pad_pip + 1, pips.size() - 1)
	elif e.is_action_pressed("ui_left", true):
		_pad_pip = maxi(_pad_pip - 1, 0)
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_accept") or (e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause")):
		_leave()
	else:
		return
	queue_redraw()
	accept_event()


func _leave() -> void:
	var back: Control = _back_to
	_back_to = null
	if back != null and is_instance_valid(back) and back.is_visible_in_tree() and back.focus_mode != Control.FOCUS_NONE:
		back.grab_focus()
	else:
		release_focus()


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
		if i == heroine_pip:
			_heroine_mark(pip_rect(i), pips[i])
		px += pip_w
	if _pad_pip >= 0 and _pad_pip < pips.size():
		var pr: Rect2 = pip_rect(_pad_pip).grow(5.0)
		draw_rect(pr, Color(0, 0, 0, 0.6), false, 5.0)
		draw_rect(pr, Period.GOLD, false, 2.5)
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
	if Living.enabled:   # a few stars twinkle in the night disc; the day disc catches a sparkle
		Living.watch(self)
		var lt: float = Living.clock(self)
		if not gold_disc:
			for k: int in 6:
				var at: Vector2 = c + Vector2(Living.hash1(k + 0.5) - 0.5, Living.hash1(k * 3.1 + 2.0) - 0.5) * r * 1.3
				var tw: float = 0.5 + 0.5 * sin(lt * (0.9 + k * 0.23) + k * 2.0)
				Living.star(self, at, 1.5 + tw * 2.5, 0.0, Color(1, 1, 0.95, 0.15 + tw * 0.55))
		else:
			Living.sparkle(self, c, r, lt, 14.0, 0.15, 0.6)
	Period.text_centered(self, Period.TITLE_FONT, 22, caption, c + Vector2(0, -22), Period.CREAM, Color(0, 0, 0, 0.5))
	Period.text_centered(self, Period.TITLE_FONT, 50, str(number), c + Vector2(0, 16), Period.CREAM, Color(0, 0, 0, 0.6))
	if _pad_pip >= 0 and _pad_pip < pip_tips.size():
		_pad_tip(pip_tips[_pad_pip], pip_rect(_pad_pip))


## The pad cursor's tip: a small parchment note hanging under the pip it is on.
func _pad_tip(text: String, under: Rect2) -> void:
	var fs: int = Period.SMALL
	var tw: float = Period.BODY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box := Rect2(maxf(DISC_C.x, under.get_center().x - 40.0), under.end.y + 26.0, tw + 28.0, fs + 20.0)
	var pts: PackedVector2Array = Period.round_rect(box, 8.0)
	Period.shadow(self, pts, Vector2(0, 4), 5.0, 0.5)
	draw_colored_polygon(pts, Color("efe0bd"))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color("5a4630"), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(under.get_center().x - 7.0, box.position.y + 1.0), Vector2(under.get_center().x + 7.0, box.position.y + 1.0), Vector2(under.get_center().x, box.position.y - 9.0)]), Color("efe0bd"))
	draw_string(Period.BODY_FONT, Vector2(box.position.x + 14.0, box.position.y + 10.0 + fs * 0.85), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Period.INK)


## Her night: the shield in her house color (gold tonight, cream once held) with a heart, so it reads
## without color too.
func _heroine_mark(r: Rect2, p: Pip) -> void:
	if p == Pip.FUTURE:
		var pts: PackedVector2Array = Period.shield_poly(r)
		draw_colored_polygon(pts, heroine_color)
	var heart: Color = Color("6a1a2a") if p != Pip.NOW else heroine_color.darkened(0.45)
	if p == Pip.DONE:
		heart = Color(heart, 0.45)
	Heraldry.draw(self, &"heart", r.get_center() + Vector2(0, 1), 7.0, heart)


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
	if Living.enabled and (p == Pip.NOW or (kind in [&"boss", &"final"] and p != Pip.DONE)):
		Living.watch(self)
		Living.sparkle(self, r.get_center() + Vector2(0, -r.size.y * 0.2), r.size.x * 0.6, Living.clock(self) + r.position.x * 0.1, 15.0 + r.position.x, 0.18, 0.5)
	if kind == &"hard" and p != Pip.DONE:
		# a small "!" so hard reads without color too
		Period.text_centered(self, Period.XBOLD_FONT, 16, "!", r.get_center() + Vector2(0, 3), Period.CREAM if p != Pip.NOW else Period.INK)
