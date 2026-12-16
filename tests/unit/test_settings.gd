## Settings v1 (GDD §10, M2a): saved apart from runs, text size x UI scale max 175%, and every
## allowed combo fits the 1280x800 screen (the layout check here; real screenshots: docs/m2a/img).
extends GutTest


func test_allowed_combos() -> void:
	var combos: Array[Vector2i] = Settings.allowed_combos()
	assert_eq(combos.size(), 6, "100/100, 100/125, 100/150, 125/100, 125/125, 150/100")
	assert_false(Settings.text_allowed(150, 125))
	assert_false(Settings.text_allowed(125, 150))


func test_ui_scale_drops_text_size_when_needed() -> void:
	var s := Settings.new()
	s.text_size = 150
	s.set_ui_scale(150)
	assert_eq(s.text_size, 100)


func test_text_never_under_13_px() -> void:
	var s := Settings.new()
	assert_eq(s.text_px(16), 16)
	assert_gte(s.text_px(10), 13)
	s.ui_scale = 125
	s.text_size = 125
	assert_eq(s.text_px(16), 25)


func test_save_and_load() -> void:
	var path: String = "user://test_settings.cfg"
	var a := Settings.new()
	a.volume["Voice"] = 30
	a.fight_speed = 2
	a.prep_timer = 2
	a.ui_scale = 125
	a.text_size = 125
	a.hold_ms = 800
	a.press_twice = true
	a.auto_pause = false
	a.button_legend = false
	a.save_file(path)
	var b := Settings.new()
	b.load_file(path)
	assert_eq(b.volume["Voice"], 30)
	assert_eq(b.fight_speed, 2)
	assert_eq(b.prep_timer, 2)
	assert_eq(b.ui_scale, 125)
	assert_eq(b.text_size, 125)
	assert_eq(b.hold_ms, 800)
	assert_true(b.press_twice)
	assert_false(b.auto_pause)
	assert_false(b.button_legend)
	DirAccess.remove_absolute(path)


func test_prep_timer_values() -> void:
	var s := Settings.new()
	s.prep_timer = 1
	assert_eq(s.prep_seconds(true), 75)
	assert_eq(s.prep_seconds(false), 35)
	s.prep_timer = 2
	assert_eq(s.prep_seconds(true), 90)
	s.prep_timer = 0
	assert_eq(s.prep_seconds(false), 0)


func test_every_combo_fits_1280x800() -> void:
	# Lay out the night screen's HUD at each allowed combo and check that the top bar and the button
	# legend fit their boxes (the side panel scrolls with the right stick).
	var st: Settings = Settings.current()
	var keep: Vector2i = Vector2i(st.ui_scale, st.text_size)
	NightScreen.saving = false
	for c: Vector2i in Settings.allowed_combos():
		st.ui_scale = c.x
		st.text_size = c.y
		var o := NightOptions.setup(2)
		o.run_seed = 4
		NightScreen.pending_options = o
		var scene: Node = load("res://scenes/night/night_screen.tscn").instantiate()
		add_child_autofree(scene)
		scene._enter_prep()
		scene._refresh_hud()
		var top: Label = scene._top
		var font: Font = top.get_theme_font("font")
		var w: float = font.get_string_size(top.text, HORIZONTAL_ALIGNMENT_LEFT, -1, top.get_theme_font_size("font_size")).x
		assert_lte(w, 1280.0 - top.position.x - 8.0, "top bar fits at UI %d%% / text %d%%" % [c.x, c.y])
		var legend: Label = scene._legend
		var lh: int = legend.get_line_count() * legend.get_line_height()
		assert_lte(lh, 800 - int(legend.position.y), "legend fits at UI %d%% / text %d%%" % [c.x, c.y])
	st.ui_scale = keep.x
	st.text_size = keep.y
	NightScreen.saving = true
