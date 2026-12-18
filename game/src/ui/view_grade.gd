## A painted grade laid over the home.jpg view of the wall, so one painting can show different moments:
## dusk with torches for the title, dawn for the day, bright morning for a won run, and fire and smoke for a
## lost one. In the day it also shows the castle's state (GDD section 4, "Castle health"): cracks and smoke
## when Damaged, a breach with fire when Breached, and tonight's enemy banners in the tree line.
## All drawn, no extra art. Lay it right over Period.cover(home.jpg).
@tool
class_name ViewGrade
extends Control

enum Mood { DAWN, DUSK, MORNING, FIRE }
enum Damage { STRONG, DAMAGED, BREACHED }

@export var mood: Mood = Mood.DAWN:
	set(v):
		mood = v
		queue_redraw()
@export var damage: Damage = Damage.STRONG:
	set(v):
		damage = v
		queue_redraw()
## Tonight's enemy banners in the tree line (alpha 0 = none).
@export var banner_color: Color = Color(0, 0, 0, 0):
	set(v):
		banner_color = v
		queue_redraw()

var _t: float = 0.0


## Strong at 75% or more, Damaged under 75%, Breached at 37% or less (GDD section 4).
static func damage_for(health: int, health_max: int) -> Damage:
	var m: int = maxi(1, health_max)
	if health * 100 <= 37 * m:
		return Damage.BREACHED
	if health * 100 < 75 * m:
		return Damage.DAMAGED
	return Damage.STRONG


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(d: float) -> void:
	# slow flicker for torches and fire, slow drift for smoke
	if mood == Mood.DUSK or mood == Mood.FIRE or damage != Damage.STRONG:
		_t += d
		queue_redraw()


func _p(fx: float, fy: float) -> Vector2:
	return Vector2(size.x * fx, size.y * fy)


func _draw() -> void:
	match mood:
		Mood.DUSK:
			_gradient(Color(0.06, 0.05, 0.2, 0.55), Color(0.35, 0.12, 0.05, 0.35))
			for at: Vector2 in [Vector2(0.27, 0.48), Vector2(0.43, 0.37), Vector2(0.62, 0.72), Vector2(0.85, 0.55), Vector2(0.06, 0.8)]:
				_glow(_p(at.x, at.y), 46.0, Color(1.0, 0.62, 0.2), 0.22)
		Mood.DAWN:
			_gradient(Color(1.0, 0.75, 0.6, 0.06), Color(0.3, 0.2, 0.1, 0.06))
		Mood.MORNING:
			_gradient(Color(1.0, 0.97, 0.85, 0.22), Color(1.0, 0.9, 0.6, 0.08))
			for at: Vector2 in [Vector2(0.31, 0.2), Vector2(0.44, 0.22), Vector2(0.79, 0.36)]:
				_pennant(_p(at.x, at.y), 1.4, Color("2d4f9a"))
		Mood.FIRE:
			_gradient(Color(0.12, 0.03, 0.02, 0.55), Color(0.75, 0.22, 0.04, 0.45))
	if banner_color.a > 0.0:
		for at: Vector2 in [Vector2(0.04, 0.44), Vector2(0.12, 0.41), Vector2(0.2, 0.43)]:
			_pennant(_p(at.x, at.y), 0.9, banner_color)
	var level: int = damage
	if mood == Mood.FIRE:
		level = 2
	if level >= 1:
		_smoke(_p(0.4, 0.23), 1.0 if level == 1 else 1.4)
		_cracks(level)
	if level >= 2:
		_smoke(_p(0.82, 0.48), 1.2)
		_smoke(_p(0.66, 0.74), 0.9)
		_breach()


## Top color to bottom color, over the whole view.
func _gradient(top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


func _glow(c: Vector2, r: float, col: Color, alpha: float) -> void:
	var flicker: float = 0.85 + 0.15 * sin(_t * 7.0 + c.x * 0.05)
	for i: int in 8:
		var k: float = float(8 - i) / 8.0
		draw_circle(c, r * k * flicker, Color(col, alpha * (1.0 - k) * 0.9))
	draw_circle(c, 3.0, Color(1.0, 0.85, 0.5, 0.9))


## A small banner on a pole.
func _pennant(base: Vector2, k: float, col: Color) -> void:
	var h: float = 34.0 * k
	draw_line(base, base - Vector2(0, h), Color(0.12, 0.08, 0.05, 0.9), 2.0 * k)
	var top: Vector2 = base - Vector2(0, h)
	var wave: float = sin(_t * 2.0 + base.x) * 2.0 * k
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(18 * k, 3 * k + wave), top + Vector2(14 * k, 7 * k), top + Vector2(18 * k, 11 * k + wave), top + Vector2(0, 13 * k)]), col)


## A soft column of grey smoke rising from `c`, leaning with the wind.
func _smoke(c: Vector2, k: float) -> void:
	for i: int in 26:
		var t: float = float(i) / 26.0
		var drift: float = sin(_t * 0.5 + t * 5.0) * 8.0 * t + t * 70.0 * k
		var p := c + Vector2(drift, -t * 220.0 * k)
		var r: float = (16.0 + t * 64.0) * k
		draw_circle(p, r, Color(0.2, 0.18, 0.17, 0.07 * (1.0 - t * 0.8)))
		draw_circle(p + Vector2(r * 0.3, r * 0.2), r * 0.7, Color(0.12, 0.1, 0.1, 0.05 * (1.0 - t)))


## Thin dark cracks in the stone of the wall in front.
func _cracks(level: int) -> void:
	var starts: Array[Vector2] = [Vector2(0.64, 0.8), Vector2(0.8, 0.86)]
	if level >= 2:
		starts.append_array([Vector2(0.72, 0.92), Vector2(0.06, 0.86)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for s: Vector2 in starts:
		var p: Vector2 = _p(s.x, s.y)
		var pts := PackedVector2Array([p])
		for j: int in 5:
			p += Vector2(rng.randf_range(-10, 10), rng.randf_range(6, 13))
			pts.append(p)
		draw_polyline(pts, Color(0.1, 0.07, 0.05, 0.6), 2.0, true)
		var mid: int = 2
		draw_line(pts[mid], pts[mid] + Vector2(rng.randf_range(8, 16), rng.randf_range(2, 8)), Color(0.1, 0.07, 0.05, 0.5), 1.5, true)


## A broken stretch of the wall walk's parapet on the right, with fire light behind it and rubble.
func _breach() -> void:
	var c: Vector2 = _p(0.63, 0.745)
	_glow(c + Vector2(0, -20), 110.0, Color(1.0, 0.45, 0.1), 0.3)
	var gap := PackedVector2Array([c + Vector2(-50, -6), c + Vector2(-34, -2), c + Vector2(-22, 16), c + Vector2(-4, 22), c + Vector2(14, 18), c + Vector2(30, 4), c + Vector2(48, 0), c + Vector2(44, -14), c + Vector2(-46, -16)])
	draw_colored_polygon(gap, Color(0.16, 0.09, 0.06, 0.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in 9:
		var at := c + Vector2(rng.randf_range(-60, 60), rng.randf_range(24, 46))
		var sz := Vector2(rng.randf_range(8, 16), rng.randf_range(6, 10))
		draw_colored_polygon(Period.round_rect(Rect2(at, sz), 3.0), Color(0.5, 0.45, 0.4, 0.9).darkened(rng.randf_range(0.0, 0.35)))
