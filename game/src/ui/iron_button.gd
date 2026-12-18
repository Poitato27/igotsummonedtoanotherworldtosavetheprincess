## Iron pill button for small actions (Back, Reroll, Hang Out, See the tally). Can carry a price.
@tool
class_name IronButton
extends PeriodButton

@export var price: int = -1:   # -1 = no price
	set(v):
		price = v
		update_minimum_size()
		queue_redraw()
@export var font_size: int = Period.SMALL
@export var icon_text: String = ""   # one glyph drawn before the text (e.g. a heart)
@export var icon_color: Color = Color("e86a8a")
@export var round_only: bool = false  # a round iron knob (menu, lock)


func _get_minimum_size() -> Vector2:
	if round_only:
		return Vector2(46, 46)
	var w: float = Period.XBOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 44.0
	if price >= 0:
		w += 44.0
	if icon_text != "":
		w += 26.0
	return Vector2(w, 46)


func _draw() -> void:
	var r := Rect2(Vector2(0, 0), size)
	var pts: PackedVector2Array
	if round_only:
		var d: float = minf(size.x, size.y)
		pts = Period.circle_poly(size * 0.5, d * 0.5 - 2.0, 40)
	else:
		var h: float = minf(size.y, 46.0)
		var pr := Rect2(2.0, (size.y - h) * 0.5 + 2.0, size.x - 4.0, h - 4.0)
		pts = Period.round_rect(pr, minf(pr.size.x, pr.size.y) * 0.5 - 0.5)
	var pressed_now: bool = get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED or (toggle_mode and button_pressed)
	Period.shadow(self, pts, Vector2(0, 3), 4.0, 0.7)
	var tint: Color = Color.WHITE
	if disabled:
		tint = Color(0.6, 0.6, 0.6)
	elif pressed_now:
		tint = Color(0.75, 0.75, 0.78)
	elif lit():
		tint = Color(1.25, 1.22, 1.15)
	Period.fill(self, pts, Period.Mat.METAL, 0.5, tint)
	Period.outline(self, Period.grow(pts, -2.5), Color(1, 1, 1, 0.14), 1.5)
	Period.outline(self, pts, Color("0b0806"), 2.0)
	if has_focus() and not disabled:
		Period.outline(self, Period.grow(pts, 4.0), Period.GOLD, 2.5)
	var col: Color = Period.CREAM if not disabled else Color("9a948a")
	var x: float = 22.0
	var cy: float = size.y * 0.5
	if round_only:
		Period.text_centered(self, Period.XBOLD_FONT, font_size, text, size * 0.5, col, Color(0, 0, 0, 0.8))
		return
	var text_w: float = Period.XBOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var total: float = text_w + (44.0 if price >= 0 else 0.0) + (26.0 if icon_text != "" else 0.0)
	x = (size.x - total) * 0.5
	if icon_text != "":
		Period.text_centered(self, Period.XBOLD_FONT, font_size + 2, icon_text, Vector2(x + 9, cy), icon_color, Color(0, 0, 0, 0.6))
		x += 26.0
	Period.text_centered(self, Period.XBOLD_FONT, font_size, text, Vector2(x + text_w * 0.5, cy), col, Color(0, 0, 0, 0.8))
	x += text_w + 10.0
	if price >= 0:
		Coin.paint(self, Vector2(x + 10, cy), 10.0, "", disabled)
		Period.text_centered(self, Period.XBOLD_FONT, font_size - 1, str(price), Vector2(x + 30, cy), Period.GOLD if not disabled else Color("9a948a"), Color(0, 0, 0, 0.8))
