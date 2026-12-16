## GDD §3: enemy budget table (D9), wave rules and castle damage (D8).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _cfg() -> EconomyConfig:
	return K.content().config


func test_budget_table_matches_gdd() -> void:
	var c: EconomyConfig = _cfg()
	var N := WaveGenerator.FightKind.NORMAL
	# M2b (D9 sim): Budget(N, f) = 8f - 4 + 6(N - 1)f, elite x1, boss x1.5.
	# Night 1: 4 / 20 (f3) / 36 (f5) / 44 (elite)
	assert_eq(WaveGenerator.table_budget(c, 1, 1, N), 4)
	assert_eq(WaveGenerator.table_budget(c, 1, 3, N), 20)
	assert_eq(WaveGenerator.table_budget(c, 1, 5, N), 36)
	assert_eq(WaveGenerator.table_budget(c, 1, 6, WaveGenerator.FightKind.ELITE), 44)
	# Night 2: 10 / 52 (f4) / 80 (f6) / 141 (boss)
	assert_eq(WaveGenerator.table_budget(c, 2, 1, N), 10)
	assert_eq(WaveGenerator.table_budget(c, 2, 4, N), 52)
	assert_eq(WaveGenerator.table_budget(c, 2, 6, N), 80)
	assert_eq(WaveGenerator.table_budget(c, 2, 7, WaveGenerator.FightKind.BOSS), 141)
	# Night 3: 16 / 76 / 116 / 136 (elite)
	assert_eq(WaveGenerator.table_budget(c, 3, 1, N), 16)
	assert_eq(WaveGenerator.table_budget(c, 3, 4, N), 76)
	assert_eq(WaveGenerator.table_budget(c, 3, 6, N), 116)
	assert_eq(WaveGenerator.table_budget(c, 3, 7, WaveGenerator.FightKind.ELITE), 136)
	# Night 4: 22 / 100 / 178 (f7) / 306 (boss)
	assert_eq(WaveGenerator.table_budget(c, 4, 1, N), 22)
	assert_eq(WaveGenerator.table_budget(c, 4, 4, N), 100)
	assert_eq(WaveGenerator.table_budget(c, 4, 7, N), 178)
	assert_eq(WaveGenerator.table_budget(c, 4, 8, WaveGenerator.FightKind.BOSS), 306)


func test_budget_order_adds_partner_then_multiplies() -> void:
	var c: EconomyConfig = _cfg().duplicate()
	c.budget_pm_by_night = PackedInt32Array([1000, 1000, 1000, 1000])
	c.bounty_budget_pm = 1250   # this test checks the order, not the live Bounty number
	var inp := WaveGenerator.BudgetInputs.new()
	assert_eq(WaveGenerator.final_budget(c, 1, 1, WaveGenerator.FightKind.NORMAL, inp), 4)
	inp.partner_star = 2
	inp.bounty = true
	# (4 + 9) x 1.25 = 16.25 -> 16
	assert_eq(WaveGenerator.final_budget(c, 1, 1, WaveGenerator.FightKind.NORMAL, inp), 16)
	# The night tune changes the table number before the add-ons: 4 x 0.6 = 2.4 -> 2, + 9 = 11, x 1.25 = 13.75 -> 14.
	c.budget_pm_by_night = PackedInt32Array([600, 1000, 1000, 1000])
	assert_eq(WaveGenerator.final_budget(c, 1, 1, WaveGenerator.FightKind.NORMAL, inp), 14)


func test_planned_level_and_max_enemies() -> void:
	var c: EconomyConfig = _cfg()
	assert_eq(c.planned_level(1, 1), 3)
	assert_eq(c.planned_level(1, 3), 4)
	assert_eq(c.planned_level(2, 1), 4)
	assert_eq(c.planned_level(4, 8), 8)
	assert_eq(c.max_enemies(1, 1), 5)


func test_waves_are_legal_and_repeatable() -> void:
	var cs: ContentSet = K.content()
	for night: int in range(1, 5):
		for f: int in range(1, cs.config.fights_in_night(night)):
			for seed_v: int in [1, 99, 123456]:
				var w: Array[UnitPlacement] = WaveGenerator.generate(cs, night, f, seed_v)
				var budget: int = WaveGenerator.final_budget(cs.config, night, f, WaveGenerator.FightKind.NORMAL, WaveGenerator.BudgetInputs.new())
				assert_lte(WaveGenerator.wave_value(w), budget)
				assert_lte(w.size(), cs.config.max_enemies(night, f))
				assert_gt(w.size(), 0)
				var hexes: Dictionary[int, bool] = {}
				for p: UnitPlacement in w:
					assert_false(Hex.is_player_side(p.hex), "enemies start on their side")
					assert_false(hexes.has(p.hex), "one enemy per hex")
					hexes[p.hex] = true
				var again: Array[UnitPlacement] = WaveGenerator.generate(cs, night, f, seed_v)
				for i: int in w.size():
					assert_eq(again[i].hex, w[i].hex)
					assert_eq(again[i].star, w[i].star)
					assert_eq(again[i].data, w[i].data)


func test_castle_damage() -> void:
	assert_eq(CastleState.loss_damage(1, 3, false), 4, "night 1, 3 normal enemies alive")
	assert_eq(CastleState.loss_damage(3, 4, false), 7, "night 3, 4 alive")
	assert_eq(CastleState.loss_damage(4, 7, true), 15, "night 4 boss lost: boss (4) + 3 normal")
	assert_eq(CastleState.loss_damage(1, 0, false), 1)


func test_after_fight_takes_castle_damage_only_on_a_loss() -> void:
	var cs := CastleState.new(_cfg())
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.LOSS_WIPED
	r.threat_alive = 3
	assert_eq(cs.after_fight(r, 2, false), 5)
	assert_eq(cs.castle_health, 35)
	r.outcome = FightResult.Outcome.WIN
	assert_eq(cs.after_fight(r, 2, false), 0)
	assert_eq(cs.castle_health, 35)


func test_night_runner_plays_a_night() -> void:
	var cs: ContentSet = K.content()
	var nr := NightRunner.new(cs, 1, 7, cs.enemy_types[0])
	assert_eq(nr.normal_fights(), 5)
	var rng := Pcg32.new(3, 3)
	while not nr.is_night_over():
		var board: Array[UnitPlacement] = SimBoards.random_board(cs, nr.level(), rng)
		nr.finish_fight(CombatSim.new(nr.make_setup(board, false)).run())
	assert_true(nr.fight > nr.normal_fights() or nr.castle.is_fallen())
	assert_eq(nr.log_lines.size(), nr.fight - 1)
