## The shop lock on the shelf: an iron pill with a padlock that shows open or shut, and the word
## "Lock" (or "Locked" while it's on). Pressed = locked. It carries its own button prompt (Y / E).
class_name LockButton
extends IronButton

const W: float = 118.0


func _init() -> void:
	super._init()
	toggle_mode = true
	font_size = Period.SMALL
	tooltip_text = "Lock the shop to keep these cards for the next fight."


func _ready() -> void:
	ButtonPrompt.attach(self, &"lock_shop")


## The tooltip follows the lock (set_pressed_no_signal doesn't tell us when it changes).
func _get_tooltip(_at: Vector2) -> String:
	return "The shop is locked, so these cards stay for the next fight. Press to unlock it." if button_pressed \
			else "Lock the shop to keep these cards for the next fight."


func label() -> String:
	return "Locked" if button_pressed else "Lock"


func _get_minimum_size() -> Vector2:
	return Vector2(W, 46)


func _draw() -> void:
	var h: float = minf(size.y, 46.0)
	var pr := Rect2(2.0, (size.y - h) * 0.5 + 2.0, size.x - 4.0, h - 4.0)
	var pts := Period.round_rect(pr, pr.size.y * 0.5 - 0.5)
	var locked: bool = button_pressed
	Period.shadow(self, pts, Vector2(0, 3), 4.0, 0.7)
	var tint: Color = Color.WHITE
	if disabled:
		tint = Color(0.6, 0.6, 0.6)
	elif locked:
		tint = Color(1.15, 0.95, 0.7)   # warm brass while it's on
	elif lit():
		tint = Color(1.25, 1.22, 1.15)
	Period.fill(self, pts, Period.Mat.METAL, 0.5, tint)
	Period.outline(self, Period.grow(pts, -2.5), Color(1, 1, 1, 0.14), 1.5)
	Period.outline(self, pts, Color("0b0806") if not locked else Period.GOLD_DARK, 2.0)
	if has_focus() and not disabled:
		Period.outline(self, Period.grow(pts, 4.0), Period.GOLD, 2.5)
	var col: Color = Period.CREAM if not disabled else Color("9a948a")
	var cy: float = size.y * 0.5
	paint_padlock(self, Vector2(28, cy + 2), 11.0, locked, Period.GOLD if locked else col)
	if locked and not disabled and Living.enabled:   # a locked brass padlock catches a sparkle now and then
		Living.watch(self)
		Living.sparkle(self, Vector2(28, cy - 4), 8.0, Living.clock(self), 16.0, 0.18, 0.4)
	var tx: float = 44.0
	var tw: float = Period.XBOLD_FONT.get_string_size(label(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	Period.text_centered(self, Period.XBOLD_FONT, font_size, label(), Vector2(tx + tw * 0.5, cy), col, Color(0, 0, 0, 0.8))


## A padlock about 2 * s tall: body plus shackle, the shackle lifted and swung open when not locked.
static func paint_padlock(ci: CanvasItem, c: Vector2, s: float, locked: bool, col: Color) -> void:
	var body := Rect2(c.x - s * 0.85, c.y - s * 0.15, s * 1.7, s * 1.2)
	var arc_c := Vector2(c.x, c.y - s * 0.2) if locked else Vector2(c.x + s * 0.55, c.y - s * 0.75)
	var r: float = s * 0.55
	ci.draw_arc(arc_c + Vector2(0, 1), r, PI, TAU, 14, Color(0, 0, 0, 0.6), s * 0.32, true)
	ci.draw_arc(arc_c, r, PI, TAU, 14, col, s * 0.24, true)
	var leg: float = s * 0.35 if locked else s * 0.2
	ci.draw_line(arc_c + Vector2(-r, 0), arc_c + Vector2(-r, leg), col, s * 0.24, true)
	if locked:
		ci.draw_line(arc_c + Vector2(r, 0), arc_c + Vector2(r, leg), col, s * 0.24, true)
	var bp := Period.round_rect(body, s * 0.22)
	ci.draw_colored_polygon(Period.grow(bp, 1.5), Color(0, 0, 0, 0.7))
	ci.draw_colored_polygon(bp, col)
	ci.draw_circle(Vector2(c.x, body.get_center().y - s * 0.08), s * 0.18, Color(0, 0, 0, 0.65))
	ci.draw_line(Vector2(c.x, body.get_center().y), Vector2(c.x, body.get_center().y + s * 0.35), Color(0, 0, 0, 0.65), s * 0.14)
