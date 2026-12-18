## Settings on parchment (title and pause menu): rows of "name ‹ value ›", changed with
## left/right (D-pad, stick, arrows) or a click.
class_name SettingsPanel
extends PeriodPanel

signal closed

var _rows: VBoxContainer


func _init() -> void:
	title = "Settings"
	ribbon_blue = true
	pad = Vector4(30, 24, 30, 20)
	custom_minimum_size = Vector2(640, 0)


func _ready() -> void:
	super._ready()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 0)
	v.add_child(_rows)
	_add(&"speed", "Fight speed", ["x1", "x2", "x0.5"], [1.0, 2.0, 0.5], Game.fight_speed)
	var fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_add(&"screen", "Screen", ["Window", "Fullscreen"], [false, true], fs)
	var vol: Array = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
	var names: Array = vol.map(func(x: float) -> String: return "%d%%" % roundi(x * 100.0))
	var master: float = db_to_linear(AudioServer.get_bus_volume_db(0))
	_add(&"sound", "Sound", names, vol, snappedf(master, 0.1))
	var hint := Period.label("Music and voices come in a later build.", 14, Period.INK2, Period.ITALIC_FONT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	var back := IronButton.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: closed.emit())
	v.add_child(back)


func _add(id: StringName, label: String, names: Array, values: Array, current: Variant) -> void:
	var r := SettingRow.new()
	r.id = id
	r.text = label
	r.names = names
	r.values = values
	r.index = maxi(0, values.find(current))
	r.changed.connect(_apply)
	_rows.add_child(r)


func focus_first() -> void:
	(_rows.get_child(0) as Control).grab_focus()


func _apply(id: StringName, value: Variant) -> void:
	match id:
		&"speed":
			Game.fight_speed = float(value)
		&"screen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(value) else DisplayServer.WINDOW_MODE_WINDOWED)
		&"sound":
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(value))))


func _unhandled_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


## One settings row.
class SettingRow extends PeriodButton:
	signal changed(id: StringName, value: Variant)
	var id: StringName
	var names: Array = []
	var values: Array = []
	var index: int = 0

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(560, 38)
		pressed.connect(func() -> void: _step(1))

	func _gui_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_right"):
			_step(1)
			accept_event()
		elif e.is_action_pressed("ui_left"):
			_step(-1)
			accept_event()

	func _step(d: int) -> void:
		index = posmod(index + d, values.size())
		changed.emit(id, values[index])
		queue_redraw()

	func _draw() -> void:
		if lit():
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.6, 0.3, 0.25))
		var cy: float = size.y * 0.5 + 6.0
		draw_string(Period.BODY_FONT, Vector2(8, cy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Period.INK)
		var v: String = "‹ %s ›" % str(names[index])
		var w: float = Period.XBOLD_FONT.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(Period.XBOLD_FONT, Vector2(size.x - w - 8, cy), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Period.RED_TEXT if lit() else Period.INK)
		Period.dashed(self, Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(Period.INK3, 0.4), 3.0, 3.0, 1.0)
