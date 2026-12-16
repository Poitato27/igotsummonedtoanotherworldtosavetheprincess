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
var _label: RichTextLabel
var _dim: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.03, 0.05, 0.94)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = false
	_label.scroll_active = true
	_label.position = Vector2(300, 90)
	_label.size = Vector2(680, 640)
	add_child(_label)
	redraw()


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
	if not visible or rows.is_empty():
		return
	var handled: bool = true
	if event.is_action_pressed(InputActions.CANCEL) or (event.is_action_pressed(InputActions.PAUSE) and close_on_back):
		if close_on_back:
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
	r.index = i
	if r.on_change.is_valid():
		r.on_change.call(i)


func redraw() -> void:
	if _label == null:
		return
	var s: Settings = Settings.current()
	_label.add_theme_font_size_override("normal_font_size", s.text_px(18))
	_label.add_theme_font_size_override("bold_font_size", s.text_px(22))
	var out: PackedStringArray = PackedStringArray()
	if title != "":
		out.append("[b]%s[/b]\n" % title)
	for i: int in rows.size():
		var r: Row = rows[i]
		var line: String = ("▶ " if i == row else "   ") + r.label
		if not r.values.is_empty():
			var parts: PackedStringArray = PackedStringArray()
			for k: int in r.values.size():
				var v: String = r.values[k]
				if r.is_greyed.is_valid() and r.is_greyed.call(k):
					v = "[color=#666666]%s[/color]" % v
				elif k == r.index:
					v = "[color=#ffd94a][u]%s[/u][/color]" % v
				parts.append(v)
			var inline: bool = r.values.size() <= 4 and " ".join(r.values).length() <= 36
			line += (":  " + "  ".join(parts)) if inline else (":  ◀ %s ▶" % _value_text(r))
		if i == row:
			line = "[color=#fff6c0]%s[/color]" % line
		out.append(line)
	var help: String = rows[row].help if not rows.is_empty() else ""
	out.append("")
	if help != "":
		out.append("[color=#bbbbbb]%s[/color]" % help)
	if footer != "":
		out.append("[color=#999999]%s[/color]" % footer)
	_label.text = "\n".join(out)


func _value_text(r: Row) -> String:
	var v: String = r.values[r.index]
	if r.is_greyed.is_valid() and r.is_greyed.call(r.index):
		return "[color=#666666]%s[/color]" % v
	return "[color=#ffd94a]%s[/color]" % v
