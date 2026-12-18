## Title: the wall at dusk, the game's name, and the Greywall menu.
extends Control

var _menu: VBoxContainer
var _panel: PeriodPanel
var _settings: SettingsPanel
var _continue: PaperItem


func _ready() -> void:
	add_child(Period.cover(load("res://art/ui/plates/home.jpg")))
	var head := VBoxContainer.new()
	head.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	head.position = Vector2(-500, 62)
	head.size = Vector2(1000, 120)
	head.add_theme_constant_override("separation", -6)
	var small := Period.shadowed(Period.title_label("I Got Summoned to Another World", 30, Period.GOLD), Color("2a1408"), 2)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(small)
	var big := Period.shadowed(Period.title_label("to Save the Princess", 64, Color("fbf1da")), Color("2a1408"), 3)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(big)
	add_child(head)

	_panel = PeriodPanel.new()
	_panel.title = "Greywall"
	_panel.pad = Vector4(30, 18, 30, 26)
	_panel.custom_minimum_size = Vector2(400, 0)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 190
	center.add_child(_panel)
	add_child(center)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 0)
	_panel.add_child(_menu)
	_continue = _item("Continue", _on_continue)
	_continue.disabled = not Game.has_run()
	if Game.has_run():
		_continue.sub = "Night %d · day" % Game.run.night
	else:
		_continue.sub = "No run going"
	_item("New run", func() -> void: Game.goto(Game.NEW_RUN))
	var castle := _item("Castle grounds", func() -> void: Game.goto(Game.CASTLE))
	castle.sub = "%d Renown to spend" % Game.profile.renown
	_item("Settings", _open_settings)
	var quit := _item("Quit", func() -> void: get_tree().quit())
	quit.rule = false

	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	var c2 := CenterContainer.new()
	c2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c2.offset_top = 190
	c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c2.add_child(_settings)
	add_child(c2)
	restore_focus()


func _item(text: String, cb: Callable) -> PaperItem:
	var b := PaperItem.new()
	b.text = text
	b.pressed.connect(cb)
	_menu.add_child(b)
	return b


func restore_focus() -> void:
	for c: Node in _menu.get_children():
		var b := c as PaperItem
		if not b.disabled:
			b.grab_focus()
			return


func _on_continue() -> void:
	Game.goto(Game.NIGHT if Game.night != null else Game.DAY)


func _open_settings() -> void:
	_panel.visible = false
	_settings.visible = true
	_settings.focus_first()


func _close_settings() -> void:
	_settings.visible = false
	_panel.visible = true
	(_menu.get_child(3) as Control).grab_focus()
