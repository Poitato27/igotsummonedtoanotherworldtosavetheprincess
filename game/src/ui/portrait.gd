## A round portrait in an iron ring with a colored band: the unit's picture if we have one,
## else her initial on her color.
@tool
class_name Portrait
extends Control

const PICTURES := {&"isolde": "res://art/ui/plates/isolde_s.png", &"maren": "res://art/ui/plates/maren_front.png"}

@export var unit_color: Color = Color("8e2a22"):
	set(v):
		unit_color = v
		queue_redraw()
@export var initial: String = "":
	set(v):
		initial = v
		queue_redraw()
@export var radius: float = 40.0:
	set(v):
		radius = v
		update_minimum_size()
@export var ring: Color = Color("e8b54a"):
	set(v):
		ring = v
		queue_redraw()
@export var picture: Texture2D:
	set(v):
		picture = v
		queue_redraw()
@export var dim: bool = false:
	set(v):
		dim = v
		queue_redraw()


func set_unit(d: UnitData) -> void:
	unit_color = d.color
	initial = d.short_name.substr(0, 1)
	picture = load(PICTURES[d.id]) if PICTURES.has(d.id) else null
	queue_redraw()


func set_unit_blank() -> void:
	unit_color = Color("6a5a48")
	initial = "?"
	picture = null
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_minimum_size() -> Vector2:
	return Vector2(radius * 2.0 + 10.0, radius * 2.0 + 10.0)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	for i: int in 4:
		draw_circle(c + Vector2(0, 4), radius + 6.0 - i, Color(0, 0, 0, 0.14))
	draw_circle(c, radius + 5.0, Color("2c2b2e"))
	draw_circle(c, radius + 3.0, ring)
	draw_circle(c, radius, unit_color.darkened(0.35))
	var steps: int = 8
	for i: int in steps:
		var t: float = float(i) / steps
		draw_circle(c + Vector2(-radius * 0.1, -radius * 0.15) * t, radius * (1.0 - t * 0.7), unit_color.darkened(0.3).lerp(unit_color.lightened(0.15), t))
	if picture != null:
		# face crop: top part of the plate, scaled to the circle, clipped by a polygon with UVs
		var ts: Vector2 = picture.get_size()
		var crop := Rect2(ts.x * 0.18, ts.y * 0.02, ts.x * 0.64, ts.x * 0.64)
		var pts := Period.circle_poly(c, radius - 1.0, 48)
		var uv := PackedVector2Array()
		for p: Vector2 in pts:
			var q: Vector2 = (p - (c - Vector2(radius, radius))) / (radius * 2.0)
			uv.append((crop.position + q * crop.size) / ts)
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(Color.WHITE if not dim else Color(0.6, 0.6, 0.6))
		draw_polygon(pts, cols, uv, picture)
	elif initial != "":
		Period.text_centered(self, Period.TITLE_FONT, int(radius * 1.1), initial, c + Vector2(0, -2), Color("fbf3e0"), Color(0, 0, 0, 0.45))
	if dim:
		draw_circle(c, radius, Color(0.1, 0.08, 0.06, 0.35))
	draw_arc(c, radius - 1.0, PI * 1.05, PI * 1.55, 20, Color(1, 1, 1, 0.25), 2.0, true)
