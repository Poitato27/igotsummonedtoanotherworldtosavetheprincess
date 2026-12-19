## The traits scroll on the left of the night screen: parchment between two oak rods, one row per
## trait on your board. A trait that's on gets a full row (badge, count, name, the tier steps and
## what it does). A trait that's off folds to one line (badge, name, "1/2").
## Everything fits between the rods: the scroll grows down toward the shelf when it needs to, and if
## that still isn't enough, the rows lower down fold their text away (it stays in the row's tooltip) and a
## line at the bottom says how to read it.
## A caption under the title says what the step numbers mean. On a pad, View (or T) puts the cursor on
## the scroll: up and down (or the right stick, any time) pick a row and unfold its text; B or View again
## goes back. Up from the top row moves on to the night banner's fight pips (NightBanner.pad_focus).
class_name TraitsScroll
extends Control

## Gap kept above the shop shelf (and the bench in front of it) when the scroll grows down.
const SHELF_ROOM: float = 240.0
## Parchment inset (left, top, right, bottom) inside the control, and the panel's own padding.
const INSET := Vector4(10, 14, 10, 14)
const PAD := Vector4(16, 26, 14, 24)
const ROW_GAP: int = 6
## Gap between the title, the caption, the rows and the read-all line (the column's separation).
const V_SEP: int = 4
const TITLE_SIZE: int = 28
const BADGE_W: float = 42.0

const CAPTION_TEXT := "The numbers are how many units each step needs."
const MORE_TEXT := "Point at a trait, or press %s, to read all of it."

var _rows: VBoxContainer
var _box: PeriodPanel
var _base_h: float = -1.0
var _caption: Label
var _more: Label
var _list: Array[Dictionary] = []
## Picked row (pad / keys), -1 = none.
var _sel: int = -1
var _back_to: Control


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
	v.add_theme_constant_override("separation", V_SEP)
	_box.add_child(v)
	v.add_child(Period.title_label("Traits", TITLE_SIZE, Period.RED_TEXT))
	_caption = Period.label(CAPTION_TEXT, Period.CAPTION, Period.INK2, Period.ITALIC_FONT)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size.x = _inner_w()
	_caption.visible = false
	v.add_child(_caption)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", ROW_GAP)
	v.add_child(_rows)
	_more = Period.label(MORE_TEXT % "T", Period.CAPTION, Period.RED_TEXT, Period.BOLD_FONT)
	_more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_more.custom_minimum_size.x = _inner_w()
	_more.visible = false
	v.add_child(_more)
	focus_mode = Control.FOCUS_ALL
	focus_exited.connect(func() -> void:
		_sel = -1
		_render())
	focus_entered.connect(func() -> void:
		if _sel < 0 and not _list.is_empty():
			move_selection(1))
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
	_list = list.duplicate()
	if _sel >= _list.size():
		_sel = _list.size() - 1
	_render()
	# A trait that just turned on (or went up a step) pops its medal, so the player sees what changed.
	var tiers: Dictionary = {}
	for e: Dictionary in _list:
		var id: StringName = (e["trait"] as TraitData).id
		tiers[id] = int(e["tier"])
		if _tiers_seen and int(e["tier"]) > int(_tiers.get(id, -1)) and _badges.has(id):
			_pop_later.call_deferred(_badges[id])
	_tiers = tiers
	_tiers_seen = true


## trait id -> tier last shown, and the badge drawn for it now (for the turn-on pop).
var _tiers: Dictionary = {}
var _tiers_seen: bool = false
var _badges: Dictionary = {}


func _pop_later(b: Control) -> void:
	if is_instance_valid(b):
		UiFx.pop(b, 1.45, 0.55)


