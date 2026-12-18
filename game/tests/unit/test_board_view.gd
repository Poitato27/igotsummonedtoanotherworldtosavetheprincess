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


# ---------------------------------------------------------------- R1 wave 2: board look and feel

func _owned_prep(board: Dictionary, bench: Array, ghosts: Array[UnitPlacement] = []) -> BoardView:
	var bv: BoardView = _view()
	bv.show_prep(board, bench, ghosts)
	return bv


func _bench9() -> Array:
	var b: Array = []
	b.resize(BoardGeometry.BENCH_SLOTS)
	return b


func test_back_enemy_row_bars_stay_below_the_top_hud() -> void:
	var bv: BoardView = _view()
	var c: ContentSet = FightKit.content()
	bv.show_prep(BoardDemo.sample_board(c), BoardDemo.sample_bench(c), BoardDemo.sample_enemies(c))
	var hud: float = bv.top_reserved * bv.size.y / BoardView.DESIGN_SIZE.y
	for col: int in Hex.COLS:
		var bu := BoardUnit.new()
		bu.position = BoardGeometry.hex_center(Hex.index(Vector2i(col, 0)))
		bv.units_layer.add_child(bu)
		bu.setup(null, c.unit_by_id(&"tobin"), 3, true)
		var star_top: float = bu.position.y + bu.head_y() - 8.0 * bu.depth - 2.0 * 5.5 * bu.depth - 3.0 * bu.depth
		var on_screen: float = bv.stage.position.y + star_top * bv.stage.scale.y
		assert_true(on_screen >= hud, "back row stars at %.0f are below the top bar (%.0f)" % [on_screen, hud])
	assert_true(bv.stage.position.y + BoardView.HUD_CLEAR_Y * bv.stage.scale.y >= hud - 0.5)


func test_bench_units_stand_smaller_and_lower_than_the_front_row() -> void:
	var c: ContentSet = FightKit.content()
	var bench: Array = _bench9()
	bench[3] = OwnedUnit.new(c.unit_by_id(&"isolde"), 1, 1)
	var board: Dictionary = {Hex.index(Vector2i(3, Hex.BACK_ROW)): OwnedUnit.new(c.unit_by_id(&"isolde"), 1, 1)}
	var bv: BoardView = _owned_prep(board, bench)
	var on_bench: BoardUnit = bv._prep_units["s3"]
	var on_board: BoardUnit = bv._prep_units["b%d" % Hex.index(Vector2i(3, Hex.BACK_ROW))]
	assert_true(on_bench.on_bench)
	assert_almost_eq(on_bench.size_factor(), BoardUnit.BENCH_SCALE, 0.001, "bench figures are smaller")
	assert_true(on_bench.position.y > BoardGeometry.bench_center(3).y, "and stand lower on the wall")
	var head_on_screen: float = on_bench.position.y + on_bench.head_y()
	assert_true(head_on_screen > on_board.position.y, "the bench head stays below the front row unit's feet line")
	assert_eq(bv.screen_to_bench(bv.stage.position + on_bench.position * bv.stage.scale.x + Vector2(0, -30)), 3, "still picks up from its slot")


func test_enemy_previews_are_readable() -> void:
	var c: ContentSet = FightKit.content()
	var bv: BoardView = _owned_prep({}, _bench9(), BoardDemo.sample_enemies(c))
	var g: BoardUnit = bv._prep_units["g%d" % Hex.index(Vector2i(3, 2))]
	assert_true(g.ghost)
	assert_true(g.modulate.a >= 0.85, "solid enough to count")
	var m: ShaderMaterial = g.sprite.material
	assert_true(float(m.get_shader_parameter(&"ghost")) > 0.3, "grey, cool tint")
	var oc: Color = m.get_shader_parameter(&"outline_color")
	assert_true(oc.r > 0.6 and oc.g < 0.4, "red edge")


