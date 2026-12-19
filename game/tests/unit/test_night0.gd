## Night 0, the first night (GDD section 4): 3 fights against wild animals before the first day.
## Difficulty levels (GDD section 6).
extends GutTest

const TEST_PATH := "user://test_night0_run.json"


func after_each() -> void:
	RunSave.delete(TEST_PATH)


func _run(seed: int = 11, difficulty: int = RunState.NORMAL) -> RunState:
	return RunState.new(FightKit.content(), seed, &"isolde", difficulty)


func _result(won: bool, threat: int = 0) -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN if won else FightResult.Outcome.LOSS_WIPED
	r.threat_alive = threat
	return r


func _ids(wave: Array[UnitPlacement]) -> Array[String]:
	var out: Array[String] = []
	for p: UnitPlacement in wave:
		out.append(String(p.data.id))
	return out


func test_a_run_opens_on_night_0() -> void:
	var run := _run()
	assert_eq(run.night, 0)
	assert_eq(run.gold, RunState.START_GOLD, "10 gold, no castle income before night 0")
	assert_false(run.is_day(), "no day before night 0")
	assert_false(run.upgrade_keep(), "no Keep before the first day")
	assert_eq(run.night_kind(0), &"first")
	assert_eq(run.team_size_for(0), 3)
	assert_eq(run.enemy_type_for(0).id, &"wild_animals")
	assert_eq(run.modifiers_for(0).size(), 0, "no night modifiers")
	var ns := run.start_night()
	assert_eq(ns.fights(), 3)
	assert_eq(run.team_size(), 3)
	assert_null(run.last_guard, "no Barracks guard on night 0")
	assert_eq(run.last_guard_gold, 0)
	assert_eq(run.gold, RunState.START_GOLD)


func test_night_0_waves_are_the_fixed_table() -> void:
	var run := _run()
	var ns := run.start_night()
	assert_eq(_ids(ns.ghost_wave()), ["wolf", "wolf"])
	assert_false(ns.is_elite_fight())
	ns.finish_fight(_result(true))
	assert_eq(_ids(ns.ghost_wave()), ["boar", "wolf", "wolf"])
	ns.finish_fight(_result(true))
	var w: Array[UnitPlacement] = ns.ghost_wave()
	assert_eq(_ids(w), ["bear", "wolf", "wolf"])
	assert_true(ns.is_elite_fight(), "the Bear fight is the elite fight")
	assert_eq(w[0].data.threat, 2, "elite Bear")
	assert_eq(w[0].rule_x, 2)
	for p: UnitPlacement in w:
		assert_false(p.data.is_ranged(), "all melee")
		assert_true(p.hex >= 0 and not Hex.is_player_side(p.hex), "on the enemy side")
	# The real fight uses the ghost wave.
	var s: FightSetup = ns.start_fight()
	assert_eq(s.enemies.size(), 3)
	assert_eq(s.enemies[0].data.id, &"bear")
	assert_eq(s.enemy_type.move_ticks, 8, "25% faster")


func test_animals_bodies() -> void:
	var rc := RunContent.default()
	assert_eq(rc.wolf.cost, 1)
	assert_eq(rc.boar.cost, 2)
	assert_eq(rc.bear.cost, 3)
	assert_eq(rc.boar.health_pm, 1250, "Boar +25% health")
	for u: UnitData in [rc.wolf, rc.boar, rc.bear]:
		assert_true(u.is_enemy)
		assert_eq(u.role, UnitData.Role.MELEE)
		assert_eq(u.move_ticks, 8)
	# Boar health in the sim: 25% more than a plain 2-cost body.
	var s := FightSetup.new()
	s.config = FightKit.content().config
	s.player.append(UnitPlacement.new(FightKit.content().units_of_cost(1)[0], 1, Hex.index(Vector2i(3, 5))))
	s.enemies.append(UnitPlacement.new(rc.boar, 1, Hex.index(Vector2i(3, 2))))
	s.enemies.append(UnitPlacement.new(rc.melee_bodies[1], 1, Hex.index(Vector2i(4, 2))))
	var sim := CombatSim.new(s)
	var boar_hp: int = 0
	var plain_hp: int = 0
	for u: CombatUnit in sim.units:
		if u.data == rc.boar:
			boar_hp = u.max_hp
		elif u.data == rc.melee_bodies[1]:
			plain_hp = u.max_hp
	assert_eq(boar_hp, plain_hp * 1250 / 1000)


func test_night_0_gold_damage_and_counts() -> void:
	var run := _run()
	var ns := run.start_night()
	var g: int = run.gold
	assert_eq(ns.finish_fight(_result(true))["gold"], 6, "+5, +1 for a win")
	var res: Dictionary = ns.finish_fight(_result(false, 2))
	assert_eq(res["gold"], 5)
	assert_eq(res["castle_damage"], 2, "normal castle damage")
	assert_eq(run.castle_health, run.castle_max - 2)
	assert_eq(ns.gold_if_win(), 9, "the Bear fight pays the elite +3")
	ns.finish_fight(_result(true))
	assert_eq(run.fights_played, 0, "night 0 isn't one of the 50 fights")
	assert_eq(run.fights_won, 0, "and gives no Renown")
	assert_eq(run.night, 1, "the first day")
	assert_null(run.night_state)
	assert_true(run.is_day())
	assert_eq(run.ledger["castle_income"], 4, "castle income 3 + 1")
	assert_eq(run.ledger["combat"], 20)
	assert_eq(run.gold, g + 20 + 4)
	assert_eq(run.nights_survived(), 0)
	assert_eq(run.renown_earned(), 0)


