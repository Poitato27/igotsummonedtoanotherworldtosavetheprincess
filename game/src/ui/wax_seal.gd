## Round wax-seal button for the big action on a screen (Start fight, Start night, Next fight).
## Two-line title text in IM Fell; red by default, blue for the castle, brown-grey when disabled.
@tool
class_name WaxSeal
extends PeriodButton

@export var blue: bool = false:
	set(v):
		blue = v
		queue_redraw()
@export var radius: float = 56.0:
	set(v):
		radius = v
		update_minimum_size()
		queue_redraw()
@export var font_size: int = 26


func _get_minimum_size() -> Vector2:
	return Vector2(radius * 2.0 + 16.0, radius * 2.0 + 16.0)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = radius
	var pressed_now: bool = get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	if pressed_now:
		c.y += 2.0
	elif Living.enabled and not disabled and not Engine.is_editor_hint():
		# every 7 or 8 seconds the seal gives a small wobble: a quiet nudge that it is your move
		Living.watch(self)
		var f: float = fposmod(Living.clock(self), 7.5)
		if f < 0.6:
			draw_set_transform_matrix(Living.pivot(c, sin(f / 0.6 * PI * 3.0) * (1.0 - f / 0.6) * 0.07))
	var base: Color = Color("b8392c") if not blue else Color("2f56a8")
	var dark: Color = Color("6a1610") if not blue else Color("16285e")
	if disabled:
		base = Color("8a4a40") if not blue else Color("4a5a80")
		dark = Color("4a2a24") if not blue else Color("2a3048")
	elif lit():
		base = base.lightened(0.12)
	# drop shadow
	for i: int in 5:
		draw_circle(c + Vector2(0, 7), r + 7.0 - i * 1.5, Color(0, 0, 0, 0.12))
	# irregular wax blob rim
	var blob := PackedVector2Array()
	for i: int in 64:
		var a: float = TAU * i / 64.0
		var k: float = 1.0 + 0.035 * sin(a * 7.0 + 0.6) + 0.025 * sin(a * 13.0 + 2.1) + 0.015 * sin(a * 23.0)
		blob.append(c + Vector2(cos(a), sin(a)) * r * k)
	draw_colored_polygon(blob, dark)
	Period.outline(self, blob, Color(0, 0, 0, 0.5), 1.5)
	# radial shading: light from the top left
	var steps: int = 14
	for i: int in steps:
		var t: float = float(i) / steps
		var rr: float = r * 0.97 * (1.0 - t * 0.9)
		draw_circle(c + Vector2(-r * 0.12, -r * 0.14) * t, rr, dark.lerp(base, minf(1.0, t * 1.6)))
	# the stamped inner ring
	draw_arc(c, r * 0.8, 0, TAU, 64, Color(dark, 0.85), 3.0, true)
	draw_arc(c + Vector2(0, 1.5), r * 0.8, PI * 0.1, PI * 0.9, 32, Color(1, 1, 1, 0.18), 1.5, true)
	draw_arc(c, r * 0.97, PI * 1.1, PI * 1.6, 24, Color(1, 1, 1, 0.22), 2.0, true)
	if has_focus() and not disabled:
		draw_arc(c, r + 6.0, 0, TAU, 64, Period.GOLD, 3.0, true)
	var lines: PackedStringArray = text.split("\n")
	var col: Color = Period.CREAM if not disabled else Color("d8c8b0")
	var shade: Color = Color(dark.darkened(0.5), 0.9)
	var fs: int = font_size
	var lh: float = fs * 0.95
	var y0: float = c.y - lh * (lines.size() - 1) * 0.5
	for i: int in lines.size():
		var s: int = fs if i == 0 else int(fs * 0.85)
		Period.text_centered(self, Period.TITLE_FONT, s, lines[i], Vector2(c.x, y0 + lh * i), col, shade)


func lift() -> float:
	return 1.06


func lift_pivot() -> float:
	return 0.5
