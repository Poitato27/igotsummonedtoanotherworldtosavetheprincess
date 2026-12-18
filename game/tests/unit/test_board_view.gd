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
