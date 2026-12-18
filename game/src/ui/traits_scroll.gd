## The traits scroll on the left of the night screen: parchment between two oak rods, one row per
## trait on your board. A trait that's on gets a full row (badge, count, name, the tier steps and
## what it does). A trait that's off folds to one line (badge, name, "1/2").
## Everything fits between the rods: the scroll grows down toward the shelf when it needs to, and if
## that still isn't enough, the rows lower down fold their text away (it stays in the row's tooltip).
class_name TraitsScroll
extends Control

## Gap kept above the shop shelf (and the bench in front of it) when the scroll grows down.
const SHELF_ROOM: float = 240.0
## Parchment inset (left, top, right, bottom) inside the control, and the panel's own padding.
const INSET := Vector4(10, 14, 10, 14)
const PAD := Vector4(16, 26, 14, 24)
const ROW_GAP: int = 6
const TITLE_SIZE: int = 28
const BADGE_W: float = 42.0

var _rows: VBoxContainer
var _box: PeriodPanel
var _base_h: float = -1.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clip_contents = false
	_box = PeriodPanel.new()
	_box.shape = PeriodPanel.Shape.SQUARE
	_box.rim = false
	_box.pad = PAD
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.offset_left = INSET.x
	_box.offset_right = -INSET.z
	_box.offset_top = INSET.y
	_box.offset_bottom = -INSET.w
	_box.clip_contents = true
	add_child(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_box.add_child(v)
	v.add_child(Period.title_label("Traits", TITLE_SIZE, Period.RED_TEXT))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", ROW_GAP)
	v.add_child(_rows)
	var rods := _Rods.new()
	rods.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rods)


## Width the rows have inside the parchment.
func _inner_w() -> float:
	return size.x - INSET.x - INSET.z - PAD.x - PAD.z


func _text_w() -> float:
	return _inner_w() - BADGE_W - 8.0


## The tallest the scroll may get: down to just above the bench and shelf.
func _max_h() -> float:
	var parent_h: float = get_parent_area_size().y if get_parent() != null else 900.0
	return maxf(_base_h, parent_h - SHELF_ROOM - position.y)


func set_traits(list: Array[Dictionary]) -> void:
	if _base_h < 0.0:
		_base_h = size.y
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	if list.is_empty():
		var l := Period.label("Put units on the board to turn on their traits.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = _inner_w()
		_rows.add_child(l)
		size.y = _base_h
		return
	# Which rows get their text: on traits, top first, while it still fits.
	var room: float = _max_h() - INSET.y - INSET.w - PAD.y - PAD.w - _title_h()
	var need: float = 0.0
	for e: Dictionary in list:
		need += _line_h(e["trait"], int(e["count"])) + ROW_GAP
	var full: Array[bool] = []
	for e: Dictionary in list:
		full.append(false)
	for i: int in list.size():
		var e: Dictionary = list[i]
		if int(e["tier"]) < 0:
			continue
		var t: TraitData = e["trait"]
		var extra: float = _text_h(t.text)
		if need + extra <= room:
			need += extra
			full[i] = true
	for i: int in list.size():
		var e: Dictionary = list[i]
		_rows.add_child(_row(e["trait"], int(e["count"]), int(e["tier"]), full[i]))
	size.y = clampf(need + INSET.y + INSET.w + PAD.y + PAD.w + _title_h() + 8.0, _base_h, _max_h())


func _title_h() -> float:
	return Period.TITLE_FONT.get_height(TITLE_SIZE) + 4.0


func _text_h(text: String) -> float:
	return Period.BODY_FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, _text_w(), Period.SMALL).y + 2.0


## Height of the top line of a row (the name may wrap to two lines next to the steps).
func _line_h(t: TraitData, _count: int) -> float:
	var name_w: float = _text_w() - _Step.W * t.tiers.size() - 22.0
	var nh: float = Period.XBOLD_FONT.get_multiline_string_size(t.display_name, HORIZONTAL_ALIGNMENT_LEFT, name_w, Period.SMALL).y
	return maxf(nh, maxf(_Step.W, 30.0))


func _next_step(t: TraitData, count: int) -> int:
	for step: int in t.tiers:
		if count < step:
			return step
	return t.tiers[t.tiers.size() - 1] if not t.tiers.is_empty() else count


func _row(t: TraitData, count: int, tier: int, with_text: bool) -> Control:
	var on: bool = tier >= 0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.tooltip_text = "%s: %s" % [t.display_name, t.text]
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	var badge := TraitBadge.make(t, not on, true)
	badge.badge_size = Vector2(26, 30)
	badge.custom_minimum_size.x = BADGE_W - 4.0
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(badge)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 2)
	if on:
		var n := Period.label(str(count), Period.SMALL, Period.INK, Period.XBOLD_FONT)
		n.custom_minimum_size.x = 16
		n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		top.add_child(n)
	var name := Period.label(t.display_name, Period.SMALL, Period.INK if on else Period.INK2, Period.XBOLD_FONT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 60
	top.add_child(name)
	if on:
		for step: int in t.tiers:
			var s := _Step.new()
			s.step = step
			s.lit = count >= step
			s.color = t.color
			s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			top.add_child(s)
	else:
		# folded: "1/2", how many of the first step you have
		var n := Period.label("%d/%d" % [count, _next_step(t, count)], Period.SMALL, Period.INK2, Period.XBOLD_FONT)
		n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		top.add_child(n)
	v.add_child(top)
	if with_text:
		var d := Period.label(t.text, Period.SMALL, Period.INK2)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = _text_w()
		v.add_child(d)
	h.add_child(v)
	return h


## Two oak rods, top and bottom, wider than the parchment (drawn over it).
class _Rods extends Control:
	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		resized.connect(queue_redraw)

	func _draw() -> void:
		for y: float in [2.0, size.y - 26.0]:
			var rod := Period.round_rect(Rect2(0, y, size.x, 24), 12.0)
			Period.shadow(self, rod, Vector2(0, 4), 5.0, 0.6)
			Period.fill(self, rod, Period.Mat.WOOD, 1.0, Color(0.75, 0.6, 0.5))
			draw_line(Vector2(10, y + 5), Vector2(size.x - 10, y + 5), Color(1, 1, 1, 0.18), 2.0)
			Period.outline(self, rod, Period.OAK_DARK, 2.0)


class _Step extends Control:
	const W: float = 26.0
	var step: int = 2
	var lit: bool = false
	var color: Color = Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(W, W)

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var fs: int = 17
		if lit:
			draw_circle(c, 12.5, Color(0, 0, 0, 0.35))
			draw_circle(c, 12, color)
			draw_circle(c + Vector2(-3, -3), 4, Color(1, 1, 1, 0.3))
			Period.text_centered(self, Period.XBOLD_FONT, fs, str(step), c, Color.WHITE if color.get_luminance() < 0.6 else Period.INK, Color(0, 0, 0, 0.5) if color.get_luminance() < 0.6 else Color(0, 0, 0, 0))
		else:
			draw_circle(c, 12, Color("c9b48c"))
			draw_arc(c, 12, 0, TAU, 24, Color("8a7458"), 1.5, true)
			Period.text_centered(self, Period.XBOLD_FONT, fs, str(step), c, Color("5a4630"))