func _render() -> void:
	if _rows == null:
		return
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_badges.clear()
	_caption.visible = not _list.is_empty()
	_more.visible = false
	if _list.is_empty():
		var l := Period.label("Put units on the board to turn on their traits.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = _inner_w()
		_rows.add_child(l)
		size.y = _base_h
		return
	# Which rows get their text: the picked row first, then on traits from the top, while it still fits.
	# Two column gaps (title, caption, rows); the read-all line brings a third with it (more_h).
	var room: float = _max_h() - INSET.y - INSET.w - PAD.y - PAD.w - _title_h() - _caption_h() - 2.0 * V_SEP
	var need: float = 0.0
	for e: Dictionary in _list:
		need += _line_h(e["trait"], int(e["count"])) + ROW_GAP
	var full: Array[bool] = []
	full.resize(_list.size())
	full.fill(false)
	var order: Array[int] = []
	if _sel >= 0:
		order.append(_sel)
	for i: int in _list.size():
		if i != _sel and int(_list[i]["tier"]) >= 0:
			order.append(i)
	var folded: bool = false
	_more.text = MORE_TEXT % ("View" if ButtonPrompt.pad_last else "T")
	var more_h: float = Period.BOLD_FONT.get_multiline_string_size(_more.text, HORIZONTAL_ALIGNMENT_LEFT, _inner_w(), Period.CAPTION).y + 6.0 + V_SEP
	var all_text: float = 0.0
	for i: int in order:
		all_text += _text_h((_list[i]["trait"] as TraitData).text)
	var reserve: float = more_h if need + all_text > room else 0.0
	for i: int in order:
		var t: TraitData = _list[i]["trait"]
		var extra: float = _text_h(t.text)
		if need + extra <= room - reserve or i == _sel:
			need += extra
			full[i] = true
		else:
			folded = true
	if folded:
		need += more_h
		_more.visible = true
	for i: int in _list.size():
		var e: Dictionary = _list[i]
		_rows.add_child(_row(e["trait"], int(e["count"]), int(e["tier"]), full[i], i == _sel))
	size.y = clampf(need + INSET.y + INSET.w + PAD.y + PAD.w + _title_h() + _caption_h() + 2.0 * V_SEP + 8.0, _base_h, _max_h())


## Picks the next / previous row (pad, keys or the right stick) and unfolds its text.
func move_selection(step: int) -> void:
	if _list.is_empty():
		return
	_sel = clampi(_sel + step, 0, _list.size() - 1) if _sel >= 0 else (0 if step > 0 else _list.size() - 1)
	_render()


func selected() -> int:
	return _sel


## View / T: put the cursor on the scroll, or give it back.
func toggle_focus() -> void:
	if has_focus():
		_leave()
		return
	_back_to = get_viewport().gui_get_focus_owner()
	grab_focus()
	if _sel < 0:
		move_selection(1)


## Pad: hands the cursor to the night banner's pips above (each fight's wave in short, R1-PREP-T19).
## They give it back here. False when there is no banner with tips.
func _pips_up() -> bool:
	var up: Control = get_node_or_null(focus_neighbor_top) as Control if not focus_neighbor_top.is_empty() else null
	if up == null and get_parent() != null:
		for c: Node in get_parent().get_children():
			if c is NightBanner:
				up = c
				break
	var banner: NightBanner = up as NightBanner
	return banner != null and banner.pad_focus(self)


func _leave() -> void:
	var back: Control = _back_to
	_back_to = null
	if back != null and is_instance_valid(back) and back.is_visible_in_tree() and back.focus_mode != Control.FOCUS_NONE:
		back.grab_focus()
	else:
		release_focus()


func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_down", true):
		move_selection(1)
	elif e.is_action_pressed("ui_up", true) and _sel <= 0 and not e.is_echo() and _pips_up():
		pass   # up from the top row: the night banner's fight pips, to read each wave
	elif e.is_action_pressed("ui_up", true):
		move_selection(-1)
	elif e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause"):
		_leave()
	else:
		return
	accept_event()


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if ButtonPrompt.pressed(e, &"traits_panel"):
		toggle_focus()
	elif ButtonPrompt.pressed(e, &"traits_down"):
		move_selection(1)
	elif ButtonPrompt.pressed(e, &"traits_up"):
		move_selection(-1)
	else:
		return
	get_viewport().set_input_as_handled()


## The caption under the title, with the gap after it.
func _caption_h() -> float:
	return Period.ITALIC_FONT.get_multiline_string_size(CAPTION_TEXT, HORIZONTAL_ALIGNMENT_LEFT, _inner_w(), Period.CAPTION).y + 6.0


func _title_h() -> float:
	return Period.TITLE_FONT.get_height(TITLE_SIZE) + 4.0


func _text_h(text: String, fs: int = Period.SMALL, w: float = -1.0) -> float:
	return Period.BODY_FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, _text_w() if w < 0.0 else w, fs).y + 2.0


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


func _row(t: TraitData, count: int, tier: int, with_text: bool, picked: bool = false) -> Control:
	var on: bool = tier >= 0
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(t.color, 0.18) if picked else Color(0, 0, 0, 0)
	sb.border_color = Color(Period.RED_TEXT, 0.8) if picked else Color(0, 0, 0, 0)
	sb.set_border_width_all(2 if picked else 0)
	sb.set_corner_radius_all(6)
	box.add_theme_stylebox_override("panel", sb)
	box.tooltip_text = "%s: %s" % [t.display_name, t.text]
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(h)
	var badge := TraitBadge.make(t, not on, true)
	_badges[t.id] = badge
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
	return box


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
