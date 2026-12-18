extends GutTest
## BoardView: loads, maps hexes to the screen and back, and plays a fight to the same result as run().


func _view() -> BoardView:
	var bv: BoardView = (load("res://src/board/board_view.tscn") as PackedScene).instantiate()
	bv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child_autofree(bv)
	bv.size = Vector2(1600, 900)
	return bv


func _short_setup(seed: int) -> FightSetup:
	var c: ContentSet = FightKit.content()
	var p: Array[UnitPlacement] = [FightKit.place(&"isolde", 3, 4, 2), FightKit.place(&"maren", 3, 6, 2)]
	var e: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3, 1)]
	var s: FightSetup = FightKit.setup(p, e, seed)
	s.config = c.config
	return s


func test_loads() -> void:
	var bv: BoardView = _view()
	assert_not_null(bv)
	assert_true(bv.get_board_rect().size.x > 0.0)


func test_hex_screen_round_trip() -> void:
	var bv: BoardView = _view()
	for i: int in Hex.COUNT:
		assert_eq(bv.screen_to_hex(bv.hex_to_screen(i)), i, "hex %d" % i)
	for s: int in BoardGeometry.BENCH_SLOTS:
		assert_eq(bv.screen_to_bench(bv.bench_to_screen(s)), s, "bench %d" % s)


func test_round_trip_after_new_rect() -> void:
	var bv: BoardView = _view()
	bv.set_board_rect(Rect2(250, 60, 900, 600))
	for i: int in Hex.COUNT:
		assert_eq(bv.screen_to_hex(bv.hex_to_screen(i)), i, "hex %d" % i)


func test_show_prep_and_ghosts() -> void:
	var bv: BoardView = _view()
	var c: ContentSet = FightKit.content()
	bv.show_prep(BoardDemo.sample_board(c), BoardDemo.sample_bench(c), BoardDemo.sample_enemies(c))
	assert_eq(bv.units_layer.get_child_count(), BoardDemo.MINE.size() + BoardDemo.BENCH.size() + BoardDemo.FOES.size())


func test_drag_to_bench_requests_move() -> void:
	var bv: BoardView = _view()
	var c: ContentSet = FightKit.content()
	bv.show_prep(BoardDemo.sample_board(c), BoardDemo.sample_bench(c), [] as Array[UnitPlacement])
	watch_signals(bv)
	var from: int = Hex.index(Vector2i(3, 6))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = bv.hex_to_screen(from) + Vector2(0, -20)
	bv._gui_input(press)
	var move := InputEventMouseMotion.new()
	move.position = bv.bench_to_screen(8) + Vector2(0, -20)
	bv._gui_input(move)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = move.position
	bv._gui_input(release)
	assert_signal_emitted_with_parameters(bv, "move_requested", [BoardView.ZONE_BOARD, from, BoardView.ZONE_BENCH, 8])


func test_play_fight_gives_run_result() -> void:
	var want: FightResult = CombatSim.new(_short_setup(5)).run()
	var bv: BoardView = _view()
	watch_signals(bv)
	bv.set_speed(60.0)
	bv.play_fight(CombatSim.new(_short_setup(5)))
	await wait_for_signal(bv.fight_finished, 20.0)
	assert_signal_emitted(bv, "fight_finished")
	var got: FightResult = get_signal_parameters(bv, "fight_finished")[0]
	assert_eq(got.outcome, want.outcome)
	assert_eq(got.ticks, want.ticks)
	assert_eq(got.event_hash, want.event_hash)


func test_skip_fight_gives_run_result() -> void:
	var want: FightResult = CombatSim.new(_short_setup(9)).run()
	var bv: BoardView = _view()
	watch_signals(bv)
	bv.play_fight(CombatSim.new(_short_setup(9)))
	bv.skip_fight()
	var got: FightResult = get_signal_parameters(bv, "fight_finished")[0]
	assert_eq(got.event_hash, want.event_hash)
	assert_eq(got.outcome, want.outcome)


# ---------------------------------------------------------------- R1 review fixes

func _prep_view() -> BoardView:
	var bv: BoardView = _view()
	var c: ContentSet = FightKit.content()
	bv.show_prep(BoardDemo.sample_board(c), BoardDemo.sample_bench(c), [] as Array[UnitPlacement])
	return bv


func _sell_event(pressed: bool) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = &"sell_unit"
	e.pressed = pressed
	return e


func test_pad_x_only_rerolls_and_pad_y_sells() -> void:
	var x := InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	x.pressed = true
	assert_true(x.is_action("reroll"), "X rerolls")
	assert_false(x.is_action("sell_unit"), "X never sells")
	var y := InputEventJoypadButton.new()
	y.button_index = JOY_BUTTON_Y
	y.pressed = true
	assert_true(y.is_action("sell_unit"), "Y (held) sells")
	var s := InputEventKey.new()
	s.physical_keycode = KEY_S
	s.pressed = true
	assert_true(s.is_action("sell_unit"), "S (held) sells")
	# X on a unit under the cursor does nothing on the board.
	var bv: BoardView = _prep_view()
	watch_signals(bv)
	bv._set_hover(bv._prep_units["b%d" % Hex.index(Vector2i(3, 6))])
	bv._unhandled_input(x)
	bv._process(1.0)
	assert_signal_not_emitted(bv, "sell_requested")