func test_painted_units_light_with_their_normal_maps() -> void:
	var f: UnitArt.UnitFrames = UnitArt.frames_for(FightKit.content().unit_by_id(&"isolde"), false)
	assert_not_null(f.get_normal(&"front", f.idle), "normal map loaded")
	var bu := BoardUnit.new()
	add_child_autofree(bu)
	bu.setup(null, FightKit.content().unit_by_id(&"isolde"), 1, false)
	var m: ShaderMaterial = bu.sprite.material
	assert_true(bool(m.get_shader_parameter(&"has_normal")))
	assert_not_null(m.get_shader_parameter(&"normal_tex"))


func test_weapons_read_from_attack_poses() -> void:
	var c: ContentSet = FightKit.content()
	assert_eq(UnitArt.frames_for(c.unit_by_id(&"greta"), false).weapon, &"crossbow")
	assert_eq(UnitArt.frames_for(c.unit_by_id(&"wren"), false).weapon, &"bow")
	assert_eq(UnitArt.frames_for(c.unit_by_id(&"maren"), false).weapon, &"staff")
	assert_eq(UnitArt.frames_for(c.unit_by_id(&"isolde"), false).weapon, &"melee")


func _attack(id: StringName) -> BoardFx.Look:
	var d: UnitData = FightKit.content().unit_by_id(id)
	return BoardFx.look_for_attack(d, UnitArt.frames_for(d, false), false)


func _spell(id: StringName) -> BoardFx.Look:
	var d: UnitData = FightKit.content().unit_by_id(id)
	return BoardFx.look_for_spell(d, UnitArt.frames_for(d, false), false)


func test_ranged_attacks_and_spells_look_different() -> void:
	assert_eq(_attack(&"wren").shot, BoardFx.Shot.ARROW, "bow: arrow")
	assert_eq(_attack(&"greta").shot, BoardFx.Shot.BOLT, "crossbow: bolt")
	assert_eq(_attack(&"maren").shot, BoardFx.Shot.FIRE, "flame staff: fire")
	assert_eq(_attack(&"kes").shot, BoardFx.Shot.FIRE_ARROW, "Kes's bow: fire-tipped arrows")
	assert_eq(_attack(&"elodie").shot, BoardFx.Shot.HOLY, "cleric: holy light")
	assert_eq(_spell(&"kes").impact, BoardFx.Impact.FIRE, "Fire Arrow burns")
	assert_eq(_spell(&"maren").area, 1, "Fireball hits an area")
	assert_eq(_spell(&"astrid").impact, BoardFx.Impact.ICE, "Frozen Road is ice")
	assert_eq(_spell(&"isolde").impact, BoardFx.Impact.SHIELD, "Hold the Gate is a shield")
	assert_eq(_spell(&"elodie").impact, BoardFx.Impact.HOLY, "Blue Light heals")
	assert_eq(_spell(&"thalia").impact, BoardFx.Impact.NATURE, "Moss Bloom is leaves")
	assert_eq(_spell(&"greta").shot, BoardFx.Shot.BOLT, "Heavy Bolt")
	assert_eq(_spell(&"sera").impact, BoardFx.Impact.FIRE)
	assert_true(_spell(&"sera").slash, "Flame Duel is a fire slash")
	assert_eq(_spell(&"wren").shot, BoardFx.Shot.ARROW, "Ward Bolt: Wren is an archer, not a mage, so an arrow")
	# The 8 heroines' spells don't all look the same.
	var seen: Dictionary = {}
	for id: StringName in [&"isolde", &"maren", &"kes", &"wren", &"greta", &"astrid", &"sera", &"elodie"]:
		var lk: BoardFx.Look = _spell(id)
		seen["%d/%d/%s" % [lk.shot, lk.impact, lk.slash]] = true
	assert_true(seen.size() >= 7, "at least 7 different looks for 8 heroines (%d)" % seen.size())


func test_hits_spark_and_knock_back() -> void:
	var bv: BoardView = _view()
	bv.play_fight(CombatSim.new(_short_setup(5)))
	var before: int = bv.fx_layer.get_child_count()
	bv._anim_damage(0, 200, 2)   # a spell hit from unit 2
	var bu: BoardUnit = bv._fu(0)
	assert_true(bu.knock.length() > 0.0, "knocked back")
	var sparks: int = 0
	for n: Node in bv.fx_layer.get_children():
		if n is BoardFx.Spark:
			sparks += 1
	assert_eq(sparks, 1, "a spark where it hit")
	assert_true(bv.fx_layer.get_child_count() > before)
	assert_true(bv._hold > 0.0, "a big hit pauses the fight a moment")


