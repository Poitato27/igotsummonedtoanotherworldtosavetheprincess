## The shop odds on the shelf: "Odds" and one small chip per unit cost (1 to 5) in the cost colors, with
## the chance in % that a shop card costs that much at your Keep tier. Its tooltip says the tier and
## what the next one opens.
class_name OddsRow
extends Control

const CHIP_W: float = 44.0
const GAP: float = 4.0

var odds: Array = [70, 30, 0, 0, 0]
var keep_tier: int = 1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(_label_w() + 8.0 + 5.0 * CHIP_W + 4.0 * GAP, 28)
	tooltip_text = " "


## row: the odds in % for cost 1..5 (ShopPool.odds, or tonight's override).
func set_odds(row: Array, tier: int) -> void:
	odds = row.duplicate()
	keep_tier = tier
	queue_redraw()


func _label_w() -> float:
	return Period.XBOLD_FONT.get_string_size("Odds", HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION).x


func _get_tooltip(_at: Vector2) -> String:
	var parts: PackedStringArray = []
	for i: int in odds.size():
		if int(odds[i]) > 0:
			parts.append("a %d%% chance to cost %d gold" % [int(odds[i]), i + 1])
	var list: String = parts[0] if parts.size() == 1 else "%s and %s" % [", ".join(parts.slice(0, parts.size() - 1)), parts[parts.size() - 1]]
	var top: int = 0
	for i: int in odds.size():
		if int(odds[i]) > 0:
			top = i + 1
	var t: String = "Your shop sells units that cost up to %d gold. Each shop card has %s." % [top, list]
	if keep_tier < EconomyConfig.main().shop_odds.size():
		var next: Array = ShopPool.odds(keep_tier + 1)
		var opens: int = -1
		for i: int in next.size():
			if int(next[i]) > 0 and (i >= odds.size() or int(odds[i]) == 0):
				opens = i + 1
				break
		if opens > 0:
			t += " Upgrade Keep and %d-gold units show up too." % opens
		else:
			t += " Upgrade Keep and costly units show up more often."
	return t


func _draw() -> void:
	var cy: float = size.y * 0.5
	var lw: float = _label_w()
	Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION, "Odds", Vector2(lw * 0.5, cy), Period.CREAM2, Color(0, 0, 0, 0.85))
	var x: float = lw + 8.0
	for i: int in 5:
		var v: int = int(odds[i]) if i < odds.size() else 0
		var r := Rect2(x, cy - 11.0, CHIP_W, 22.0)
		var pts := Period.round_rect(r, 7.0)
		var col: Color = ShopCard.cost_color(i + 1)
		draw_colored_polygon(Period.grow(pts, 1.5), Color(0, 0, 0, 0.7))
		draw_colored_polygon(pts, col.darkened(0.25) if v > 0 else Color(0.25, 0.2, 0.17))
		draw_line(r.position + Vector2(5, 3), Vector2(r.end.x - 5, r.position.y + 3), Color(1, 1, 1, 0.22 if v > 0 else 0.06), 1.5)
		Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION, "%d%%" % v if v > 0 else "–", r.get_center(), Color.WHITE if v > 0 else Color(1, 1, 1, 0.35), Color(0, 0, 0, 0.6) if v > 0 else Color(0, 0, 0, 0))
		x += CHIP_W + GAP
