## Shows one bond chat (GDD §7): the unit's words (stage note in italics), 2 replies (both fine), her
## answer, and for a heart the scene line. Controller first: up/down pick a reply, A confirms, B skips.
## Mouse: click a reply, click to go on. Emits `finished(chat_key)` when closed (also when skipped).
## Used by the day screen (dawn chats, step chats after a Hang Out) and the Gallery.
class_name ChatView
extends Control

signal finished(chat_key: String)

var _chat: Dictionary = {}
var _pick: int = 0
## 0 = choose a reply, 1 = her answer (and the scene line).
var _step: int = 0
var _px: int = 16
var _panel: PanelContainer
var _head: Label
var _body: RichTextLabel
var _opts: VBoxContainer
var _hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.03, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiTheme.panel_box(Color(0.12, 0.08, 0.1, 0.98), UiTheme.PINK, 3, 14, 24))
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_panel.add_child(col)
	_head = Label.new()
	_head.theme_type_variation = "Heading"
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_head)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.custom_minimum_size = Vector2(680, 0)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_body)
	_opts = VBoxContainer.new()
	_opts.add_theme_constant_override("separation", 6)
	col.add_child(_opts)
	_hint = Label.new()
	_hint.theme_type_variation = "Small"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_hint)
	visible = false


func show_chat(chat_key: String, content: ContentSet, px: int = 16) -> bool:
	_chat = ChatBook.view(chat_key, content)
	if _chat.is_empty():
		return false
	_px = px
	_pick = 0
	_step = 0
	visible = true
	_redraw()
	return true


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(InputActions.CANCEL):
		_close()
	elif _step == 0 and (event.is_action_pressed(InputActions.CURSOR_UP) or event.is_action_pressed(InputActions.CURSOR_DOWN)):
		_pick = 1 - _pick
		_redraw()
	elif event.is_action_pressed(InputActions.CONFIRM):
		_next()
	elif _step == 1 and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_next()
	else:
		return
	get_viewport().set_input_as_handled()


func _next() -> void:
	if _step == 0:
		_step = 1
		_redraw()
	else:
		_close()


func _close() -> void:
	visible = false
	finished.emit(str(_chat.get("key", "")))


func _redraw() -> void:
	for n: Node in _opts.get_children():
		_opts.remove_child(n)
		n.queue_free()
	var u: UnitData = _chat["unit"]
	_head.text = "%s · %s" % [u.first_name() if u != null else "", _chat["title"]]
	var lines := PackedStringArray()
	if str(_chat["note"]) != "":
		lines.append("[i][color=#c9b8a8]%s[/color][/i]" % _chat["note"])
	lines.append(str(_chat["text"]))
	if _step == 0:
		_body.text = "\n\n".join(lines)
		for k: int in 2:
			var b := Button.new()
			b.text = ("▶ " if k == _pick else "   ") + str(_chat["replies"][k])
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(680, 42)
			b.add_theme_font_size_override("font_size", _px)
			if k == _pick:
				b.add_theme_color_override("font_color", UiTheme.FOCUS)
			b.pressed.connect(func() -> void: _pick = k; _next())
			_opts.add_child(b)
		_hint.text = "▲ ▼ pick a reply (both are fine)  ·  A choose  ·  B skip"
	else:
		lines.append("[color=#f2c14e]You:[/color] %s" % _chat["replies"][_pick])
		lines.append("[color=#ff7099]%s:[/color] %s" % [u.first_name() if u != null else "", _chat["answers"][_pick]])
		var scene: String = str(_chat["scene"])
		if ContentPack.adult_on(Settings.current()) and ContentPack.scene_text(str(_chat.get("key", ""))) != "":
			scene = ContentPack.scene_text(str(_chat.get("key", "")))
		if scene != "":
			lines.append("[i][color=#c9b8a8]%s[/color][/i]" % scene)
		_body.text = "\n\n".join(lines)
		_hint.text = "A / click: go on  ·  It stays in the Gallery"
	_fit()
	_fit.call_deferred()


func _fit() -> void:
	_panel.size = Vector2.ZERO
	_panel.reset_size()
	var sz: Vector2 = _panel.get_combined_minimum_size()
	_panel.position = Vector2(640.0 - sz.x * 0.5, 400.0 - sz.y * 0.5)