func test_death_falls_with_dust_and_helmet() -> void:
	var bv: BoardView = _view()
	bv.play_fight(CombatSim.new(_short_setup(5)))
	var foe: int = 2   # tobin, the enemy
	bv._last_src[foe] = 0
	bv._anim_death(foe)
	var bu: BoardUnit = bv._fu(foe)
	assert_true(bu.dead)
	var kinds: Array[String] = []
	for n: Node in bv.fx_layer.get_children():
		if n is BoardFx.Dust:
			kinds.append("dust")
		elif n is BoardFx.Helmet:
			kinds.append("helmet")
	assert_has(kinds, "dust")
	assert_has(kinds, "helmet", "an enemy loses its helmet")
	await wait_seconds(0.5)
	assert_ne(bu.body.rotation, 0.0, "tips over")


func test_star_up_plays_on_the_kept_unit() -> void:
	var c: ContentSet = FightKit.content()
	var keep := OwnedUnit.new(c.unit_by_id(&"kes"), 1, 3)
	var b: Array = _bench9()
	b[0] = OwnedUnit.new(c.unit_by_id(&"kes"), 1, 3)
	b[1] = OwnedUnit.new(c.unit_by_id(&"kes"), 1, 3)
	var hex: int = Hex.index(Vector2i(3, 6))
	var bv: BoardView = _owned_prep({hex: keep}, b)
	watch_signals(bv)
	keep.star = 2
	bv.show_prep({hex: keep}, _bench9(), [] as Array[UnitPlacement])
	assert_signal_emitted_with_parameters(bv, "star_up", [keep, 2])
	var bu: BoardUnit = bv._prep_units["b%d" % hex]
	assert_true(bu.star_pop_t >= 0.0, "stars pop in")
	var merges: int = 0
	for n: Node in bv.fx_layer.get_children():
		if n is BoardFx.Merge:
			merges += 1
	assert_eq(merges, 2, "both copies fly into her")
	# A plain move after it is no star-up.
	bv.show_prep({}, [keep, null, null, null, null, null, null, null, null], [] as Array[UnitPlacement])
	assert_signal_emit_count(bv, "star_up", 1)
	assert_eq(BoardUnitHud.star_pop_scale(0.0, 1), 0.0, "the second star waits its turn")
	assert_true(BoardUnitHud.star_pop_scale(0.3, 0) > 1.0, "then pops big")
	assert_eq(BoardUnitHud.star_pop_scale(-1.0, 2), 1.0)


func test_drag_shows_the_sell_area_with_the_price() -> void:
	var c: ContentSet = FightKit.content()
	var hex: int = Hex.index(Vector2i(3, 6))
	var ou := OwnedUnit.new(c.unit_by_id(&"maren"), 1, 4)
	var bv: BoardView = _owned_prep({hex: ou}, _bench9())
	watch_signals(bv)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = bv.hex_to_screen(hex) + Vector2(0, -20)
	bv._gui_input(press)
	assert_true(bv.sell_zone.visible, "sell area shows while dragging")
	assert_signal_emitted_with_parameters(bv, "drag_started", [ou, 4])
	assert_eq(bv.sell_zone.get("price"), 4)
	assert_true(bv.sell_zone.position.y >= bv.get_board_rect().end.y, "below the board, over the shop row")
	var move := InputEventMouseMotion.new()
	move.position = bv.sell_zone.position + bv.sell_zone.size * 0.5
	bv._gui_input(move)
	assert_true(bv.sell_zone.get("armed"), "lights up over it")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = move.position
	bv._gui_input(release)
	assert_signal_emitted_with_parameters(bv, "sell_requested", [BoardView.ZONE_BOARD, hex])
	assert_false(bv.sell_zone.visible)
	assert_signal_emitted(bv, "drag_ended")


