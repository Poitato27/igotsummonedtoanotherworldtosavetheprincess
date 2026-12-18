extends GutTest
## The period UI kit: every piece builds, sizes itself and draws without errors.


func test_theme_has_fonts() -> void:
	var t: Theme = Period.theme()
	assert_not_null(t.default_font)
	assert_eq(t.default_font_size, 18)


func test_rounded_poly_has_no_duplicate_points() -> void:
	var pts: PackedVector2Array = Period.round_rect(Rect2(0, 0, 100, 40), 20.0)
	for i: int in pts.size():
		assert_gt(pts[i].distance_to(pts[(i + 1) % pts.size()]), 0.1)
	assert_false(Geometry2D.triangulate_polygon(pts).is_empty(), "pill shape triangulates")


func test_buttons_take_focus() -> void:
	for b: PeriodButton in [WaxSeal.new(), IronButton.new(), PaperItem.new()]:
		b.text = "Start"
		add_child_autofree(b)
		assert_eq(b.focus_mode, Control.FOCUS_ALL)
		assert_gt(b.get_combined_minimum_size().x, 10.0)


func test_unit_sheet_shows_a_unit_and_a_blank() -> void:
	var content: ContentSet = load("res://data/content.tres")
	var sheet := UnitSheet.new()
	sheet.config = content.config
	add_child_autofree(sheet)
	sheet.show_unit(content.unit_by_id(&"maren"))
	assert_eq(sheet._ribbon.text, "Maren")
	sheet.show_unit(null)
	assert_eq(sheet._ribbon.text, "Your team")


func test_unit_stats_match_role_math() -> void:
	var content: ContentSet = load("res://data/content.tres")
	var d: UnitData = content.unit_by_id(&"maren")
	var one: Dictionary = Period.unit_stats(content.config, d, 1)
	var two: Dictionary = Period.unit_stats(content.config, d, 2)
	assert_gt(int(two["health"]), int(one["health"]))
	assert_eq(int(one["range"]), content.config.ranged_range)