func test_night_1_fight_numbers_unchanged() -> void:
	var run := _run()
	var ns := run.start_night()
	for i: int in 3:
		ns.finish_fight(_result(true))
	ns = run.start_night()
	assert_eq(run.night, 1)
	assert_eq(ns.fights(), 5)
	assert_eq(run.team_size(), 3)
	assert_ne(run.enemy_type_for(1).id, &"wild_animals")
	assert_eq(ns.finish_fight(_result(true))["gold"], 6)
	assert_eq(run.fights_played, 1, "night 1 fight 1 is fight 1 of 50")


func test_save_and_load_in_night_0() -> void:
	var run := _run(77)
	var ns := run.start_night()
	RunBot.prep(ns)
	ns.finish_fight(_result(true))
	RunBot.prep(ns)
	RunSave.save(run, TEST_PATH)
	var loaded: RunState = RunSave.load_run(FightKit.content(), TEST_PATH)
	assert_not_null(loaded)
	assert_eq(loaded.night, 0)
	assert_not_null(loaded.night_state)
	assert_eq(loaded.night_state.fight, 2)
	assert_eq(loaded.to_dict(), run.to_dict())
	assert_eq(_ids(loaded.night_state.ghost_wave()), ["boar", "wolf", "wolf"])


func test_bot_plays_night_0_into_day_1() -> void:
	var run := _run(5)
	var ns := run.start_night()
	var fights: int = 0
	while not ns.is_over():
		RunBot.prep(ns)
		assert_lte(run.on_board_count(), 3)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		ns.finish_fight(CombatSim.new(setup).run())
		fights += 1
	assert_eq(fights, 3)
	assert_eq(run.night, 1)
	assert_true(run.is_day())


func test_skip_first_night() -> void:
	var run := _run()
	run.skip_first_night()
	assert_eq(run.night, 1)
	assert_eq(run.gold, 14)
	assert_true(run.is_day())


# ---------------------------------------------------------------- difficulty

func test_story_and_levels_castle_and_enemies() -> void:
	var story := _run(3, RunState.STORY)
	assert_eq(story.castle_max, RunState.CASTLE_HEALTH + 20)
	assert_eq(story.castle_health, story.castle_max)
	assert_eq(story.enemy_health_pm(), -200)
	assert_eq(_run(3, 0).enemy_health_pm(), 0)
	assert_eq(_run(3, 1).enemy_health_pm(), 50)
	assert_eq(_run(3, 3).enemy_health_pm(), 50)
	assert_eq(_run(3, 4).enemy_health_pm(), 100)
	var five := _run(3, 5)
	assert_eq(five.castle_max, RunState.CASTLE_HEALTH - 10)
	assert_eq(five.castle_health, five.castle_max)
	assert_eq(five.enemy_health_pm(), 100)
	var ns := _run(3, 1).start_night()
	assert_eq(ns.start_fight().enemy_health_pm, 50, "into the fight")


func test_level_3_rerolls_cost_3() -> void:
	assert_eq(_run(3, 2).start_night().reroll_price(), 2)
	assert_eq(_run(3, 3).start_night().reroll_price(), 3)


func test_level_2_night_buys_rest_longer() -> void:
	var run := _run(3, 2)
	run.skip_first_night()
	run.use_castle({&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1}, 1)
	run.gold = 100
	assert_eq(run.night_buy_extra_wait(), 1)
	assert_true(run.buy_day(&"drill"))
	assert_eq(run.camp_ready_night, 1 + 1 + 1 + 1, "Drill rests 1 night, +1 on level 2")
	assert_eq(_run(3, 1).night_buy_extra_wait(), 0)


func test_level_4_hard_nights_have_3_modifiers() -> void:
	var run := _run(9, 4)
	var normal := _run(9, 0)
	for n: int in [3, 8]:
		assert_eq(run.modifiers_for(n).size(), 3, "night %d" % n)
		assert_eq(normal.modifiers_for(n).size(), 2)
		assert_eq(run.modifiers_for(n)[0].kind, NightModifierData.Kind.HURT, "a hard night opens with a Hurt")
		for m: NightModifierData in run.modifiers_for(n):
			assert_ne(m.kind, NightModifierData.Kind.HELP, "never a Help on a hard night")
	assert_eq(run.modifiers_for(2).size(), 1)


func test_level_5_has_no_final_stand() -> void:
	for lvl: int in [0, 5]:
		var run := _run(3, lvl)
		run.night = 10
		var ns := run.start_night()
		for i: int in 4:
			ns.finish_fight(_result(true))
		var res: Dictionary = ns.finish_fight(_result(false, 1))
		if lvl == 5:
			assert_false(res["final_stand"])
			assert_true(run.is_over(), "level 5: the castle falls")
		else:
			assert_true(res["final_stand"])
			assert_false(run.is_over())


func test_renown_per_level() -> void:
	var run := _run(3, 2)
	run.night = 5
	run.fights_won = 20
	# 8 x 4 nights + 20 = 52, +30% = 67
	assert_eq(run.renown_earned(), 67)
	var story := _run(3, RunState.STORY)
	story.night = 5
	story.fights_won = 20
	assert_eq(story.renown_earned(), 52, "Story gives the same Renown as Normal")


func test_difficulty_saved() -> void:
	var run := _run(3, 4)
	RunSave.save(run, TEST_PATH)
	var loaded: RunState = RunSave.load_run(FightKit.content(), TEST_PATH)
	assert_eq(loaded.difficulty, 4)
	assert_eq(loaded.modifiers_for(3).size(), 3)
