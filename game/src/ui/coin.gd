## A gold coin with a number on it (the big gold count) or a small price coin.
@tool
class_name Coin
extends Control

@export var value: String = "0":
	set(v):
		value = v
		queue_redraw()
@export var radius: float = 40.0:
	set(v):
		radius = v
		update_minimum_size()
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	return Vector2(radius * 2.0 + 8.0, radius * 2.0 + 8.0)


func _draw() -> void:
	paint(self, size * 0.5, radius, value, false)


## Shows a new amount: the number counts to it and the coin bumps (bigger when gold comes in).
func show_amount(n: int) -> void:
	var old: int = int(value) if value.is_valid_int() else n
	if old == n:
		value = str(n)
		return
	UiFx.roll(self, old, n, func(v: int) -> void: value = str(v), 0.6 if n > old else 0.35)
	UiFx.pop(self, 1.12 if n > old else 0.92, 0.3)


static func paint(ci: CanvasItem, c: Vector2, r: float, text: String, dull: bool) -> void:
	var rim := Color("9a6a1a") if not dull else Color("6a6460")
	var face := Color("f0c45a") if not dull else Color("a8a298")
	var hi := Color("fff0b0") if not dull else Color("d0ccc4")
	if r > 14.0:
		for i: int in 4:
			ci.draw_circle(c + Vector2(0, r * 0.12), r + 4.0 - i, Color(0, 0, 0, 0.15))
	ci.draw_circle(c, r, Color("5a3a08") if not dull else Color("3a3836"))
	ci.draw_circle(c, r * 0.94, rim)
	var steps: int = 10
	for i: int in steps:
		var t: float = float(i) / steps
		ci.draw_circle(c + Vector2(-r * 0.15, -r * 0.18) * t, r * 0.84 * (1.0 - t * 0.85), face.darkened(0.25).lerp(hi, t * t))
	ci.draw_arc(c, r * 0.84, 0, TAU, 48, Color(rim, 0.9), maxf(1.0, r * 0.05), true)
	if not dull and Living.enabled:   # gold only sparkles now and then, never a moving flash
		Living.watch(ci)
		Living.sparkle(ci, c + Vector2(-r * 0.3, -r * 0.35), r * 0.9, Living.clock(ci), 11.0, 0.16, 0.25)
	if text != "":
		var fs: int = int(r * (0.95 if text.length() <= 2 else 0.75))
		Period.text_centered(ci, Period.XBOLD_FONT, fs, text, c + Vector2(0, -r * 0.02), Color("3a2408"))
