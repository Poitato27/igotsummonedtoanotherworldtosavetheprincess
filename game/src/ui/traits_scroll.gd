## The traits scroll on the left of the night screen: parchment between two oak rods, one row per
## trait on your board (badge, count, name, what it does, the tier steps).
class_name TraitsScroll
extends Control

var _rows: VBoxContainer
var _box: PeriodPanel


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_box = PeriodPanel.new()
	_box.shape = PeriodPanel.Shape.SQUARE
	_box.rim = false
	_box.pad = Vector4(16, 26, 14, 24)
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.offset_left = 10
	_box.offset_right = -10
	_box.offset_top = 14
	_box.offset_bottom = -14
	add_child(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_box.add_child(v)
	v.add_child(Period.title_label("Traits", 28, Period.RED_TEXT))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 2)
	v.add_child(_rows)
	var rods := _Rods.new()
	rods.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rods)


func set_traits(list: Array[Dictionary]) -> void:
	for c: Node in _rows.get_children():
		c.queue_free()
	if list.is_empty():
		var l := Period.label("Put units on the board to turn on their traits.", 15, Period.INK2, Period.ITALIC_FONT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows.add_child(l)
		return
	var shown: int = 0
	for e: Dictionary in list:
		if shown >= 7:
			break
		shown += 1
		_rows.add_child(_row(e["trait"], int(e["count"]), int(e["tier"])))


func _row(t: TraitData, count: int, tier: int) -> Control:
	var on: bool = tier >= 0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.modulate = Color(1, 1, 1) if on else Color(1, 1, 1, 0.65)
	var badge := TraitBadge.make(t, not on)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(badge)
	var n := Period.label(str(count), 22, Period.INK, Period.XBOLD_FONT)
	n.custom_minimum_size.x = 16
	n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(n)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	var name := Period.label(t.display_name, 18, Period.INK, Period.XBOLD_FONT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 100
	top.add_child(name)
	for step: int in t.tiers:
		var s := _Step.new()
		s.step = step
		s.lit = count >= step
		s.color = t.color
		top.add_child(s)
	v.add_child(top)
	var text: String = t.text
	if not on and not t.tiers.is_empty():
		text = "%d more to turn on" % (t.tiers[0] - count)
	var d := Period.label(text, 14, Period.INK2)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 160
	v.add_child(d)
	h.add_child(v)
	return h


## Two oak rods, top and bottom, wider than the parchment (drawn over it).
class _Rods extends Control:
	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _draw() -> void:
		for y: float in [2.0, size.y - 26.0]:
			var rod := Period.round_rect(Rect2(0, y, size.x, 24), 12.0)
			Period.shadow(self, rod, Vector2(0, 4), 5.0, 0.6)
			Period.fill(self, rod, Period.Mat.WOOD, 1.0, Color(0.75, 0.6, 0.5))
			draw_line(Vector2(10, y + 5), Vector2(size.x - 10, y + 5), Color(1, 1, 1, 0.18), 2.0)
			Period.outline(self, rod, Period.OAK_DARK, 2.0)


class _Step extends Control:
	var step: int = 2
	var lit: bool = false
	var color: Color = Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(24, 24)

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if lit:
			draw_circle(c, 10.5, Color(0, 0, 0, 0.35))
			draw_circle(c, 10, color)
			draw_circle(c + Vector2(-3, -3), 4, Color(1, 1, 1, 0.3))
			Period.text_centered(self, Period.XBOLD_FONT, 13, str(step), c, Color.WHITE if color.get_luminance() < 0.6 else Period.INK, Color(0, 0, 0, 0.5) if color.get_luminance() < 0.6 else Color(0, 0, 0, 0))
		else:
			draw_circle(c, 10, Color("c9b48c"))
			draw_arc(c, 10, 0, TAU, 24, Color("8a7458"), 1.5, true)
			Period.text_centered(self, Period.XBOLD_FONT, 13, str(step), c, Color("6a5640"))
