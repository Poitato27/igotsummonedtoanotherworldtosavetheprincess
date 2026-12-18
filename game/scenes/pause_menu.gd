## Pause menu (Esc / Start): Resume, Settings, Quit to title, over the dimmed screen.
extends CanvasLayer

var _menu: VBoxContainer
var _settings: SettingsPanel


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = Period.theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.02, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 56)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_top = 130
	root.add_child(h)
	var p := PeriodPanel.new()
	p.title = "Paused"
	p.pad = Vector4(30, 18, 30, 22)
	p.custom_minimum_size = Vector2(360, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(p)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 0)
	p.add_child(_menu)
	_item("Resume", func() -> void: Game.close_pause())
	_item("Settings", _open_settings)
	var q := _item("Quit to title", func() -> void: Game.quit_to_title())
	q.rule = false
	var note := Period.label("Your run is saved. You can quit and come back to it.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(300, 0)
	_menu.add_child(note)
	_settings = SettingsPanel.new()
	_settings.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	h.add_child(_settings)
	(_menu.get_child(0) as Control).grab_focus()


func _item(text: String, cb: Callable) -> PaperItem:
	var b := PaperItem.new()
	b.text = text
	b.font_size = 30
	b.pressed.connect(cb)
	_menu.add_child(b)
	return b


func _open_settings() -> void:
	_settings.visible = true
	_settings.focus_first()


func _close_settings() -> void:
	_settings.visible = false
	(_menu.get_child(1) as Control).grab_focus()


func _unhandled_input(e: InputEvent) -> void:
	if _settings.visible:
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Game.close_pause()
