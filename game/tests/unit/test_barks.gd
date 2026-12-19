## Fight barks (GDD section 8): lines for every heroine, about one fight in three on first cast, an elite win
## line from a heroine still standing, never more than one per fight, and the bubble on the board.
extends GutTest


func test_every_heroine_has_both_moments() -> void:
	for id: StringName in FightBarks.HEROINES:
		assert_gte(FightBarks.lines(id, FightBarks.FIRST_CAST).size(), 2, "%s first cast" % id)
		assert_gte(FightBarks.lines(id, FightBarks.ELITE_WIN).size(), 2, "%s elite win" % id)


func test_first_cast_comes_in_about_one_fight_in_three() -> void:
	var n: int = 0
	var total: int = 0
	for night: int in range(1, 11):
		for fight: int in range(1, 6):
			for s: int in 10:
				total += 1
				if FightBarks.new(1000 + s, night, fight).cast_fight:
					n += 1
	var share: float = float(n) / float(total)
	assert_between(share, 0.22, 0.45, "share of fights with a cast bark: %.2f" % share)


func test_same_fight_same_answer() -> void:
	assert_eq(FightBarks.new(7, 3, 2).cast_fight, FightBarks.new(7, 3, 2).cast_fight)


func test_one_bark_per_fight() -> void:
	var b := _cast_fight()
	var first: Dictionary = b.on_first_cast(&"isolde")
	assert_eq(first.get("id"), &"isolde")
	assert_true(FightBarks.lines(&"isolde", FightBarks.FIRST_CAST).has(first["text"]))
	assert_string_starts_with(String(first["voice"]), "bark_first_cast_")
	assert_eq(b.on_first_cast(&"maren"), {}, "no second bark")
	assert_eq(b.on_elite_win([&"maren"] as Array[StringName]), {}, "no elite bark after a cast bark")


func test_only_heroines_bark() -> void:
	var b := _cast_fight()
	assert_eq(b.on_first_cast(&"tobin"), {})
	assert_false(b.said)
	assert_eq(b.on_elite_win([&"tobin", &"nell"] as Array[StringName]), {}, "no heroine standing")


func test_elite_win_picks_a_heroine_still_standing() -> void:
	var b := FightBarks.new(3, 4, 5)
	var r: Dictionary = b.on_elite_win([&"tobin", &"wren"] as Array[StringName])
	assert_eq(r.get("id"), &"wren")
	assert_true(FightBarks.lines(&"wren", FightBarks.ELITE_WIN).has(r["text"]))
	assert_string_starts_with(String(r["voice"]), "bark_elite_win_")


func test_no_cast_bark_outside_cast_fights() -> void:
	for s: int in 50:
		var b := FightBarks.new(s, 1, 1)
		if not b.cast_fight:
			assert_eq(b.on_first_cast(&"isolde"), {})
			return
	fail_test("no fight without a cast bark in 50 seeds")


func test_voice_key() -> void:
	assert_eq(FightBarks.voice_key(FightBarks.ELITE_WIN, 0), "bark_elite_win_1")


func test_board_shows_a_bubble_and_says_first_cast_once() -> void:
	var bv: BoardView = (load("res://src/board/board_view.tscn") as PackedScene).instantiate()
	bv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child_autofree(bv)
	bv.size = Vector2(1600, 900)
	var c: ContentSet = FightKit.content()
	var p: Array[UnitPlacement] = [FightKit.place(&"isolde", 3, 4, 2), FightKit.place(&"maren", 3, 6, 2)]
	var e: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3, 1)]
	var s: FightSetup = FightKit.setup(p, e, 5)
	s.config = c.config
	var casts: Array = []
	bv.first_cast.connect(func(bu: BoardUnit) -> void: casts.append(bu))
	bv.set_speed(60.0)
	bv.play_fight(CombatSim.new(s))
	await wait_for_signal(bv.fight_finished, 20.0)
	var seen: Dictionary = {}
	for bu: BoardUnit in casts:
		assert_false(seen.has(bu), "each unit's first cast comes once")
		assert_false(bu.enemy, "only your units")
		seen[bu] = true
	var alive: Array[BoardUnit] = bv.living_allies()
	assert_gt(alive.size(), 0, "someone is still standing")
	var bubble: BarkBubble = bv.say(alive[0], "Shields up, and stay behind me.")
	assert_not_null(bubble)
	assert_eq(bubble.get_parent(), bv.fx_layer)
	await get_tree().process_frame
	assert_gt(bubble._box.x, 0.0, "the bubble has a size")
	assert_lte(bubble._box.x, BarkBubble.MAX_W + BarkBubble.PAD.x * 2.0 + 1.0, "wraps to its width")


func _cast_fight() -> FightBarks:
	for s: int in 200:
		var b := FightBarks.new(s, 2, 3)
		if b.cast_fight:
			return b
	return null


func test_heart_reached_line() -> void:
	for id: StringName in FightBarks.HEROINES:
		assert_eq(FightBarks.lines(id, FightBarks.HEART_REACHED).size(), 1, "%s heart reached" % id)
	var b := _cast_fight()
	b.on_first_cast(&"isolde")
	var r: Dictionary = b.on_heart_reached(&"maren")
	assert_eq(r.get("id"), &"maren", "comes even after a bark")
	assert_eq(String(r["voice"]), "bark_heart_reached_1")
	assert_eq(b.on_elite_win([&"maren"] as Array[StringName]), {}, "no elite line after it")
	assert_eq(FightBarks.new(1, 1, 1).on_heart_reached(&"tobin"), {}, "heroines only")
