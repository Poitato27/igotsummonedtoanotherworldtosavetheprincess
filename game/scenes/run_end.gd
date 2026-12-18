## Run end: "The castle fell" or "The castle held", how far you got, back to the title or a new run.
extends Control


func _ready() -> void:
	var run: RunState = Game.run
	var won: bool = run != null and run.won()
	add_child(Period.cover(load("res://art/ui/plates/home.jpg"), 0.0 if won else 0.55))
	var p := PeriodPanel.new()
	p.shape = PeriodPanel.Shape.ARCH
	p.arch_height = 80.0
	p.title = "The castle held" if won else "The castle fell"
	p.pad = Vector4(40, 0, 40, 28)
	p.custom_minimum_size = Vector2(660, 0)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var nights: int = 0
	if run != null:
		nights = run.night - 1 if not won else 10
	nights = clampi(nights, 0, 10)
	var story: String
	if won:
		story = "The king's army reached Greywall at dawn. Malgrave's banners are gone from the tree line."
	elif nights <= 0:
		story = "The walls broke on the first night. Next time, fill the board before you start a fight."
	else:
		story = "The walls broke on night %d. You held for %d %s." % [nights + 1, nights, "night" if nights == 1 else "nights"]
	var s := Period.label(story, 19, Period.INK2)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.custom_minimum_size = Vector2(580, 0)
	v.add_child(s)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 6)
	_row(grid, "Nights survived", str(nights))
	var fw: Variant = run.get("fights_won") if run != null else null
	_row(grid, "Fights won", str(int(fw) if fw != null else Game.fights_won))
	if run != null:
		_row(grid, "Castle health left", "%d / %d" % [maxi(0, run.castle_health), run.castle_max])
	v.add_child(grid)
	if run != null and won:
		var d: UnitData = Game.content.unit_by_id(run.advisor)
		if d != null:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			var por := Portrait.new()
			por.radius = 36.0
			por.set_unit(d)
			h.add_child(por)
			var q := Period.label("\"Ten nights. I'll admit it now that it's over: I wasn't sure.\"", 18, Period.INK, Period.ITALIC_FONT)
			q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(q)
			v.add_child(h)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	var back := IronButton.new()
	back.text = "Back to title"
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: Game.quit_to_title())
	buttons.add_child(back)
	var again := WaxSeal.new()
	again.text = "New\nrun"
	again.radius = 54.0
	again.pressed.connect(func() -> void: Game.goto(Game.NEW_RUN))
	buttons.add_child(again)
	v.add_child(buttons)
	Game.run = null
	Game.night = null
	again.grab_focus()


func _row(grid: GridContainer, name: String, value: String) -> void:
	var l := Period.label(name, 18, Period.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 440
	grid.add_child(l)
	var r := Period.label(value, 18, Period.INK, Period.XBOLD_FONT)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.custom_minimum_size.x = 140
	grid.add_child(r)


func restore_focus() -> void:
	pass
