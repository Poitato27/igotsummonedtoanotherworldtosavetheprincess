## The gear pick after an elite win (GDD section 5, "Castle gear"): a parchment card over the dimmed
## board with 3 pieces side by side. Picking one puts it in the gear tray.
class_name GearPick
extends Control

signal picked(id: StringName)

var choices: Array[GearData] = []
var _cards: Array[_Card] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.01, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PeriodPanel.new()
	panel.title = "Castle gear"
	panel.title_size = 30
	panel.pad = Vector4(30, 30, 30, 26)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var sub := Period.label("You won the elite fight. Pick one piece of gear for your tray.", Period.BODY, Period.INK, Period.BOLD_FONT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	for g: GearData in choices:
		var c := _Card.new()
		c.gear = g
		c.pressed.connect(_pick.bind(g.id))
		row.add_child(c)
		_cards.append(c)
	for i: int in _cards.size():
		var c: _Card = _cards[i]
		c.focus_neighbor_left = c.get_path_to(_cards[(i - 1 + _cards.size()) % _cards.size()])
		c.focus_neighbor_right = c.get_path_to(_cards[(i + 1) % _cards.size()])
		c.focus_neighbor_top = c.get_path()
		c.focus_neighbor_bottom = c.get_path()
	var foot := Period.label("In prep, drag a piece from the tray onto a unit. Each unit can wear one piece.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)
	restore_focus.call_deferred()


func restore_focus() -> void:
	if not _cards.is_empty():
		_cards[mini(1, _cards.size() - 1)].grab_focus()


func _pick(id: StringName) -> void:
	picked.emit(id)


## One piece: a big token, its name and its rule.
class _Card extends PeriodButton:
	const W: float = 250.0
	const H: float = 250.0
	var gear: GearData

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(W, H)

	func _ready() -> void:
		var v := VBoxContainer.new()
		v.position = Vector2(14, 104)
		v.size = Vector2(W - 28, H - 110)
		v.add_theme_constant_override("separation", 4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(v)
		var n := Period.title_label(gear.display_name, Period.HEADING, Period.INK)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var t := Period.label(gear.text, Period.SMALL, Period.INK)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = W - 28
		v.add_child(t)

	func _draw() -> void:
		var pts := Period.round_rect(Rect2(Vector2.ZERO, size), 16.0)
		if lit():
			for i: int in 3:
				Period.outline(self, Period.grow(pts, 3.0 + i * 3.0), Color(Period.GOLD, 0.35 - i * 0.1), 4.0)
		Period.fill(self, pts, Period.Mat.PARCH, 1.0, Color(1, 0.97, 0.9) if lit() else Color(0.93, 0.88, 0.8))
		Period.inner_shade(self, pts, Color("7a4a1e"), 18.0)
		Period.outline(self, pts, Period.GOLD_DARK if lit() else Period.OAK_DARK, 2.5 if lit() else 2.0)
		GearBadge.paint(self, gear, Vector2(size.x * 0.5, 54.0), 40.0, false, lit())