func test_pad_cursor_reaches_enemy_previews_to_read_them() -> void:
	var c: ContentSet = FightKit.content()
	var hex: int = Hex.index(Vector2i(3, 4))
	var bv: BoardView = _owned_prep({hex: OwnedUnit.new(c.unit_by_id(&"isolde"), 1, 1)}, _bench9(), BoardDemo.sample_enemies(c))
	watch_signals(bv)
	bv._cursor_on = true
	bv._cursor_zone = BoardView.ZONE_BOARD
	bv._cursor_index = hex
	bv._move_cursor(Vector2i(0, -1))
	bv._move_cursor(Vector2i(0, -1))
	bv._cursor_changed()
	assert_eq(Hex.cell(bv._cursor_index).y, 2, "up into the enemy half")
	assert_true(bv._cursor_on_foes())
	var params: Array = get_signal_parameters(bv, "unit_hovered")
	assert_true(params[0] is UnitPlacement, "the enemy preview's sheet shows")
	bv._cursor_accept()
	assert_eq(bv._held_key, "", "an enemy can't be picked up")
	# Holding your own unit, nothing drops on the enemy side.
	bv._cursor_index = hex
	bv._cursor_accept()
	assert_eq(bv._held_key, "b%d" % hex)
	bv._move_cursor(Vector2i(0, -1))
	bv._cursor_changed()
	bv._cursor_accept()
	assert_signal_not_emitted(bv, "move_requested")
	assert_eq(bv._held_key, "b%d" % hex, "still held")


# ---------------------------------------------------------------- R1 wave 3: per-unit effects, enemy art, juice, reuse

func test_each_unit_has_its_own_attack_effect() -> void:
	for id: StringName in [&"wren", &"nell", &"lira", &"dario"]:
		assert_eq(_attack(id).shot, BoardFx.Shot.ARROW, "%s shoots arrows" % id)
	assert_eq(_attack(&"kes").shot, BoardFx.Shot.FIRE_ARROW, "Kes: arrows with a fire tip")
	assert_eq(_attack(&"greta").shot, BoardFx.Shot.BOLT, "Greta: crossbow bolts")
	for id: StringName in [&"maren", &"zara", &"tilly", &"celeste"]:
		assert_eq(_attack(id).shot, BoardFx.Shot.FIRE, "%s throws fire" % id)
	var astrid: BoardFx.Look = _attack(&"astrid")
	assert_eq(astrid.shot, BoardFx.Shot.NONE, "Astrid is a melee knight")
	assert_true(astrid.slash, "her ice sword cuts")
	assert_eq(astrid.impact, BoardFx.Impact.ICE, "with frost")
	for id: StringName in [&"elodie", &"agnes", &"celeste"]:
		assert_eq(_spell(id).impact, BoardFx.Impact.HOLY, "%s heals with holy light" % id)
	assert_eq(_spell(&"thalia").impact, BoardFx.Impact.NATURE, "Thalia heals with green light")
	assert_eq(_attack(&"isolde").shot, BoardFx.Shot.NONE, "a plain melee unit just hits")
	assert_false(_attack(&"isolde").slash)


func _enemy(type_id: StringName, ranged: bool) -> UnitData:
	var rc: RunContent = RunContent.default()
	return rc.body(rc.enemy_type(type_id), ranged, 2)


func test_enemy_bodies_shoot_what_they_hold() -> void:
	var looks: Dictionary = {
		&"raiders": BoardFx.Shot.ARROW, &"ambushers": BoardFx.Shot.ARROW,
		&"brutes": BoardFx.Shot.ROCK, &"casters": BoardFx.Shot.FIRE,
	}
	for type_id: StringName in looks:
		var d: UnitData = _enemy(type_id, true)
		assert_eq(BoardFx.look_for_attack(d, UnitArt.frames_for(d, true), true).shot, looks[type_id], "%s ranged bodies" % type_id)
	var thrower: UnitData = _enemy(&"brutes", true)
	assert_eq(BoardFx.look_for_spell(thrower, UnitArt.frames_for(thrower, true), true).shot, BoardFx.Shot.ROCK, "the Hurler's spell throws a rock too")


