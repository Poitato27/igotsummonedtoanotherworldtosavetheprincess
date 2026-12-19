## Simple heraldic charges drawn in code: one picture per trait, enemy type and night modifier, so a
## badge or chip never has to fall back on a letter (and "C" never means two things).
## Every charge fits a box of 2 * s around its center and is drawn in one flat color with a dark rim.
class_name Heraldry
extends RefCounted

## id (trait, enemy type or night modifier) -> charge name.
const BY_ID := {
	# traits
	&"knight": &"helm", &"royal_guard": &"crown", &"archer": &"bow", &"mage": &"star",
	&"cleric": &"chalice", &"order_of_the_flame": &"flame", &"elven": &"leaf", &"rogue": &"dagger",
	# enemy types
	&"raiders": &"horned_helm", &"brutes": &"club", &"casters": &"orb", &"ambushers": &"dagger",
	&"wild_animals": &"paw", &"malgrave_army": &"banner", &"brannoc_army": &"banner", &"vex_army": &"banner",
	# night modifiers
	&"fog": &"fog", &"rain": &"drop", &"full_moon": &"moon", &"frost": &"snowflake",
	&"siege_ladders": &"ladder", &"clear_sky": &"sun", &"holy_night": &"cross", &"payday": &"coins",
	&"mud": &"puddle", &"short_night": &"hourglass", &"horde": &"spears",
	# heroine nights: a heart, drawn in her house color
	&"isolde_drill": &"heart", &"maren_candle": &"heart", &"greta_ledger": &"heart", &"elodie_rounds": &"heart",
	&"sera_show": &"heart", &"wren_gate": &"heart", &"kes_restless": &"heart", &"astrid_winter": &"heart",
}
const CHARGES: Array[StringName] = [&"helm", &"crown", &"bow", &"star", &"chalice", &"flame", &"leaf", &"dagger",
	&"horned_helm", &"club", &"orb", &"paw", &"banner", &"fog", &"drop", &"moon", &"snowflake", &"ladder",
	&"sun", &"cross", &"coins", &"puddle", &"hourglass", &"spears", &"heart"]


## The charge for a trait, enemy type or night modifier id; &"" if it has none (draw a letter then).
static func for_id(id: StringName) -> StringName:
	return BY_ID.get(id, &"")


static func has(charge: StringName) -> bool:
	return CHARGES.has(charge)


## Draws `charge` centered on c, about 2 * s across, in col with a thin dark rim. With alive (the
## default) the charge moves a little on its own clock (Living: flames burn, gold sparkles, banners
## sway) and the widget is redrawn while visible; pass alive = false for an "off" or still icon.
static func draw(ci: CanvasItem, charge: StringName, c: Vector2, s: float, col: Color, alive: bool = true) -> void:
	if not alive or not Living.enabled:
		_body(ci, charge, c, s, col, -1.0)
		return
	Living.watch(ci)
	var t: float = Living.clock(ci)
	Living.charge_under(ci, charge, c, s, col, t)
	var pose: Transform2D = Living.charge_pose(charge, c, s, t)
	var posed: bool = pose != Transform2D.IDENTITY
	if posed:
		ci.draw_set_transform_matrix(pose)
	_body(ci, charge, c, s, col, t)
	if posed:
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Living.charge_over(ci, charge, c, s, col, t)


