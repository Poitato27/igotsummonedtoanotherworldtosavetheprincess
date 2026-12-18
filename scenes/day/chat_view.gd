## Shows one bond chat (GDD §7): the unit's words (stage note in italics), 2 replies (both fine), her
## answer, and for a heart its scene (GDD §7): the scene text in pages next to her painting (the talk puppet
## stand-in). Controller first: up/down pick a reply, A confirms or turns the page, B skips.
## Mouse: click a reply, click to go on. Emits `finished(chat_key)` when closed (also when skipped);
## `last_pick` is the reply picked (-1 if skipped before a reply).
## Used by the day screen (dawn chats, step chats after a Hang Out) and the Gallery.
class_name ChatView
extends Control

signal finished(chat_key: String)

var _chat: Dictionary = {}
var _pick: int = 0
var last_pick: int = -1
## 0 = choose a reply, 1 = her answer (and the scene line), 2.. = scene pages.
var _step: int = 0
var _pages: PackedStringArray = PackedStringArray()
var _art: TextureRect
var _dim: ColorRect
var _heart_line: String = ""
var _px: int = 16
var _panel: PanelContainer
var _head: Label
var _body: RichTextLabel
var _opts: VBoxContainer
var _hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50   # above the day screen's panels
	var dim := ColorRect.new()
	_dim = dim
	dim.color = Color(0.02, 0.01, 0.03, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.custom_minimum_size = Vector2(1280, 800)   # the parent can be 0 x 0 (the day screen's UI root)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.position = Vector2(20, 70)
	_art.size = Vector2(380, 660)
	_art.visible = false
	add_child(_art)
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


func show_chat(chat_key: String, content: ContentSet, px: int = 16, mem: Dictionary = {}) -> bool:
	_chat = ChatBook.view(chat_key, content, mem)
	if _chat.is_empty():
		return false
	var adult: String = ""
	if ContentPack.adult_on(Settings.current()):
		adult = ContentPack.scene_text("scene_" + chat_key.trim_prefix("chat_"))
		if adult == "":
			adult = ContentPack.scene_text(chat_key)
	_pages = ChatBook.scene_pages(chat_key, mem, adult)
	var u: UnitData = _chat["unit"]
	var tex: Texture2D = null
	if u != null and ResourceLoader.exists("res://art/units2d/%s.png" % u.id):
		tex = load("res://art/units2d/%s.png" % u.id)
	_art.texture = tex
	_art.visible = false
	# Heart reached: her voiced heart line opens the heart chat (GDD §7; subtitles always on).
	_heart_line = ""
	var hk: String = str(_chat.get("title", ""))
	if u != null and hk.begins_with("Heart ") and Settings.current().shows_line("heart"):
		var v: Dictionary = PartnerLines.voiced(u.id, "heart_%s" % hk.trim_prefix("Heart "))
		if not v.is_empty():
			_heart_line = str(v["text"])
			Audio.voice(str(v["speaker"]), str(v["key"]))
	_px = px
	_pick = 0
	last_pick = -1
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
	elif _step >= 1 and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_next()
	else:
		return
	get_viewport().set_input_as_handled()


func _next() -> void:
	if _step == 0:
		last_pick = _pick
	if _step < 1 + _pages.size():
		_step += 1
		_redraw()
	else:
		_close()


func _close() -> void:
	visible = false
	_art.visible = false
	finished.emit(str(_chat.get("key", "")))


func _redraw() -> void:
	for n: Node in _opts.get_children():
		_opts.remove_child(n)
		n.queue_free()
	var u: UnitData = _chat["unit"]
	_head.text = "%s · %s" % [u.first_name() if u != null else "", _chat["title"]]
	if _step >= 2:
		_draw_page(_step - 2)
		_fit()
		_fit.call_deferred()
		return
	_art.visible = false
	_dim.color = Color(0.02, 0.01, 0.03, 0.7)
	var lines := PackedStringArray()
	if _heart_line != "" and _step == 0:
		lines.append("[center]“%s”[/center]" % _heart_line)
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
				UiTheme.mark_focus(b)
			b.pressed.connect(func() -> void: _pick = k; _next())
			_opts.add_child(b)
		_hint.text = KeyBindings.fill("▲ ▼ pick a reply (both are fine)  ·  {A} choose  ·  {B} skip", KeyBindings.pad_in_use)
	else:
		lines.append("[color=#f2c14e]You:[/color] %s" % _chat["replies"][_pick])
		lines.append("%s: %s" % [u.first_name() if u != null else "", _chat["answers"][_pick]])
		var scene: String = str(_chat["scene"])
		if _pages.is_empty() and scene != "":
			lines.append("[i][color=#c9b8a8]%s[/color][/i]" % scene)
		_body.text = "\n\n".join(lines)
		_hint.text = KeyBindings.fill("{A} / click: to the scene  ·  {B} skip" if not _pages.is_empty() else "{A} / click: go on  ·  It stays in the Gallery", KeyBindings.pad_in_use)
	_fit()
	_fit.call_deferred()


## One page of her heart scene: stage notes in italics, the rest as plain text, her painting on the left.
func _draw_page(i: int) -> void:
	for n: Node in _opts.get_children():
		_opts.remove_child(n)
		n.queue_free()
	_art.visible = _art.texture != null
	_dim.color = Color(0.03, 0.02, 0.04, 0.94)
	var out := PackedStringArray()
	for para: String in _pages[i].split("\n\n", false):
		if para.begins_with("[") and para.ends_with("]"):
			out.append("[i][color=#c9b8a8]%s[/color][/i]" % para.substr(1, para.length() - 2))
		else:
			out.append(para.replace("[", "[lb]"))
	_body.text = "\n\n".join(out)
	var last: bool = i == _pages.size() - 1
	_hint.text = KeyBindings.fill("Page %d of %d  ·  {A} / click: %s  ·  {B} skip" % [i + 1, _pages.size(), "close" if last else "next page"], KeyBindings.pad_in_use)


func _fit() -> void:
	_panel.size = Vector2.ZERO
	_panel.reset_size()
	var sz: Vector2 = _panel.get_combined_minimum_size()
	var cx: float = 640.0
	if _step >= 2 and _art.visible:
		cx = 410.0 + (1280.0 - 410.0) * 0.5 - 10.0
	_panel.position = Vector2(cx - sz.x * 0.5, 400.0 - sz.y * 0.5)
