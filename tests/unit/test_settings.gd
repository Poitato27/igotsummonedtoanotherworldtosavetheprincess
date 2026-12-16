## Settings v1 (GDD §10, M2a): saved apart from runs, text size x UI scale max 175%, and every
## allowed combo fits the 1280x800 screen (that layout check is in test_playable.gd).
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
