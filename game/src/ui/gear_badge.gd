## A piece of gear as a small round token: an iron rim, a brass ring, the piece's color and its picture
## in cream (an axe, a horn, a chain, a maul, a staff, a stone, a grapple, a cloak). Stand-in art drawn in
## code, like Heraldry. The same paint() draws the token in the chest, "Who gets it?", the unit sheet and
## over units.
@tool
class_name GearBadge
extends Control

## Pictures drawn here; any other charge comes from Heraldry.
const OWN: Array[StringName] = [&"axe", &"horn", &"chain", &"maul", &"staff", &"stone", &"grapple", &"cloak"]

var gear: GearData:
	set(v):
		gear = v
		tooltip_text = "%s: %s" % [v.display_name, v.text] if v != null else ""
		queue_redraw()
@export var radius: float = 18.0:
	set(v):
		radius = v
		update_minimum_size()
		queue_redraw()
## Drawn paler (a piece a unit already wears, in the tray).
@export var dim: bool = false:
	set(v):
		dim = v
		queue_redraw()
@export var lit: bool = false:
	set(v):
		lit = v
		queue_redraw()


static func make(g: GearData, r: float = 18.0) -> GearBadge:
	var b := GearBadge.new()
	b.gear = g
	b.radius = r
	return b


static func has_picture(charge: StringName) -> bool:
	return OWN.has(charge) or Heraldry.has(charge)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_minimum_size() -> Vector2:
	return Vector2(radius, radius) * 2.0 + Vector2(6, 6)


func _draw() -> void:
	if gear != null:
		paint(self, gear, size * 0.5, radius, dim, lit)


## The token for `g`, centered on c with radius r.
static func paint(ci: CanvasItem, g: GearData, c: Vector2, r: float, is_dim: bool = false, is_lit: bool = false) -> void:
	if is_lit:
		ci.draw_circle(c, r + 5.0, Color(Period.GOLD, 0.45))
	ci.draw_circle(c + Vector2(0, r * 0.12), r + 1.5, Color(0, 0, 0, 0.45))
	ci.draw_circle(c, r, Period.IRON)
	ci.draw_circle(c, r * 0.9, Period.GOLD_DARK if not is_lit else Period.GOLD)
	var col: Color = g.color.darkened(0.15)
	if is_dim:
		col = col.lerp(Color("6a5a48"), 0.55)
	ci.draw_circle(c, r * 0.78, col)
	ci.draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.45, Color(1, 1, 1, 0.1))
	var ink: Color = Period.CREAM if not is_dim else Period.CREAM2.darkened(0.15)
	picture(ci, g.charge, c, r * 0.52, ink)


