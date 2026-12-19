## Renown's own mark: a blue pennant inside a gold laurel. Never the gold coin, so nobody reads Renown as
## gold that carries over between runs (gold is the only money in a run).
@tool
class_name RenownMark
extends Control

const BLUE := Color("2d4f9a")
const LEAF := Color("6f8a3a")
const LEAF_DARK := Color("31401a")

@export var radius: float = 20.0:
	set(v):
		radius = v
		update_minimum_size()
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	return Vector2(radius * 2.0 + 6.0, radius * 2.0 + 6.0)


func _draw() -> void:
	paint(self, size * 0.5, radius)


static func paint(ci: CanvasItem, c: Vector2, r: float) -> void:
	if r > 12.0:
		ci.draw_circle(c + Vector2(0, r * 0.1), r + 2.0, Color(0, 0, 0, 0.25))
	# laurel: two curved rows of leaves
	for side: int in [-1, 1]:
		for i: int in 6:
			var a: float = PI * 0.5 + side * (0.35 + i * 0.42)
			var p: Vector2 = c + Vector2(cos(a), sin(a)) * r * 0.82
			var tang := Vector2(-sin(a), cos(a)) * side
			var leaf := PackedVector2Array([p - tang * r * 0.22, p + Vector2(cos(a), sin(a)) * r * 0.16, p + tang * r * 0.22, p - Vector2(cos(a), sin(a)) * r * 0.12])
			ci.draw_colored_polygon(Period.grow(leaf, 1.0), LEAF_DARK)
			ci.draw_colored_polygon(leaf, LEAF.lerp(Color("c9b25a"), 0.25 * float(i % 2)))
	# pennant on a short pole in the middle
	var top: Vector2 = c + Vector2(-r * 0.22, -r * 0.55)
	ci.draw_line(top, c + Vector2(-r * 0.22, r * 0.55), Color("3a2416"), maxf(1.5, r * 0.08))
	var t: float = Living.clock(ci) if Living.enabled else 0.0
	var wv: float = r * 0.05 if Living.enabled else 0.0
	var flag := PackedVector2Array([top, top + Vector2(r * 0.31, r * 0.06 + sin(t * 2.6 - 1.0) * wv), top + Vector2(r * 0.62, r * 0.12 + sin(t * 2.6 - 2.0) * wv),
		top + Vector2(r * 0.42, r * 0.3 + sin(t * 2.6 - 1.5) * wv), top + Vector2(r * 0.62, r * 0.48 + sin(t * 2.6 - 2.0) * wv),
		top + Vector2(r * 0.31, r * 0.52 + sin(t * 2.6 - 1.0) * wv), top + Vector2(0, r * 0.56)])
	ci.draw_colored_polygon(Period.grow(flag, 1.2), Color("142a5a"))
	ci.draw_colored_polygon(flag, BLUE)
	ci.draw_circle(top, maxf(1.5, r * 0.07), Period.GOLD)
	if Living.enabled:
		Living.watch(ci)
		Living.sparkle(ci, c + Vector2(0, r * 0.3), r, t, 12.0, 0.15, 0.6)
