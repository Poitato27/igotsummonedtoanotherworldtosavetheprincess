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
## Part of the picture to show in the circle; empty = the face area of a portrait plate.
var crop: Rect2 = Rect2()
@export var dim: bool = false:
	set(v):
		dim = v
		queue_redraw()


func set_unit(d: UnitData) -> void:
	unit_color = d.color
	initial = d.short_name.substr(0, 1)
	var f: Array = face_for(d)
	picture = f[0]
	crop = f[1]
	queue_redraw()


static var _faces: Dictionary = {}


## [picture, crop] for a unit's face: her plate, a bust.png, else a head-and-shoulders crop of her front
## idle frame (painted set) or of the stand-in idle frame. [null, Rect2()] = no art, draw the letter.
static func face_for(d: UnitData) -> Array:
	if d == null:
		return [null, Rect2()]
	if _faces.has(d.id):
		return _faces[d.id]
	var out: Array = [null, Rect2()]
	var dir: String = "res://art/units/%s/" % d.id
	if PICTURES.has(d.id):
		out = [load(PICTURES[d.id]), Rect2()]
	elif ResourceLoader.exists(dir + "bust.png"):
		var t: Texture2D = load(dir + "bust.png")
		var w: float = minf(t.get_width(), t.get_height())
		out = [t, Rect2((t.get_width() - w) * 0.5, 0, w, w)]
	else:
		out = _face_from_frames(d.id)
	_faces[d.id] = out
	return out


## A unit with a painted fight set and no plate: the face from her front idle frame. A stand-in set
## (art/units/README.md: idle.png, 320x320, feet at (160, 296), figure 200 px) is cropped the same way.
static func _face_from_frames(id: StringName) -> Array:
	var p: String = "res://art/units/%s/frames.json" % id
	if FileAccess.file_exists(p):
		var f: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if f is Dictionary and (f as Dictionary).has("facings"):
			var idle: Dictionary = f.facings.front.idle
			var fig: float = float(f.get("fig_h", 260))
			return [load("res://art/units/%s/%s" % [id, idle.img]), _head_crop(Vector2(float(idle.foot[0]), float(idle.foot[1])), fig)]
	var still: String = "res://art/units/%s/idle.png" % id
	if ResourceLoader.exists(still):
		return [load(still), _head_crop(Vector2(160, 296), 200.0)]
	return [null, Rect2()]


static func _head_crop(foot: Vector2, fig: float) -> Rect2:
	var side: float = fig * 0.36
	return Rect2(foot.x - side * 0.5, foot.y - fig - fig * 0.03, side, side)


## Paints a face picture clipped to a circle (shop cards and the portrait itself).
static func paint_face(ci: CanvasItem, c: Vector2, radius: float, tex: Texture2D, crop_in: Rect2, tint: Color = Color.WHITE) -> void:
	var ts: Vector2 = tex.get_size()
	var crop_r: Rect2 = crop_in if crop_in.has_area() else Rect2(ts.x * 0.18, ts.y * 0.02, ts.x * 0.64, ts.x * 0.64)
	var pts := Period.circle_poly(c, radius, 48)
	var uv := PackedVector2Array()
	for p: Vector2 in pts:
		var q: Vector2 = (p - (c - Vector2(radius, radius))) / (radius * 2.0)
		uv.append((crop_r.position + q * crop_r.size) / ts)
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(tint)
	ci.draw_polygon(pts, cols, uv, tex)


func set_unit_blank() -> void:
	unit_color = Color("6a5a48")
	initial = "?"
	picture = null
	crop = Rect2()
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
		paint_face(self, c, radius - 1.0, picture, crop, Color.WHITE if not dim else Color(0.6, 0.6, 0.6))
	elif initial != "":
		Period.text_centered(self, Period.TITLE_FONT, int(radius * 1.1), initial, c + Vector2(0, -2), Color("fbf3e0"), Color(0, 0, 0, 0.45))
	if dim:
		draw_circle(c, radius, Color(0.1, 0.08, 0.06, 0.35))
	draw_arc(c, radius - 1.0, PI * 1.05, PI * 1.55, 20, Color(1, 1, 1, 0.25), 2.0, true)
