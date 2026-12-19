## Bars, stars and hover name over one BoardUnit. A separate node so it draws above every unit.
class_name BoardUnitHud
extends Node2D

const STAR := Color(1.0, 0.82, 0.25)
const HP_MINE := Color(0.36, 0.78, 0.3)
const HP_FOE := Color(0.86, 0.2, 0.16)
const MANA := Color(0.35, 0.62, 1.0)
const SELL := Color(1.0, 0.8, 0.3)

var unit: BoardUnit


func _draw() -> void:
	if unit == null or unit.dead:
		return
	var d: float = unit.depth
	if unit.sell_fill > 0.0:
		_sell_ring(d)
	var y: float = unit.head_y() - 8.0 * d
	var w: float = 62.0 * d
	var h: float = 7.0 * d
	var x: float = -w * 0.5
	var bg := Color(0.07, 0.05, 0.04, 0.85)
	# Bench units on the wall show only their stars, close over the head, so nothing reaches
	# up over the front hex row.
	var benched: bool = unit.on_bench and not unit.held
	if benched:
		y += h + 2.0 * d
	if not unit.ghost and not benched:
		draw_rect(Rect2(x - 1.5, y - 1.5, w + 3, h + 3 + (4.0 * d if unit.show_mana else 0.0)), bg)
		if unit.hp_shown > unit.hp_ratio:
			draw_rect(Rect2(x, y, w * unit.hp_shown, h), Color(1, 0.95, 0.85))
		draw_rect(Rect2(x, y, w * unit.hp_ratio, h), HP_FOE if unit.enemy else HP_MINE)
		if unit.shield_ratio > 0.0:
			var sw: float = w * minf(unit.shield_ratio, 1.0)
			draw_rect(Rect2(x + w - sw, y, sw, h * 0.5), Color(0.9, 0.95, 1.0, 0.9))
		if unit.show_mana:
			draw_rect(Rect2(x, y + h + 1.0 * d, w * unit.mana_ratio, 2.5 * d), MANA)
	# Elite mark: a red "!" badge left of the bar (GDD section 5, "Elites").
	if unit.enemy and unit.data != null and unit.data.threat == 2:
		var bc := Vector2(x - 10.0 * d, y + h * 0.5)
		draw_circle(bc, 9.5 * d, Color(0.08, 0.05, 0.04))
		draw_circle(bc, 8.0 * d, Color(0.78, 0.14, 0.1))
		draw_rect(Rect2(bc.x - 1.4 * d, bc.y - 5.5 * d, 2.8 * d, 7.0 * d), Color(1, 0.95, 0.85))
		draw_circle(bc + Vector2(0, 4.2 * d), 1.5 * d, Color(1, 0.95, 0.85))
	# Gear: the piece's badge right of the bar (on the bench, right of the stars). A ghost elite's piece
	# has a gold ring: win the fight to take it. It pulses when the piece works in a fight.
	var g: GearData = _gear()
	if g != null:
		var gc := Vector2(w * 0.5 + 14.0 * d, y + h * 0.5) if not benched else Vector2(w * 0.5 - 2.0 * d, y - 9.0 * d)
		if unit.gear_pulse > 0.0:
			var k: float = 1.0 - unit.gear_pulse
			draw_arc(gc, (13.0 + 14.0 * k) * d, 0.0, TAU, 28, Color(Period.GOLD, unit.gear_pulse), 3.0 * d, true)
		GearBadge.paint(self, g, gc, (13.0 + 3.0 * unit.gear_pulse) * d, false, unit.ghost or unit.gear_pulse > 0.0)
	# Star mark above the bar.
	var r: float = 5.5 * d
	var sy: float = y - r - 3.0 * d
	for i: int in unit.star:
		var cx: float = (i - (unit.star - 1) * 0.5) * r * 2.2
		var k: float = star_pop_scale(unit.star_pop_t, i)
		if k > 0.0:
			_star(Vector2(cx, sy), r * k, STAR)
	if unit.star >= 2 and Living.enabled:   # 2 and 3 star units: their stars twinkle now and then
		Living.watch(self)
		Living.sparkle(self, Vector2(0, sy), r * unit.star * 0.9, Living.clock(self), 17.0, 0.12 * unit.star, 0.6)
	if unit.stun_left > 0.0:
		var t: float = Time.get_ticks_msec() / 1000.0
		for i: int in 3:
			var a: float = t * 4.0 + TAU * i / 3.0
			_star(Vector2(cos(a) * 16.0 * d, sy - 10.0 * d + sin(a) * 5.0 * d), r * 0.9, Color(1, 0.93, 0.4))
	if unit.hovered and unit.data != null:
		var font: Font = FloatText.name_font()
		var fs: int = int(22.0 * d)
		var text: String = unit.data.short_name
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2(-tw * 0.5, sy - r - 8.0 * d)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.08, 0.05, 0.03))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.96, 0.88))


## The piece of gear the unit wears (OwnedUnit or the ghost's UnitPlacement in prep, CombatUnit in a
## fight), or null.
func _gear() -> GearData:
	var src: Object = unit.source as Object
	if src == null:
		return null
	var id: Variant = src.get("gear")
	return GearSet.find(StringName(id)) if id is StringName and id != &"" else null


## Size of star i during a star-up pop (t seconds in; t < 0 = no pop): 0 until its turn, then a
## big pop that settles to 1.
static func star_pop_scale(t: float, i: int) -> float:
	if t < 0.0:
		return 1.0
	var start: float = 0.25 + 0.2 * i
	if t < start:
		return 0.0
	return 1.0 + 1.1 * maxf(0.0, 1.0 - (t - start) * 4.0)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in 10:
		var a: float = -PI / 2.0 + PI * i / 5.0
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, Color(0.25, 0.15, 0.02))
	var inner := PackedVector2Array()
	for p: Vector2 in pts:
		inner.append(c + (p - c) * 0.78)
	draw_colored_polygon(inner, col)


## Hold-to-sell progress: a gold ring that fills clockwise around the unit's feet.
func _sell_ring(d: float) -> void:
	var r: float = 52.0 * d
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.05, 0.03, 0.02, 0.75), 9.0, true)
	var end: float = -PI / 2.0 + TAU * clampf(unit.sell_fill, 0.0, 1.0)
	draw_arc(Vector2.ZERO, r, -PI / 2.0, end, 48, SELL, 6.0, true)
	draw_set_transform(Vector2.ZERO)
