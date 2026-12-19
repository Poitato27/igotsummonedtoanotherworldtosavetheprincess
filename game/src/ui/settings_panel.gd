## Settings on parchment (title and pause menu): rows of "name ‹ value ›", changed with
## left/right (D-pad, stick, arrows) or a click. Every change goes through Game.set_setting(), which saves
## it to user://settings.json and puts it into effect (Settings, GDD section 10). Rows that can't work yet
## are hidden: voice volume until a line is voiced, and the adult content toggle without its pack.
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
	var st: Settings = _settings()
	var speeds: Array = Array(Settings.SPEEDS)
	_add(&"fight_speed", "Fight speed", speeds.map(func(x: float) -> String: return "x%d" % roundi(x)), speeds, st.fight_speed())
	_add(&"fullscreen", "Screen", ["Window", "Fullscreen"], [false, true], st.fullscreen())
	var vol: Array = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
	var names: Array = vol.map(func(x: float) -> String: return "%d%%" % roundi(x * 100.0))
	_add(&"master_volume", "All sound", names, vol, snappedf(st.master_volume(), 0.1))
	_add(&"music_volume", "Music", names, vol, snappedf(st.music_volume(), 0.1))
	_add(&"sfx_volume", "Effects", names, vol, snappedf(st.sfx_volume(), 0.1))
	var audio := AudioDirector.get_director()
	if audio != null and audio.has_voice():
		_add(&"voice_volume", "Voices", names, vol, snappedf(st.voice_volume(), 0.1))
	_add(&"text_size", "Text size", ["Normal", "Large"], ["normal", "large"], String(st.text_size()))
	_add(&"colorblind_rings", "Team rings", ["Red and blue", "Color-blind"], [false, true], st.colorblind_rings())
	_add(&"reduced_motion", "Motion", ["Full", "Reduced"], [false, true], st.reduced_motion())
	_add(&"auto_continue", "After a fight", ["Wait for a press", "Go on by itself"], [false, true], st.auto_continue())
	if Settings.adult_pack_found():
		_add(&"adult_content", "Adult scenes", ["Off", "On"], [false, true], bool(st.get_value("adult_content")))
	var hint := Period.label("Large text shows on the next screen.", Period.CAPTION, Period.INK2, Period.ITALIC_FONT)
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


func _settings() -> Settings:
	var st: Variant = Game.get("settings")
	return st if st is Settings else Settings.new()


func focus_first() -> void:
	(_rows.get_child(0) as Control).grab_focus()


func _apply(id: StringName, value: Variant) -> void:
	Game.set_setting(String(id), value)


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
		custom_minimum_size = Vector2(560, maxf(40.0, Period.size(Period.SMALL) * 2.0))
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
		var fs: int = Period.size(Period.SMALL)
		var cy: float = size.y * 0.5 + fs * 0.35
		draw_string(Period.BODY_FONT, Vector2(8, cy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Period.INK)
		var v: String = "‹ %s ›" % str(names[index])
		var w: float = Period.XBOLD_FONT.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Period.XBOLD_FONT, Vector2(size.x - w - 8, cy), v, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Period.RED_TEXT if lit() else Period.INK)
		Period.dashed(self, Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(Period.INK3, 0.4), 3.0, 3.0, 1.0)
