## Fix list round 2, batch 4: full-screen talk scene, Gallery needs, run-end count (docs/review/fixlist.md).
extends GutTest


func test_talk_places_and_isolde_puppet() -> void:
	assert_eq(TalkBackdrop.place_for("Heart 1"), TalkBackdrop.Place.WALL_WALK)
	assert_eq(TalkBackdrop.place_for("Step 1"), TalkBackdrop.Place.WALL_WALK)
	assert_eq(TalkBackdrop.place_for("Heart 3"), TalkBackdrop.Place.QUARTERS)
	assert_true(HeroinePuppet.has_puppet(&"knight_commander"))
	assert_false(HeroinePuppet.has_puppet(&"court_mage"))
	var p := HeroinePuppet.new()
	p.load_folder(HeroinePuppet.DIR + "knight_commander")
	assert_gt(p.canvas_size.y, 0.0)
	assert_gt(p.get_child_count(), 10)
	p.free()


func test_gallery_locked_hearts_say_exact_needs() -> void:
	var g := Gallery.new()
	g.profile = Profile.new()
	g.profile.bonds[&"knight_commander"] = 36
	var u: UnitData = g.content.unit_by_id(&"knight_commander")
	assert_eq(g.need_text(u, 2), "needs 40 bond · you have 36")
	assert_string_contains(g.need_text(u, 3), "Heart 3 challenge")
	assert_eq(g.short_need(u, 2), "40 bond")
	g.profile.bonds[&"knight_commander"] = 64
	assert_string_contains(g.need_text(u, 3), "Heart 3 challenge: win a fight")
	g.free()


func test_run_end_hook_line() -> void:
	assert_eq(DayScreen.END_HOOK, "Your army is gone at dawn. She stays.")