func test_sell_needs_a_hold() -> void:
	var bv: BoardView = _prep_view()
	watch_signals(bv)
	var hex: int = Hex.index(Vector2i(3, 6))
	var bu: BoardUnit = bv._prep_units["b%d" % hex]
	bv._set_hover(bu)
	bv._unhandled_input(_sell_event(true))
	bv._process(BoardView.SELL_HOLD * 0.5)
	assert_signal_not_emitted(bv, "sell_requested", "not yet")
	assert_almost_eq(bu.sell_fill, 0.5, 0.01, "fill ring half full")
	bv._process(BoardView.SELL_HOLD * 0.6)
	assert_signal_emitted_with_parameters(bv, "sell_requested", [BoardView.ZONE_BOARD, hex])


func test_sell_tap_does_not_sell() -> void:
	var bv: BoardView = _prep_view()
	watch_signals(bv)
	var bu: BoardUnit = bv._prep_units["b%d" % Hex.index(Vector2i(3, 6))]
	bv._set_hover(bu)
	bv._unhandled_input(_sell_event(true))
	bv._process(0.2)
	bv._unhandled_input(_sell_event(false))
	bv._process(1.0)
	assert_signal_not_emitted(bv, "sell_requested")
	assert_eq(bu.sell_fill, 0.0, "ring gone")


func test_your_rings_are_one_team_color_never_red() -> void:
	var enemy: Color = UnitArt.ring_color(null, true)
	for d: UnitData in FightKit.content().units:
		var c: Color = UnitArt.ring_color(d, false)
		assert_eq(c, UnitArt.TEAM_RING, "%s uses the team ring" % d.id)
		assert_true(c.b > c.r and absf(c.h - enemy.h) > 0.3, "%s ring is not red" % d.id)


func _malgrave_setup() -> FightSetup:
	var rc: RunContent = RunContent.default()
	var s := FightKit.setup([FightKit.place(&"astrid", 3, 4, 3), FightKit.place(&"celeste", 2, 4, 3), FightKit.place(&"zara", 3, 6, 3)],
			[UnitPlacement.new(rc.malgrave, 1, FightKit.h(3, 3))])
	s.is_boss = true
	s.boss_rule = &"malgrave"
	s.boss_guard = rc.body(rc.malgrave_army, false, 4, true)
	return s


func _assert_board_unit_for_every_sim_unit(bv: BoardView, sim: CombatSim) -> void:
	assert_eq(bv._fight_units.size(), sim.units.size(), "a BoardUnit for every sim unit")
	for i: int in sim.units.size():
		var bu: BoardUnit = bv._fu(i)
		assert_not_null(bu, "unit %d drawn" % i)
		if bu != null:
			assert_eq(bu.source, sim.units[i], "unit %d is the right one" % i)
			assert_eq(bu.get_parent(), bv.units_layer, "unit %d on the board" % i)


func test_malgrave_guards_are_drawn() -> void:
	var want: FightResult = CombatSim.new(_malgrave_setup()).run()
	var bv: BoardView = _view()
	watch_signals(bv)
	var sim := CombatSim.new(_malgrave_setup())
	var before: int = sim.units.size()
	bv.set_speed(80.0)
	bv.play_fight(sim)
	await wait_for_signal(bv.fight_finished, 30.0)
	assert_eq(sim.units.size(), before + 2, "the guards joined (fight went past half health)")
	_assert_board_unit_for_every_sim_unit(bv, sim)
	var got: FightResult = get_signal_parameters(bv, "fight_finished")[0]
	assert_eq(got.event_hash, want.event_hash, "drawing does not change the fight")


func test_malgrave_guards_are_drawn_after_skip() -> void:
	var bv: BoardView = _view()
	var sim := CombatSim.new(_malgrave_setup())
	var before: int = sim.units.size()
	bv.play_fight(sim)
	bv.skip_fight()
	assert_eq(sim.units.size(), before + 2)
	_assert_board_unit_for_every_sim_unit(bv, sim)


func test_fast_hits_merge_into_one_number() -> void:
	var bv: BoardView = _view()
	bv.play_fight(CombatSim.new(_short_setup(5)))
	bv._anim_damage(0, 40)
	bv._anim_damage(0, 50)
	bv._anim_damage(0, 60)
	var bu: BoardUnit = bv._fu(0)
	assert_eq(bu.numbers.size(), 1, "one number")
	assert_eq(bu.numbers[0].text, "150")
	assert_eq(bu.numbers[0].hits, 3)


func test_numbers_never_overlap_the_bar_each_other_or_the_top_bar() -> void:
	var bv: BoardView = _view()
	bv.play_fight(CombatSim.new(_short_setup(5)))
	for id: int in bv._fight_units.size():
		var bu: BoardUnit = bv._fu(id)
		bv._anim_damage(id, 30)
		bv._anim_number(id, &"heal", 12)
		bv._anim_damage(id, 0)
		bv._anim_number(id, &"heal", 5)   # merges
		var nums: Array[FloatText] = bu.numbers.duplicate()
		assert_eq(nums.size(), 3, "damage, heal, blocked")
		var limit: float = bv._number_top_limit()
		var bar_top: float = bu.position.y + bu.head_y() - 8.0 * bu.depth
		for i: int in nums.size():
			var r: Rect2 = nums[i].start_rect()
			if bar_top - 20.0 > limit + r.size.y:   # bars not tucked under the top HUD
				assert_true(r.end.y < bar_top, "number above the bar")
			assert_true(r.position.y - nums[i].rise >= limit - 0.5, "stays under the top HUD bar")
			for j: int in range(i + 1, nums.size()):
				assert_false(r.intersects(nums[j].start_rect()), "numbers %d and %d don't overlap" % [i, j])