func test_enemy_types_use_their_own_painted_sets() -> void:
	var want: Dictionary = {
		[&"raiders", false]: &"raider", [&"raiders", true]: &"raider_archer",
		[&"ambushers", false]: &"ambusher", [&"ambushers", true]: &"ambusher_archer",
		[&"brutes", false]: &"brute", [&"brutes", true]: &"brute_thrower",
		[&"casters", false]: &"caster_staff", [&"casters", true]: &"caster",
	}
	for k: Array in want:
		var d: UnitData = _enemy(k[0], k[1])
		assert_eq(d.art_id, want[k], "%s %s body art" % [k[0], "ranged" if k[1] else "melee"])
		var painted: bool = FileAccess.file_exists("res://art/units/%s/frames.json" % want[k])
		assert_eq(UnitArt.art_id(d, true), want[k] if painted else UnitArt.ENEMY_ID, "%s draws from its set, or the raider until it is painted" % want[k])
	assert_eq(UnitArt.art_id(_enemy(&"ambushers", false), true), &"ambusher", "the ambusher set is painted")
	assert_eq(UnitArt.art_id(_enemy(&"brutes", false), true), &"brute")
	assert_eq(UnitArt.art_id(_enemy(&"casters", false), true), &"caster_staff")
	var rc: RunContent = RunContent.default()
	assert_eq(rc.body(rc.brannoc_army, false, 2).art_id, &"", "boss armies have no set of their own")
	assert_eq(UnitArt.art_id(rc.body(rc.brannoc_army, false, 2), true), UnitArt.ENEMY_ID, "and draw as the raider")
	for boss: UnitData in [rc.brannoc, rc.vex, rc.malgrave]:
		var painted: bool = FileAccess.file_exists("res://art/units/%s/frames.json" % boss.id)
		assert_eq(UnitArt.art_id(boss, true), boss.id if painted else UnitArt.ENEMY_ID, "%s uses its own set when painted" % boss.id)
	assert_eq(UnitArt.art_id(rc.wolf, true), &"wolf", "the wild animals keep theirs")
	assert_eq(UnitArt.art_id(FightKit.content().unit_by_id(&"maren"), true), UnitArt.ENEMY_ID, "a heroine as an enemy (sim tests) is a raider")


func test_bosses_stand_about_one_and_a_half_times_bigger() -> void:
	var rc: RunContent = RunContent.default()
	var bu := BoardUnit.new()
	add_child_autofree(bu)
	bu.setup(null, rc.vex, 1, true)
	assert_almost_eq(bu.size_factor(), 1.4, 0.001, "bosses 1.4x")
	assert_eq(bu.scale, Vector2.ONE, "by the sprite, not the node (hand spots and bars follow)")
	var plain := BoardUnit.new()
	add_child_autofree(plain)
	plain.setup(null, _enemy(&"raiders", false), 1, true)
	assert_true(bu.head_y() < plain.head_y() * 1.3, "the boss's head is higher")


func test_shots_leave_from_the_hand() -> void:
	var c: ContentSet = FightKit.content()
	var bu := BoardUnit.new()
	add_child_autofree(bu)
	bu.position = BoardGeometry.hex_center(Hex.index(Vector2i(3, 6)))
	bu.setup(null, c.unit_by_id(&"wren"), 1, false)
	var release: StringName = bu.frames.attack[bu.frames.attack.size() - 1]
	bu.set_pose(release, 1.0)
	var hand: Vector2 = bu.frames.get_hand(bu.facing, release)
	assert_true(hand.x >= 0.0, "Wren's frames have a hand spot")
	var foot: Vector2 = bu.frames.get_foot(bu.facing, release)
	var want: Vector2 = (hand - foot) * bu.sprite.scale
	assert_almost_eq(bu.hand_point().x, want.x, 1.0, "from the hand, not the middle")
	assert_almost_eq(bu.hand_point().y, want.y, 1.0)
	bu.face(-50.0)
	assert_almost_eq(bu.hand_point().x, -want.x, 1.0, "mirrored when she faces left")


