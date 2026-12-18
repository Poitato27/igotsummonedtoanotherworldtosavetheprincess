## A controller-first list menu: up/down pick a row, left/right change its value, A confirms, B goes back.
## Used by the start menu, the pause menu and Settings. Text follows the UI scale and text size settings.
class_name MenuList
extends Control

signal closed

class Row:
	extends RefCounted
	var label: String = ""
	## Values for left/right; empty = a button row.
	var values: PackedStringArray = PackedStringArray()
	var index: int = 0
	var on_change: Callable    # (index) -> void
	var on_confirm: Callable   # () -> void
	## (index) -> bool: a value that can't be picked right now (shown greyed, skipped).
	var is_greyed: Callable
	var help: String = ""

var title: String = ""
var footer: String = ""
var rows: Array[Row] = []
var row: int = 0
var close_on_back: bool = true
## Width of the menu panel.
var panel_width: float = 760.0
## Banner field: sable (menus are the castle's own dark banner).
const BANNER: Color = Color("221c27")
## Moves the panel left or right of the centre (the Gallery puts her trophy page beside it).
var offset_x: float = 0.0
## How dark the screen behind the menu gets.
var dim_alpha: float = 0.94
var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _help: Label
var _footer: Label
var _row_nodes: Array[Dictionary] = []   # {box, name, value, left, right}
var _look: Vector2i = Vector2i.ZERO
var _sound_row: int = -1   # the row the last cursor click was for


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.03, 0.05, dim_alpha)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_panel = PanelContainer.new()
	# Heraldry: the menu is a sable banner from a rod; its rows are linen pennants (GDD §9a).
	_panel.add_theme_stylebox_override("panel", HeraldryStyle.banner(BANNER))
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)
	_title = Label.new()
	_title.theme_type_variation = "Heading"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size = Vector2(panel_width - 44.0, 0)
	col.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	_help = Label.new()
	_help.theme_type_variation = "Small"
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.custom_minimum_size = Vector2(panel_width - 44.0, 0)
	col.add_child(_help)
	_footer = Label.new()
	_footer.theme_type_variation = "Small"
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_footer)
	redraw()


func _build_rows() -> void:
	for n: Dictionary in _row_nodes:
		var old: Node = n["box"]
		old.get_parent().remove_child(old)   # gone now, so the panel can shrink this frame
		old.queue_free()
	_row_nodes.clear()
	for i: int in rows.size():
		var r: Row = rows[i]
		var box := PanelContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		box.add_child(h)
		var name := Label.new()
		name.text = r.label
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(name)
		var left := Button.new()
		var value := Label.new()
		var right := Button.new()
		if not r.values.is_empty():
			left.text = "◀"
			right.text = "▶"
			for b: Button in [left, right]:
				b.flat = true
				b.focus_mode = Control.FOCUS_NONE
			left.pressed.connect(func() -> void: row = i; _change(-1); redraw())
			right.pressed.connect(func() -> void: row = i; _change(1); redraw())
			value.custom_minimum_size = Vector2(220, 0)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(left)
			h.add_child(value)
			h.add_child(right)
		box.mouse_entered.connect(func() -> void:
			if row != i:
				row = i
				redraw())
		box.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				row = i
				if r.values.is_empty():
					Audio.play("ui_confirm")
					if r.on_confirm.is_valid():
						r.on_confirm.call()
				else:
					_change(1)
				redraw())
		_list.add_child(box)
		_row_nodes.append({"box": box, "name": name, "value": value, "left": left, "right": right})


func add_button(label: String, on_confirm: Callable, help: String = "") -> Row:
	var r := Row.new()
	r.label = label
	r.on_confirm = on_confirm
	r.help = help
	rows.append(r)
	return r


func add_choice(label: String, values: PackedStringArray, index: int, on_change: Callable, help: String = "", is_greyed: Callable = Callable()) -> Row:
	var r := Row.new()
	r.label = label
	r.values = values
	r.index = index
	r.on_change = on_change
	r.help = help
	r.is_greyed = is_greyed
	rows.append(r)
	return r


