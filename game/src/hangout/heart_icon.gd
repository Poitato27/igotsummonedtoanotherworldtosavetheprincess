## A small drawn heart: empty (not reached), full (seen) or glowing (ready to play at a Hang Out).
class_name HeartIcon
extends Control

enum State { EMPTY, FULL, READY }

const PINK := Color("e8557a")
const PINK_DARK := Color("7a1830")

@export var state: State = State.READY:
	set(v):
		state = v
		queue_redraw()
@export var heart_size: float = 18.0:
	set(v):
		heart_size = v
		update_minimum_size()
		queue_redraw()

var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	var pad: float = heart_size * 0.6 if state == State.READY else 2.0
	return Vector2(heart_size + pad * 2.0, heart_size + pad * 2.0)


func _process(d: float) -> void:
	if state == State.READY and is_visible_in_tree():
		_t += d
		queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.2)
	paint(self, size * 0.5, heart_size, state, pulse)


static func poly(c: Vector2, w: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var k: float = w / 34.0
	for i: int in 40:
		var t: float = TAU * i / 40.0
		var x: float = 16.0 * pow(sin(t), 3)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y + 1.5) * k)
	return pts


## Draws a heart of width w centred on c. pulse 0..1 drives the glow of a ready heart.
static func paint(ci: CanvasItem, c: Vector2, w: float, st: State, pulse: float = 0.5) -> void:
	var pts: PackedVector2Array = poly(c, w)
	if st == State.READY:
		for i: int in 6:
			var g: float = w * (0.55 + 0.1 * pulse) * float(6 - i) / 6.0
			var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(pts, g, Geometry2D.JOIN_ROUND)
			for gp: PackedVector2Array in grown:
				ci.draw_colored_polygon(gp, Color(1.0, 0.55, 0.65, (0.05 + 0.04 * pulse)))
	if st == State.EMPTY:
		ci.draw_colored_polygon(pts, Color(0.2, 0.12, 0.08, 0.18))
		Period.outline(ci, pts, Color(Period.INK2, 0.75), maxf(1.2, w * 0.07))
		return
	var t: float = Living.clock(ci) if Living.enabled else -1.0
	if t >= 0.0:   # a slow double beat, like a heart; an empty heart stays still
		var ph: float = fposmod(t * 0.55, 1.0)
		var beat: float = maxf(0.0, sin(ph * TAU * 4.0)) * (1.0 if ph < 0.25 else 0.0)
		pts = poly(c, w * (1.0 + beat * 0.05))
		Living.watch(ci)
	var fill: Color = PINK if st == State.FULL else PINK.lightened(0.15 + 0.15 * pulse)
	ci.draw_colored_polygon(pts, fill)
	Period.outline(ci, pts, PINK_DARK, maxf(1.2, w * 0.07))
	ci.draw_circle(c + Vector2(-w * 0.2, -w * 0.12), w * 0.09, Color(1, 1, 1, 0.55))
	if t >= 0.0:
		Living.sparkle(ci, c + Vector2(w * 0.1, -w * 0.15), w * 0.5, t, 13.0, 0.14, 0.5)