func test_a_ranged_attack_shoots_from_the_hand_spot() -> void:
	var bv: BoardView = _view()
	var p: Array[UnitPlacement] = [FightKit.place(&"wren", 3, 6, 1)]
	var e: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 2, 1)]
	bv.play_fight(CombatSim.new(FightKit.setup(p, e, 3)))
	var a: BoardUnit = bv._fu(0)
	a.set_pose(a.frames.attack[a.frames.attack.size() - 1], 1.0)
	bv._shoot(bv._fight_no, 0, 1, BoardFx.look_for_attack(a.data, a.frames, false), func() -> void: pass)
	var pr: BoardFx.Projectile
	for n: Node in bv.fx_layer.get_children():
		if n is BoardFx.Projectile:
			pr = n
	assert_not_null(pr)
	assert_eq(pr.shot, BoardFx.Shot.ARROW)
	assert_true(pr.from.distance_to(a.position + a.hand_point()) < 0.5, "starts at the hand")
	assert_true(pr.from.distance_to(a.position + a.chest()) > 2.0, "not at the chest")


func test_melee_frost_cut_lands_on_the_target() -> void:
	var bv: BoardView = _view()
	var p: Array[UnitPlacement] = [FightKit.place(&"astrid", 3, 4, 1)]
	var e: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3, 1)]
	bv.play_fight(CombatSim.new(FightKit.setup(p, e, 3)))
	bv._melee_cut(bv._fight_no, 0, 1, BoardFx.look_for_attack(bv._fu(0).data, bv._fu(0).frames, false))
	var kinds: Array[String] = []
	for n: Node in bv.fx_layer.get_children():
		if n is BoardFx.Slash:
			kinds.append("slash")
		elif n is BoardFx.Land and (n as BoardFx.Land).kind == BoardFx.Impact.ICE:
			kinds.append("frost")
	assert_has(kinds, "slash")
	assert_has(kinds, "frost")


func test_attacks_squash_and_stretch() -> void:
	var bu := BoardUnit.new()
	add_child_autofree(bu)
	bu.setup(null, FightKit.content().unit_by_id(&"isolde"), 1, false)
	bu.attack_juice(1.0, 0.4)
	# Step the tween by hand, so a slow CI machine can't skip past the wind-up between two frames.
	var tw: Tween = bu.get("_juice")
	tw.pause()
	tw.custom_step(0.15)
	assert_lt(bu.squash, -0.01, "squats on the wind up")
	assert_ne(bu.body.rotation, 0.0, "and leans")
	tw.custom_step(0.5)
	assert_almost_eq(bu.squash, 0.0, 0.001, "then settles")
	assert_almost_eq(bu.body.rotation, 0.0, 0.001)


func test_winners_cheer() -> void:
	var bv: BoardView = _view()
	var sim := CombatSim.new(_short_setup(5))
	bv.play_fight(sim)
	bv.skip_fight()
	assert_true(sim.result.won(), "the setup is a win")
	assert_true(bv._cheered)
	await wait_seconds(0.25)
	var hopping: int = 0
	for i: int in sim.units.size():
		if sim.units[i].alive and sim.units[i].side == CombatUnit.Team.PLAYER:
			if bv._fu(i).body.position.y < -1.0:
				hopping += 1
	assert_gt(hopping, 0, "the winners hop")


func test_numbers_of_neighbours_near_the_top_do_not_overlap() -> void:
	var bv: BoardView = _view()
	var p: Array[UnitPlacement] = [FightKit.place(&"isolde", 3, 6, 1)]
	var e: Array[UnitPlacement] = []
	for col: int in [2, 3, 4]:
		e.append(FightKit.place(&"tobin", col, 0, 1))
	bv.play_fight(CombatSim.new(FightKit.setup(p, e, 3)))
	for id: int in [1, 2, 3]:
		bv._anim_damage(id, 1234)
		bv._anim_number(id, &"heal", 345)
	var rects: Array[Rect2] = []
	for n: Node in bv.fx_layer.get_children():
		if n is FloatText:
			rects.append((n as FloatText).rect_now())
	assert_eq(rects.size(), 6)
	for i: int in rects.size():
		for j: int in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "numbers %d and %d don't overlap" % [i, j])