func _unhandled_input(event: InputEvent) -> void:
	KeyBindings.note_device(event)
	if not visible or rows.is_empty():
		return
	var handled: bool = true
	if event.is_action_pressed(InputActions.CANCEL) or (event.is_action_pressed(InputActions.PAUSE) and close_on_back):
		if close_on_back:
			Audio.play("ui_back")
			visible = false
			closed.emit()
	elif _pressed(event, InputActions.CURSOR_UP, InputActions.STICK_UP):
		row = posmod(row - 1, rows.size())
	elif _pressed(event, InputActions.CURSOR_DOWN, InputActions.STICK_DOWN):
		row = posmod(row + 1, rows.size())
	elif _pressed(event, InputActions.CURSOR_LEFT, InputActions.STICK_LEFT):
		_change(-1)
	elif _pressed(event, InputActions.CURSOR_RIGHT, InputActions.STICK_RIGHT):
		_change(1)
	elif event.is_action_pressed(InputActions.CONFIRM):
		var r: Row = rows[row]
		if r.values.is_empty():
			Audio.play("ui_confirm")
			if r.on_confirm.is_valid():
				r.on_confirm.call()
		else:
			_change(1)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
		redraw()


func _pressed(event: InputEvent, a: StringName, b: StringName) -> bool:
	return event.is_action_pressed(a, true) or event.is_action_pressed(b)


func _change(d: int) -> void:
	var r: Row = rows[row]
	if r.values.is_empty():
		return
	var n: int = r.values.size()
	var i: int = r.index
	for k: int in n:
		i = posmod(i + d, n)
		if not r.is_greyed.is_valid() or not r.is_greyed.call(i):
			break
	if i != r.index:
		Audio.play("ui_toggle")
	r.index = i
	if r.on_change.is_valid():
		r.on_change.call(i)


func redraw() -> void:
	if _list == null:
		return
	if visible and row != _sound_row:
		if _sound_row >= 0:
			Audio.play("ui_move")
		_sound_row = row
	var st: Settings = Settings.current()
	var look := Vector2i(st.ui_scale, st.text_size)
	if look != _look:
		_look = look
		theme = UiTheme.make(st)
		_title.add_theme_font_size_override("font_size", st.ui_px(26))
	if _row_nodes.size() != rows.size():
		_build_rows()
	_title.text = title
	_title.visible = title != ""
	var sel: StyleBox = HeraldryStyle.pennant(UiTheme.PARCH, true, 6.0)
	var plain: StyleBox = HeraldryStyle.pennant(UiTheme.PARCH, false, 6.0)
	for i: int in rows.size():
		var r: Row = rows[i]
		var n: Dictionary = _row_nodes[i]
		var box: PanelContainer = n["box"]
		box.add_theme_stylebox_override("panel", sel if i == row else plain)
		(n["name"] as Label).add_theme_color_override("font_color", UiTheme.INK)
		if not r.values.is_empty():
			var v: Label = n["value"]
			v.text = r.values[r.index]
			var grey: bool = r.is_greyed.is_valid() and r.is_greyed.call(r.index)
			v.add_theme_color_override("font_color", Color(0.45, 0.43, 0.4) if grey else UiTheme.INK)
	var help: String = rows[row].help if not rows.is_empty() else ""
	_help.text = help
	_help.visible = help != ""
	_footer.text = KeyBindings.fill(footer, KeyBindings.pad_in_use)
	_footer.visible = footer != ""
	_fit()
	_fit.call_deferred()
	if not _row_nodes.is_empty() and is_inside_tree():
		_scroll.ensure_control_visible.call_deferred(_row_nodes[row]["box"])


## Fits the panel on screen (the list scrolls when it is long), centred.
func _fit() -> void:
	if _panel == null:
		return
	var vp: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1280, 800)
	_title.custom_minimum_size = Vector2(panel_width - 44.0, 0)
	_help.custom_minimum_size = Vector2(panel_width - 44.0, 0)
	var box: StyleBox = _panel.get_theme_stylebox("panel")
	var rest: float = _title.get_combined_minimum_size().y + _help.get_combined_minimum_size().y \
		+ _footer.get_combined_minimum_size().y + 30.0 + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM) + 32.0
	var want: float = _list.get_combined_minimum_size().y
	var room: float = vp.y - rest
	if want > room and not _row_nodes.is_empty():
		# Show whole rows only: a row is never cut in half at the bottom (fix list R2-TALK-53).
		var step: float = (_row_nodes[0]["box"] as Control).get_combined_minimum_size().y + 4.0
		room = maxf(step, floorf((room + 4.0) / step) * step - 4.0)
	_scroll.custom_minimum_size = Vector2(panel_width - 44.0, minf(want, room))
	var sz: Vector2 = _panel.get_combined_minimum_size()
	_panel.size = sz
	_panel.position = Vector2((vp.x - sz.x) * 0.5 + offset_x, maxf(16.0, (vp.y - sz.y) * 0.5))


func _value_text(r: Row) -> String:
	var v: String = r.values[r.index]
	if r.is_greyed.is_valid() and r.is_greyed.call(r.index):
		return "[color=#666666]%s[/color]" % v
	return "[color=#ffd94a]%s[/color]" % v
