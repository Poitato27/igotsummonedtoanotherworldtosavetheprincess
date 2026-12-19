## A piece of castle gear as a small round token: an iron rim, a brass ring, the piece's color and its
## picture in cream (a flask, a shield, a bow, a boot ...). Stand-in art drawn in code, like Heraldry.
## The same paint() draws the token in the gear tray, on the gear pick, the unit sheet and over units.
@tool
class_name GearBadge
extends Control

## Pictures drawn here; any other charge comes from Heraldry.
const OWN: Array[StringName] = [&"flask", &"potion", &"tower_shield", &"boot", &"rope"]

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
	var w: float = maxf(1.0, s * 0.1)
	match charge:
		&"flask", &"potion":
			var body := Period.circle_poly(c + Vector2(0, s * 0.3), s * 0.62, 24)
			ci.draw_colored_polygon(Period.grow(body, w), dark)
			ci.draw_colored_polygon(body, col)
			ci.draw_rect(Rect2(c.x - s * 0.2, c.y - s * 0.62, s * 0.4, s * 0.45), col)
			ci.draw_rect(Rect2(c.x - s * 0.28, c.y - s * 0.95, s * 0.56, s * 0.34), Color("7a4a22"))
			if charge == &"potion":
				var k := Color("b83a4a")
				ci.draw_rect(Rect2(c.x - s * 0.1, c.y + s * 0.0, s * 0.2, s * 0.6), k)
				ci.draw_rect(Rect2(c.x - s * 0.3, c.y + s * 0.2, s * 0.6, s * 0.2), k)
			else:
				ci.draw_rect(Rect2(c.x - s * 0.5, c.y + s * 0.3, s * 1.0, s * 0.5), Color("3a2410", 0.55))
				Heraldry.draw(ci, &"flame", c + Vector2(0, s * 0.35), s * 0.32, Color("f0a030"))
		&"tower_shield":
			var sp := Period.shield_poly(Rect2(c - Vector2(s * 0.7, s * 0.95), Vector2(s * 1.4, s * 1.9)))
			ci.draw_colored_polygon(Period.grow(sp, w), dark)
			ci.draw_colored_polygon(sp, col)
			ci.draw_line(c + Vector2(0, -s * 0.8), c + Vector2(0, s * 0.85), Period.RED, s * 0.22)
			ci.draw_line(c + Vector2(-s * 0.6, -s * 0.2), c + Vector2(s * 0.6, -s * 0.2), Period.RED, s * 0.22)
		&"boot":
			var p := PackedVector2Array([c + Vector2(-s * 0.45, -s * 0.95), c + Vector2(s * 0.2, -s * 0.95),
				c + Vector2(s * 0.2, s * 0.25), c + Vector2(s * 0.95, s * 0.45), c + Vector2(s * 0.95, s * 0.9),
				c + Vector2(-s * 0.55, s * 0.9)])
			ci.draw_colored_polygon(Period.grow(p, w), dark)
			ci.draw_colored_polygon(p, col)
			ci.draw_rect(Rect2(c.x - s * 0.5, c.y - s * 0.95, s * 0.75, s * 0.25), Color("7a4a22"))
			for i: int in 3:
				ci.draw_line(c + Vector2(-s * 1.0, -s * 0.3 + i * s * 0.35), c + Vector2(-s * 0.65, -s * 0.3 + i * s * 0.35), Color(col, 0.7), s * 0.12)
		&"rope":
			for k: float in [0.85, 0.55, 0.28]:
				ci.draw_arc(c, s * k, 0.0, TAU, 28, dark, s * 0.28, true)
				ci.draw_arc(c, s * k, 0.0, TAU, 28, col, s * 0.18, true)
			ci.draw_line(c + Vector2(s * 0.85, 0), c + Vector2(s * 1.0, s * 0.95), col, s * 0.18, true)
		_:
			Heraldry.draw(ci, charge, c, s, col)
