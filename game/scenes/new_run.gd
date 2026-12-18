## Start a run: pick the advisor (one of the 8 heroines), Normal, Story mode, then night 1.
extends Control

var _advisor: StringName = &"isolde"
var _picks: Array[AdvisorPick] = []
var _story: StoryToggle
var _start: WaxSeal


func _ready() -> void:
	add_child(Period.cover(load("res://art/ui/plates/yard.jpg"), 0.25))
	var panel := PeriodPanel.new()
	panel.shape = PeriodPanel.Shape.ARCH
	panel.title = "Start a run"
	panel.arch_height = 70.0
	panel.pad = Vector4(36, 0, 36, 26)
	panel.custom_minimum_size = Vector2(760, 0)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -120
	center.add_child(panel)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var intro := Period.label("Pick your advisor. She stands with you on the wall every day of this run.", 18, Period.INK2)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(intro)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	v.add_child(row)
	for id: StringName in Game.HEROINES:
		var d: UnitData = Game.content.unit_by_id(id)
		if d == null:
			continue
		var p := AdvisorPick.new()
		p.unit = d
		p.pressed.connect(_pick.bind(id))
		row.add_child(p)
		_picks.append(p)
	# difficulty
	var diff := HBoxContainer.new()
	diff.add_theme_constant_override("separation", 14)
	diff.add_child(_diff_card("Normal", "The base game.", true))
	diff.add_child(_diff_card("Difficulty 1", "Win a run on Normal to open it.", false))
	v.add_child(diff)
	_story = StoryToggle.new()
	_story.text = "Story mode:"
	_story.detail = "enemies 20% weaker and +20 castle health."
	v.add_child(_story)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 22)
	var back := IronButton.new()
	back.text = "Back"
	back.custom_minimum_size.x = 90
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_back)
	buttons.add_child(back)
	_start = WaxSeal.new()
	_start.text = "Start\nnight 1"
	_start.radius = 52.0
	_start.font_size = 24
	_start.pressed.connect(func() -> void: Game.new_run(_advisor, RunState.STORY if _story.button_pressed else RunState.NORMAL))
	buttons.add_child(_start)
	v.add_child(buttons)
	_pick(_advisor)
	restore_focus()


func _diff_card(head: String, body: String, on: bool) -> Control:
	var p := PeriodPanel.new()
	p.shape = PeriodPanel.Shape.ROUNDED
	p.radius = 12.0
	p.rim = false
	p.drop_shadow = false
	p.material_kind = Period.Mat.PARCH
	p.pad = Vector4(14, 8, 14, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.modulate = Color(1, 1, 1) if on else Color(1, 1, 1, 0.55)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(Period.label(("" if on else "Locked: ") + head, 19, Period.INK, Period.XBOLD_FONT))
	v.add_child(Period.label(body, 16, Period.INK2))
	p.add_child(v)
	if on:
		p.self_modulate = Color(1.0, 0.93, 0.78)
	return p


func _pick(id: StringName) -> void:
	_advisor = id
	for p: AdvisorPick in _picks:
		p.chosen = p.unit.id == id


func restore_focus() -> void:
	for p: AdvisorPick in _picks:
		if p.chosen:
			p.grab_focus()


func _back() -> void:
	Game.goto(Game.TITLE)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()


## A round advisor portrait with her name under it. Focus moves the gold ring; accept picks her.
class AdvisorPick extends PeriodButton:
	var unit: UnitData
	var chosen: bool = false:
		set(v):
			chosen = v
			queue_redraw()
	var _por := Portrait.new()

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(86, 104)

	func _ready() -> void:
		_por.radius = 38.0
		_por.set_unit(unit)
		_por.position = Vector2(-4 + (size.x - 86) * 0.5, -2)
		_por.size = Vector2(86, 86)
		_por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_por)
		focus_entered.connect(func() -> void: pressed.emit())

	func _process(_d: float) -> void:
		_por.ring = Period.GOLD if chosen else Color("8a6a3a")

	func _draw() -> void:
		Period.text_centered(self, Period.XBOLD_FONT, 15, unit.short_name, Vector2(size.x * 0.5, 94), Period.INK if chosen else Period.INK2)
		if has_focus():
			draw_arc(Vector2(size.x * 0.5, 41), 47, 0, TAU, 48, Period.RED_TEXT, 2.5, true)


## The Story mode switch: a small brass toggle and one line of text.
class StoryToggle extends PeriodButton:
	var detail: String = ""

	func _init() -> void:
		super._init()
		toggle_mode = true
		custom_minimum_size = Vector2(640, 40)

	func _draw() -> void:
		if lit():
			draw_colored_polygon(Period.round_rect(Rect2(Vector2.ZERO, size), 8.0), Color(0.55, 0.36, 0.12, 0.12))
		var track := Period.round_rect(Rect2(6, 8, 46, 24), 12.0)
		draw_colored_polygon(track, Color("4f8a3a") if button_pressed else Color("b8a47c"))
		Period.outline(self, track, Color("6a5640"), 1.5)
		var kx: float = 40.0 if button_pressed else 18.0
		draw_circle(Vector2(kx, 20), 10, Color("fbf3e0"))
		draw_arc(Vector2(kx, 20), 10, 0, TAU, 24, Color("8a7458"), 1.5, true)
		draw_string(Period.XBOLD_FONT, Vector2(66, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Period.INK)
		var w: float = Period.XBOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(Period.BODY_FONT, Vector2(72 + w, 27), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Period.INK)
