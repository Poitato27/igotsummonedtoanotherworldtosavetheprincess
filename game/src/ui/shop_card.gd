## One shop card on the bottom shelf: round-topped parchment card in the unit's color, her initial,
## name ribbon, trait badges and price. Empty (bought) slots show a faint frame.
class_name ShopCard
extends PeriodButton

var unit: UnitData:
	set(v):
		unit = v
		disabled = v == null
		queue_redraw()
var short: bool = false:   # can't afford
	set(v):
		short = v
		queue_redraw()


func _init() -> void:
	super._init()
	custom_minimum_size = Vector2(142, 158)


func _draw() -> void:
	var r := Rect2(Vector2(4, 6), size - Vector2(8, 10))
	var top := Vector2(r.size.x * 0.5, 54)
	var pts := Period.rounded_poly(r, top, top, Vector2(4, 4), Vector2(4, 4), 16)
	if unit == null:
		Period.outline(self, pts, Color(0.95, 0.85, 0.6, 0.25), 2.0)
		return
	var lift: float = -6.0 if lit() else 0.0
	var moved := PackedVector2Array()
	for p: Vector2 in pts:
		moved.append(p + Vector2(0, lift))
	pts = moved
	Period.shadow(self, pts, Vector2(0, 8), 10.0, 0.75)
	Period.fill(self, Period.grow(pts, 4.0), Period.Mat.WOOD, 1.0, Color(0.5, 0.38, 0.3))
	Period.fill(self, pts, Period.Mat.PARCH, 1.0, Color(0.95, 0.95, 0.95) if not short else Color(0.7, 0.7, 0.7))
	Period.inner_shade(self, pts, Color("7a4a1e"), 12.0)
	Period.outline(self, Period.grow(pts, 4.5), Period.OAK_DARK, 2.0)
	if has_focus():
		Period.outline(self, Period.grow(pts, 7.0), Period.GOLD, 3.0)
	var c: Color = unit.color
	# medallion with her initial
	var mc := Vector2(size.x * 0.5, 62 + lift)
	draw_circle(mc, 38, c.darkened(0.45))
	for i: int in 8:
		var t: float = float(i) / 8.0
		draw_circle(mc + Vector2(-4, -6) * t, 36.0 * (1.0 - t * 0.7), c.darkened(0.3).lerp(c.lightened(0.15), t))
	Period.text_centered(self, Period.TITLE_FONT, 44, unit.short_name.substr(0, 1), mc, Color("fbf3e0"), Color(0, 0, 0, 0.4))
	# cloth band with the name
	var by: float = r.end.y - 52.0 + lift
	var band := PackedVector2Array([Vector2(r.position.x, by + 8), Vector2(r.get_center().x, by), Vector2(r.end.x, by + 8), Vector2(r.end.x, by + 30), Vector2(r.position.x, by + 30)])
	Period.fill(self, band, Period.Mat.CLOTH_RED, 1.0, Color.WHITE)
	draw_colored_polygon(band, Color(c.darkened(0.35), 0.9))
	draw_line(Vector2(r.position.x, by + 9), Vector2(r.get_center().x, by + 1), Color(1, 1, 1, 0.3), 1.5)
	draw_line(Vector2(r.get_center().x, by + 1), Vector2(r.end.x, by + 9), Color(1, 1, 1, 0.3), 1.5)
	Period.text_centered(self, Period.TITLE_FONT, 22, unit.short_name, Vector2(size.x * 0.5, by + 18), Color.WHITE, Color(0, 0, 0, 0.9))
	# trait shields and price
	var x: float = r.position.x + 10.0
	for t: TraitData in unit.traits:
		var sp := Period.shield_poly(Rect2(x, r.end.y - 18 + lift, 15, 17))
		draw_colored_polygon(Period.grow(sp, 1.5), Color("1a0f07"))
		draw_colored_polygon(sp, t.color)
		x += 19.0
	var pc := Vector2(r.end.x - 18, r.end.y - 10 + lift)
	Coin.paint(self, pc, 13.0, str(unit.cost), short)
	if short:
		Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION, "Need gold", Vector2(size.x * 0.5, 22 + lift), Period.RED_TEXT)