## Draws a gear picture about 2 * s across.
static func picture(ci: CanvasItem, charge: StringName, c: Vector2, s: float, col: Color) -> void:
	var dark := Color(0, 0, 0, 0.45)
	var wood := Color("7a4a22")
	var w: float = maxf(1.0, s * 0.1)
	match charge:
		&"axe":
			# a short haft, a curved blade on the right and a hook on the left
			ci.draw_line(c + Vector2(-s * 0.35, s * 0.95), c + Vector2(s * 0.2, -s * 0.85), dark, s * 0.32, true)
			ci.draw_line(c + Vector2(-s * 0.35, s * 0.95), c + Vector2(s * 0.2, -s * 0.85), wood, s * 0.2, true)
			var blade := PackedVector2Array([c + Vector2(s * 0.1, -s * 0.75), c + Vector2(s * 0.95, -s * 0.85),
				c + Vector2(s * 0.85, -s * 0.1), c + Vector2(s * 0.05, -s * 0.3)])
			ci.draw_colored_polygon(Period.grow(blade, w), dark)
			ci.draw_colored_polygon(blade, col)
			ci.draw_arc(c + Vector2(-s * 0.3, -s * 0.55), s * 0.32, PI * 0.1, PI * 1.1, 12, col, s * 0.16, true)
		&"horn":
			# a curved horn that widens to its mouth, drawn as thick steps, and its cord
			var prev: Vector2 = c + Vector2(-s * 0.9, s * 0.1)
			for i: int in range(1, 9):
				var t: float = i / 8.0
				var p: Vector2 = c + Vector2(lerpf(-s * 0.9, s * 0.7, t), s * 0.1 - sin(t * PI * 0.85) * s * 0.6)
				var wd: float = lerpf(s * 0.12, s * 0.5, t)
				ci.draw_line(prev, p, dark, wd + w * 2.0, true)
				prev = p
			prev = c + Vector2(-s * 0.9, s * 0.1)
			for i: int in range(1, 9):
				var t: float = i / 8.0
				var p: Vector2 = c + Vector2(lerpf(-s * 0.9, s * 0.7, t), s * 0.1 - sin(t * PI * 0.85) * s * 0.6)
				ci.draw_line(prev, p, col, lerpf(s * 0.12, s * 0.5, t), true)
				prev = p
			ci.draw_arc(c + Vector2(-s * 0.1, s * 0.15), s * 0.7, PI * 0.15, PI * 0.85, 12, wood, s * 0.1, true)
		&"chain":
			for i: int in 3:
				var lc: Vector2 = c + Vector2(-s * 0.6 + i * s * 0.6, -s * 0.35 + i * s * 0.35)
				ci.draw_arc(lc, s * 0.34, 0.0, TAU, 18, dark, s * 0.28, true)
				ci.draw_arc(lc, s * 0.34, 0.0, TAU, 18, col, s * 0.16, true)
		&"maul":
			ci.draw_line(c + Vector2(-s * 0.1, s * 0.95), c + Vector2(-s * 0.1, -s * 0.3), dark, s * 0.3, true)
			ci.draw_line(c + Vector2(-s * 0.1, s * 0.95), c + Vector2(-s * 0.1, -s * 0.3), wood, s * 0.18, true)
			var head := Rect2(c + Vector2(-s * 0.85, -s * 0.95), Vector2(s * 1.5, s * 0.7))
			ci.draw_rect(head.grow(w), dark)
			ci.draw_rect(head, wood.lightened(0.2))
			ci.draw_rect(Rect2(head.position + Vector2(s * 0.15, 0), Vector2(s * 0.16, head.size.y)), col)
			ci.draw_rect(Rect2(head.end - Vector2(s * 0.31, head.size.y), Vector2(s * 0.16, head.size.y)), col)
		&"staff":
			var pts := PackedVector2Array([c + Vector2(-s * 0.5, s * 0.95), c + Vector2(-s * 0.15, s * 0.3),
				c + Vector2(-s * 0.3, -s * 0.2), c + Vector2(s * 0.1, -s * 0.7)])
			ci.draw_polyline(pts, dark, s * 0.3, true)
			ci.draw_polyline(pts, wood, s * 0.18, true)
			ci.draw_circle(c + Vector2(s * 0.2, -s * 0.8), s * 0.28, dark)
			ci.draw_circle(c + Vector2(s * 0.2, -s * 0.8), s * 0.2, col)
			for k: int in 3:
				var y: float = s * (0.55 - k * 0.38)
				ci.draw_line(c + Vector2(-s * 0.05, y), c + Vector2(s * 0.3, y - s * 0.12), col, s * 0.09, true)
		&"stone":
			ci.draw_line(c + Vector2(-s * 0.55, -s * 0.95), c + Vector2(0, -s * 0.35), wood, s * 0.08, true)
			ci.draw_line(c + Vector2(s * 0.55, -s * 0.95), c + Vector2(0, -s * 0.35), wood, s * 0.08, true)
			var st := Period.circle_poly(c + Vector2(0, s * 0.25), s * 0.62, 22)
			ci.draw_colored_polygon(Period.grow(st, w), dark)
			ci.draw_colored_polygon(st, col)
			ci.draw_circle(c + Vector2(-s * 0.18, s * 0.05), s * 0.2, Color(1, 1, 1, 0.35))
		&"grapple":
			ci.draw_arc(c + Vector2(s * 0.3, s * 0.35), s * 0.55, PI * 0.5, PI * 1.6, 14, wood, s * 0.12, true)
			ci.draw_line(c + Vector2(0, -s * 0.95), c + Vector2(0, s * 0.2), dark, s * 0.28, true)
			ci.draw_line(c + Vector2(0, -s * 0.95), c + Vector2(0, s * 0.2), col, s * 0.16, true)
			for side: float in [-1.0, 1.0]:
				ci.draw_arc(c + Vector2(side * s * 0.4, s * 0.2), s * 0.4, PI * (0.0 if side > 0 else 0.5) + PI * 0.0, PI * (0.5 if side > 0 else 1.0), 10, col, s * 0.16, true)
			ci.draw_circle(c + Vector2(0, -s * 0.95), s * 0.16, col)
		&"cloak":
			# a hooded cloak: a pointed hood, wide shoulders and a hem that flares out
			var pts := PackedVector2Array([c + Vector2(0, -s * 0.98), c + Vector2(s * 0.38, -s * 0.55),
				c + Vector2(s * 0.5, -s * 0.2), c + Vector2(s * 0.95, s * 0.92), c + Vector2(s * 0.3, s * 0.78),
				c + Vector2(0, s * 0.92), c + Vector2(-s * 0.3, s * 0.78), c + Vector2(-s * 0.95, s * 0.92),
				c + Vector2(-s * 0.5, -s * 0.2), c + Vector2(-s * 0.38, -s * 0.55)])
			ci.draw_colored_polygon(Period.grow(pts, w), dark)
			ci.draw_colored_polygon(pts, col)
			var face := PackedVector2Array()
			for k: int in 16:
				var a: float = TAU * k / 16.0
				face.append(c + Vector2(cos(a) * s * 0.2, -s * 0.4 + sin(a) * s * 0.24))
			ci.draw_colored_polygon(face, Color(0.08, 0.06, 0.05))
			ci.draw_line(c + Vector2(0, -s * 0.12), c + Vector2(0, s * 0.85), Color(0, 0, 0, 0.3), s * 0.08, true)
			ci.draw_circle(c + Vector2(0, -s * 0.1), s * 0.1, Period.GOLD)
		_:
			Heraldry.draw(ci, charge, c, s, col)