## The charge itself. t is the Living clock, or below 0 for the still drawing.
static func _body(ci: CanvasItem, charge: StringName, c: Vector2, s: float, col: Color, lt: float) -> void:
	var rim := Color(0, 0, 0, 0.55) if col.get_luminance() > 0.45 else Color(1, 1, 1, 0.25)
	var w: float = maxf(1.0, s * 0.09)
	match charge:
		&"helm":
			var body := Period.rounded_poly(Rect2(c.x - s * 0.62, c.y - s * 0.85, s * 1.24, s * 1.7), Vector2(s * 0.62, s * 0.6), Vector2(s * 0.62, s * 0.6), Vector2(s * 0.12, s * 0.12), Vector2(s * 0.12, s * 0.12), 8)
			_poly(ci, body, col, rim, w)
			var slit := Color(0, 0, 0, 0.75)
			ci.draw_rect(Rect2(c.x - s * 0.5, c.y - s * 0.12, s * 1.0, s * 0.18), slit)
			ci.draw_line(Vector2(c.x, c.y - s * 0.78), Vector2(c.x, c.y + s * 0.8), Color(slit, 0.35), w)
			for i: int in 3:
				ci.draw_circle(Vector2(c.x + s * 0.28, c.y + s * (0.25 + i * 0.17)), s * 0.05, slit)
		&"crown":
			var p := PackedVector2Array([
				Vector2(c.x - s * 0.85, c.y + s * 0.6), Vector2(c.x - s * 0.95, c.y - s * 0.45),
				Vector2(c.x - s * 0.45, c.y + s * 0.05), Vector2(c.x, c.y - s * 0.7),
				Vector2(c.x + s * 0.45, c.y + s * 0.05), Vector2(c.x + s * 0.95, c.y - s * 0.45),
				Vector2(c.x + s * 0.85, c.y + s * 0.6)])
			_poly(ci, p, col, rim, w)
			for q: Vector2 in [Vector2(-0.95, -0.55), Vector2(0, -0.82), Vector2(0.95, -0.55)]:
				ci.draw_circle(c + q * s, s * 0.14, col)
			ci.draw_rect(Rect2(c.x - s * 0.85, c.y + s * 0.42, s * 1.7, s * 0.18), Color(0, 0, 0, 0.3))
		&"bow":
			ci.draw_arc(Vector2(c.x - s * 0.55, c.y), s * 0.95, -PI * 0.42, PI * 0.42, 16, col, s * 0.2, true)
			var top := Vector2(c.x - s * 0.55, c.y) + Vector2(cos(-PI * 0.42), sin(-PI * 0.42)) * s * 0.95
			var bot := Vector2(top.x, 2.0 * c.y - top.y)
			if lt < 0.0:
				ci.draw_line(top, bot, col, maxf(1.0, s * 0.07), true)
			else:   # the string trembles a little
				var mid := Vector2(top.x + sin(lt * 9.0) * s * 0.03 * (0.5 + 0.5 * sin(lt * 0.6)), c.y)
				ci.draw_polyline(PackedVector2Array([top, mid, bot]), col, maxf(1.0, s * 0.07), true)
			ci.draw_line(Vector2(c.x - s * 0.75, c.y), Vector2(c.x + s * 0.7, c.y), col, s * 0.11, true)
			_poly(ci, PackedVector2Array([Vector2(c.x + s * 0.95, c.y), Vector2(c.x + s * 0.58, c.y - s * 0.2), Vector2(c.x + s * 0.58, c.y + s * 0.2)]), col, rim, w)
		&"star":
			var p := PackedVector2Array()
			for i: int in 10:
				var a: float = -PI * 0.5 + TAU * i / 10.0
				p.append(c + Vector2(cos(a), sin(a)) * (s * 0.95 if i % 2 == 0 else s * 0.4))
			_poly(ci, p, col, rim, w)
		&"chalice":
			var cup := PackedVector2Array([Vector2(c.x - s * 0.7, c.y - s * 0.8), Vector2(c.x + s * 0.7, c.y - s * 0.8),
				Vector2(c.x + s * 0.55, c.y - s * 0.25), Vector2(c.x + s * 0.18, c.y + s * 0.05),
				Vector2(c.x - s * 0.18, c.y + s * 0.05), Vector2(c.x - s * 0.55, c.y - s * 0.25)])
			_poly(ci, cup, col, rim, w)
			ci.draw_rect(Rect2(c.x - s * 0.1, c.y, s * 0.2, s * 0.6), col)
			_poly(ci, PackedVector2Array([Vector2(c.x - s * 0.55, c.y + s * 0.9), Vector2(c.x - s * 0.2, c.y + s * 0.55),
				Vector2(c.x + s * 0.2, c.y + s * 0.55), Vector2(c.x + s * 0.55, c.y + s * 0.9)]), col, rim, w)
		&"flame":
			_poly(ci, _flame(c, s, lt), col, rim, w)
			ci.draw_colored_polygon(_flame(c + Vector2(0, s * 0.3), s * 0.5, lt + 1.3), Color(col.lightened(0.5), 0.9))
			if lt >= 0.0:   # a bright core that shifts as it burns
				ci.draw_colored_polygon(_flame(c + Vector2(0, s * 0.5), s * 0.24, lt + 2.1), Color(1.0, 0.97, 0.85, 0.85))
		&"leaf":
			var p := PackedVector2Array()
			for i: int in 24:
				var t: float = float(i) / 24.0 * TAU   # an almond: sides bulge most in the middle
				p.append(c + Vector2(sin(t) * s * 0.48 * absf(sin(t)) ** 0.6, -cos(t) * s * 0.95).rotated(0.6))
			_poly(ci, p, col, rim, w)
			var a: Vector2 = c + Vector2(0, s * 0.95).rotated(0.6)
			var b: Vector2 = c + Vector2(0, -s * 0.8).rotated(0.6)
			ci.draw_line(a + (a - c) * 0.2, b, Color(0, 0, 0, 0.4), maxf(1.0, s * 0.08), true)
		&"dagger":
			_poly(ci, PackedVector2Array([Vector2(c.x, c.y - s), Vector2(c.x + s * 0.2, c.y + s * 0.2), Vector2(c.x - s * 0.2, c.y + s * 0.2)]), col, rim, w)
			ci.draw_line(Vector2(c.x - s * 0.5, c.y + s * 0.25), Vector2(c.x + s * 0.5, c.y + s * 0.25), col, s * 0.16, true)
			ci.draw_line(Vector2(c.x, c.y + s * 0.3), Vector2(c.x, c.y + s * 0.8), col, s * 0.18, true)
			ci.draw_circle(Vector2(c.x, c.y + s * 0.88), s * 0.13, col)
		&"horned_helm":
			var dome := Period.rounded_poly(Rect2(c.x - s * 0.55, c.y - s * 0.45, s * 1.1, s * 1.2), Vector2(s * 0.55, s * 0.55), Vector2(s * 0.55, s * 0.55), Vector2(s * 0.08, s * 0.08), Vector2(s * 0.08, s * 0.08), 8)
			_poly(ci, dome, col, rim, w)
			for side: float in [-1.0, 1.0]:
				_poly(ci, PackedVector2Array([Vector2(c.x + side * s * 0.45, c.y - s * 0.05), Vector2(c.x + side * s * 1.0, c.y - s * 0.95),
					Vector2(c.x + side * s * 0.78, c.y - s * 0.2), Vector2(c.x + side * s * 0.5, c.y + s * 0.2)]), col, rim, w)
			ci.draw_line(Vector2(c.x, c.y - s * 0.1), Vector2(c.x, c.y + s * 0.75), Color(0, 0, 0, 0.6), s * 0.14)
		&"club":
			_poly(ci, PackedVector2Array([Vector2(c.x - s * 0.75, c.y + s * 0.9), Vector2(c.x - s * 0.9, c.y + s * 0.75),
				Vector2(c.x + s * 0.2, c.y - s * 0.6), Vector2(c.x + s * 0.75, c.y - s * 0.95),
				Vector2(c.x + s * 0.95, c.y - s * 0.6), Vector2(c.x + s * 0.55, c.y - s * 0.05)]), col, rim, w)
			for q: Vector2 in [Vector2(0.35, -0.55), Vector2(0.65, -0.3), Vector2(0.62, -0.75)]:
				ci.draw_circle(c + q * s, s * 0.08, Color(0, 0, 0, 0.45))
		&"orb":
			ci.draw_circle(c + Vector2(0, -s * 0.15), s * 0.68, rim)
			ci.draw_circle(c + Vector2(0, -s * 0.15), s * 0.62, col)
			ci.draw_circle(c + Vector2(-s * 0.2, -s * 0.38), s * 0.18, Color(1, 1, 1, 0.55))
			ci.draw_rect(Rect2(c.x - s * 0.5, c.y + s * 0.55, s * 1.0, s * 0.3), col)
		&"paw":
			ci.draw_circle(c + Vector2(0, s * 0.35), s * 0.45, col)
			for q: Vector2 in [Vector2(-0.62, -0.15), Vector2(-0.22, -0.55), Vector2(0.22, -0.55), Vector2(0.62, -0.15)]:
				ci.draw_circle(c + q * s, s * 0.2, col)
		&"banner":
			ci.draw_line(Vector2(c.x - s * 0.7, c.y - s * 0.95), Vector2(c.x - s * 0.7, c.y + s * 0.95), col, s * 0.13, true)
			var wv: float = 0.0 if lt < 0.0 else s * 0.07
			var ph: float = maxf(lt, 0.0) * 2.2
			_poly(ci, PackedVector2Array([Vector2(c.x - s * 0.62, c.y - s * 0.85), Vector2(c.x + s * 0.1, c.y - s * 0.85 + sin(ph) * wv * 0.6), Vector2(c.x + s * 0.85, c.y - s * 0.85 + sin(ph - 1.4) * wv),
				Vector2(c.x + s * 0.55, c.y - s * 0.4 + sin(ph - 1.0) * wv), Vector2(c.x + s * 0.85, c.y + s * 0.05 + sin(ph - 1.4) * wv), Vector2(c.x + s * 0.1, c.y + s * 0.05 + sin(ph) * wv * 0.6), Vector2(c.x - s * 0.62, c.y + s * 0.05)]), col, rim, w)
		&"fog":
			for i: int in 3:
				var y: float = c.y - s * 0.55 + i * s * 0.55
				var p := PackedVector2Array()
				for k: int in 9:
					var x: float = c.x - s * 0.9 + k * s * 0.225
					var drift: float = 0.0 if lt < 0.0 else lt * (0.7 + i * 0.25)
					p.append(Vector2(x, y + sin(k * 1.2 + i - drift) * s * 0.12))
				ci.draw_polyline(p, col, s * 0.16, true)
		&"drop":
			var p := PackedVector2Array()
			p.append(Vector2(c.x, c.y - s))
			for i: int in 17:
				var a: float = -PI * 0.15 + PI * 1.3 * i / 16.0
				p.append(Vector2(c.x, c.y + s * 0.3) + Vector2(cos(a), sin(a)) * s * 0.6)
			_poly(ci, p, col, rim, w)
			ci.draw_circle(Vector2(c.x - s * 0.22, c.y + s * 0.25), s * 0.12, Color(1, 1, 1, 0.5))
		&"moon":
			ci.draw_circle(c, s * 0.85, rim)
			ci.draw_circle(c, s * 0.8, col)
			for q: Vector3 in [Vector3(-0.3, -0.2, 0.18), Vector3(0.25, 0.3, 0.12), Vector3(0.3, -0.35, 0.09)]:
				ci.draw_circle(c + Vector2(q.x, q.y) * s, s * q.z, Color(0, 0, 0, 0.18))
		&"snowflake":
			for i: int in 3:
				var d: Vector2 = Vector2.UP.rotated(PI / 3.0 * i) * s * 0.92
				ci.draw_line(c - d, c + d, col, s * 0.13, true)
				for e: float in [-1.0, 1.0]:
					var tip: Vector2 = c + d * e * 0.62
					var n: Vector2 = d.normalized() * e
					ci.draw_line(tip, tip + n.rotated(0.8) * s * 0.3, col, s * 0.09, true)
					ci.draw_line(tip, tip + n.rotated(-0.8) * s * 0.3, col, s * 0.09, true)
		&"ladder":
			for x: float in [-0.45, 0.45]:
				ci.draw_line(Vector2(c.x + x * s, c.y - s * 0.95), Vector2(c.x + x * s, c.y + s * 0.95), col, s * 0.15, true)
			for i: int in 4:
				var y: float = c.y - s * 0.65 + i * s * 0.43
				ci.draw_line(Vector2(c.x - s * 0.45, y), Vector2(c.x + s * 0.45, y), col, s * 0.12, true)
		&"sun":
			for i: int in 8:
				var d: Vector2 = Vector2.UP.rotated(TAU * i / 8.0)
				ci.draw_line(c + d * s * 0.55, c + d * s * 0.95, col, s * 0.14, true)
			ci.draw_circle(c, s * 0.45, rim)
			ci.draw_circle(c, s * 0.4, col)
		&"cross":
			var t: float = s * 0.22
			_poly(ci, PackedVector2Array([Vector2(c.x - t, c.y - s * 0.95), Vector2(c.x + t, c.y - s * 0.95), Vector2(c.x + t, c.y - s * 0.4),
				Vector2(c.x + s * 0.65, c.y - s * 0.4), Vector2(c.x + s * 0.65, c.y + 0.0), Vector2(c.x + t, c.y), Vector2(c.x + t, c.y + s * 0.95),
				Vector2(c.x - t, c.y + s * 0.95), Vector2(c.x - t, c.y), Vector2(c.x - s * 0.65, c.y), Vector2(c.x - s * 0.65, c.y - s * 0.4),
				Vector2(c.x - t, c.y - s * 0.4)]), col, rim, w)
		&"coins":
			for i: int in 3:
				var cc := Vector2(c.x + (i - 1) * s * 0.05, c.y + s * 0.55 - i * s * 0.38)
				var e := PackedVector2Array()
				for k: int in 20:
					var a: float = TAU * k / 20.0
					e.append(cc + Vector2(cos(a) * s * 0.75, sin(a) * s * 0.3))
				_poly(ci, e, col, rim, w)

		&"heart":
			var p := PackedVector2Array()
			for k: int in 32:
				var t: float = TAU * k / 32.0
				# the classic heart curve, scaled to fit 2 * s
				var x: float = 16.0 * pow(sin(t), 3)
				var y: float = 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				p.append(c + Vector2(x, -y - 2.0) * s / 17.0)
			_poly(ci, p, col, rim, w)
		&"puddle":
			# A wide puddle with two drops of splash above it.
			var e := PackedVector2Array()
			for k: int in 24:
				var a: float = TAU * k / 24.0
				e.append(Vector2(c.x, c.y + s * 0.4) + Vector2(cos(a) * s * 0.95, sin(a) * s * 0.42 + sin(a * 3.0) * s * 0.06))
			_poly(ci, e, col, rim, w)
			ci.draw_circle(Vector2(c.x - s * 0.35, c.y - s * 0.4), s * 0.17, col)
			ci.draw_circle(Vector2(c.x + s * 0.3, c.y - s * 0.62), s * 0.13, col)
		&"hourglass":
			var t: float = s * 0.7
			ci.draw_rect(Rect2(c.x - s * 0.8, c.y - s * 0.98, s * 1.6, s * 0.16), col)
			ci.draw_rect(Rect2(c.x - s * 0.8, c.y + s * 0.82, s * 1.6, s * 0.16), col)
			_poly(ci, PackedVector2Array([Vector2(c.x - t, c.y - s * 0.8), Vector2(c.x + t, c.y - s * 0.8), Vector2(c.x + s * 0.1, c.y),
				Vector2(c.x + t, c.y + s * 0.8), Vector2(c.x - t, c.y + s * 0.8), Vector2(c.x - s * 0.1, c.y)]), col, rim, w)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(c.x - s * 0.4, c.y + s * 0.8), Vector2(c.x + s * 0.4, c.y + s * 0.8),
				Vector2(c.x, c.y + s * 0.35)]), Color(0, 0, 0, 0.3))
		&"spears":
			# Three spears standing close, like a crowd.
			for x: float in [-0.55, 0.0, 0.55]:
				var top := Vector2(c.x + x * s, c.y - s * (0.95 if x == 0.0 else 0.75))
				ci.draw_line(top + Vector2(0, s * 0.3), Vector2(c.x + x * s, c.y + s * 0.95), col, s * 0.12, true)
				_poly(ci, PackedVector2Array([top, top + Vector2(s * 0.17, s * 0.38), top + Vector2(-s * 0.17, s * 0.38)]), col, rim, w)