func test_prep_keeps_the_same_board_units() -> void:
	var c: ContentSet = FightKit.content()
	var a := OwnedUnit.new(c.unit_by_id(&"isolde"), 1, 1)
	var b := OwnedUnit.new(c.unit_by_id(&"maren"), 1, 2)
	var hex: int = Hex.index(Vector2i(3, 6))
	var bench: Array = _bench9()
	bench[2] = b
	var ghosts: Array[UnitPlacement] = BoardDemo.sample_enemies(c)
	var bv: BoardView = _owned_prep({hex: a}, bench, ghosts)
	var bu_a: BoardUnit = bv._prep_units["b%d" % hex]
	var bu_b: BoardUnit = bv._prep_units["s2"]
	var g_key: String = "g%d" % ghosts[0].hex
	var bu_g: BoardUnit = bv._prep_units[g_key]
	# Same again: nothing is made anew.
	bv.show_prep({hex: a}, bench, ghosts)
	assert_eq(bv._prep_units["b%d" % hex], bu_a, "the board unit is kept")
	assert_eq(bv._prep_units["s2"], bu_b, "the bench unit is kept")
	assert_eq(bv._prep_units[g_key], bu_g, "the enemy preview is kept")
	# Maren moves from the bench to the board: the same figure, now full size.
	var bench2: Array = _bench9()
	var hex2: int = Hex.index(Vector2i(4, 6))
	bv.show_prep({hex: a, hex2: b}, bench2, ghosts)
	assert_eq(bv._prep_units["b%d" % hex2], bu_b, "moved, not made again")
	assert_false(bu_b.on_bench)
	assert_eq(bu_b.position, BoardGeometry.hex_center(hex2))
	# Isolde is sold: her figure goes.
	bv.show_prep({hex2: b}, bench2, ghosts)
	assert_false(is_instance_valid(bu_a) and bu_a.is_inside_tree(), "a sold unit's figure is gone")
	assert_eq(bv.units_layer.get_child_count(), 1 + ghosts.size())


func test_a_ten_slot_bench_fits_the_wall() -> void:
	var c: ContentSet = FightKit.content()
	var bench: Array = []
	bench.resize(10)
	bench[9] = OwnedUnit.new(c.unit_by_id(&"isolde"), 1, 1)
	bench[0] = OwnedUnit.new(c.unit_by_id(&"maren"), 1, 2)
	var bv: BoardView = _owned_prep({}, bench)
	assert_eq(BoardGeometry.bench_slots, 10)
	assert_true(bv._prep_units.has("s9"), "the tenth slot shows its unit")
	assert_almost_eq(BoardGeometry.bench_center(9).x, BoardGeometry.BENCH_X1, 0.5, "the last slot ends where a 9-slot bench ends")
	assert_almost_eq(BoardGeometry.bench_center(0).x, BoardGeometry.BENCH_X0, 0.5)
	for s: int in 10:
		assert_eq(bv.screen_to_bench(bv.bench_to_screen(s)), s, "slot %d round trip" % s)
	var bu: BoardUnit = bv._prep_units["s9"]
	assert_lt(bu.size_factor(), BoardUnit.BENCH_SCALE, "figures a bit smaller on the longer bench")
	var a: BoardUnit = bv._prep_units["s0"]
	var w: float = 34.0 * bu.depth * bu.size_factor() * 2.0
	assert_lt(w, BoardGeometry.bench_step(), "the figures still fit between slots")
	assert_true(a.position.x < bu.position.x)
	# Back to nine.
	bv.show_prep({}, _bench9(), [] as Array[UnitPlacement])
	assert_eq(BoardGeometry.bench_slots, 9)
	assert_almost_eq(BoardGeometry.bench_step(), BoardGeometry.BENCH_STEP, 0.001)