static func _poly(ci: CanvasItem, p: PackedVector2Array, col: Color, rim: Color, w: float) -> void:
	if p.size() < 3:
		return
	if Geometry2D.triangulate_polygon(p).is_empty():
		ci.draw_polyline(p, col, w * 2.0, true)
		return
	ci.draw_colored_polygon(p, col)
	Period.outline(ci, p, rim, w)


## A flame outline. With time >= 0 the upper part licks from side to side and the tip stretches and
## shrinks, so it burns instead of standing still.
static func _flame(c: Vector2, s: float, time: float = -1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i: int in 24:
		var t: float = float(i) / 24.0
		var a: float = PI * 0.5 + TAU * t   # start at the bottom, go around
		var r: Vector2 = Vector2(cos(a) * s * 0.62, sin(a) * s * 0.55)
		var up: float = maxf(0.0, -sin(a))   # top half stretches into a point
		var pt := Vector2(r.x * (1.0 - up * 0.85), s * 0.3 + r.y - up * s * 0.75)
		if time >= 0.0:
			var lick: float = sin(time * 3.1 - pt.y / s * 2.6) * 0.6 + sin(time * 5.3 + pt.y / s * 4.0) * 0.4
			pt.x += lick * s * 0.11 * up
			pt.y -= up * up * s * 0.12 * (0.5 + 0.5 * sin(time * 2.3))
		p.append(c + pt)
	return p
