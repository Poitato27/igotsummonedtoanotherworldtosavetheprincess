## Run and night rules (GDD sections 4, 5 and 6): shop, pool, combine, gold, castle damage, waves, Keep.
extends GutTest


func _run(seed: int = 7) -> RunState:
	var r := RunState.new(FightKit.content(), seed, &"isolde")
	r.skip_first_night()
	return r


func _result(won: bool, threat: int = 0) -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN if won else FightResult.Outcome.LOSS_WIPED
	r.threat_alive = threat
	return r


func _unit(id: StringName) -> UnitData:
	return FightKit.content().unit_by_id(id)


func test_start_gold_and_first_income() -> void:
	var run := _run()
	assert_eq(run.gold, 14, "10 to start + 4 castle income")
	assert_eq(run.ledger["castle_income"], 4)
	assert_eq(run.castle_health, 60)
	assert_eq(run.team_size(), 3)
	assert_eq(run.keep_tier, 1)


func test_shop_odds_by_keep_tier() -> void:
	for tier: int in [1, 2, 3, 4]:
		var pool := ShopPool.new(FightKit.content())
		var rng := Pcg32.new(99 + tier, 2)
		var by_cost: Array[int] = [0, 0, 0, 0, 0]
		var n: int = 3000
		for i: int in n:
			var d: UnitData = pool.roll(rng, tier)
			by_cost[d.cost - 1] += 1
			pool.give(d)
		var odds: Array = ShopPool.odds(tier)
		for c: int in 5:
			var pct: float = 100.0 * by_cost[c] / n
			assert_almost_eq(pct, float(odds[c]), 3.0, "tier %d cost %d" % [tier, c + 1])
			if int(odds[c]) == 0:
				assert_eq(by_cost[c], 0, "tier %d never sells cost %d" % [tier, c + 1])


func test_pool_copies_and_empty_units_never_show() -> void:
	var pool := ShopPool.new(FightKit.content())
	var wren := _unit(&"wren")
	assert_eq(pool.count(wren), 11)
	assert_eq(pool.count(_unit(&"elodie")), 15)
	assert_eq(pool.count(_unit(&"astrid")), 9)
	for u: UnitData in FightKit.content().units_of_cost(1):
		if u != wren:
			pool.take(u, 11)
	var rng := Pcg32.new(5, 2)
	var wrens: int = 0
	for i: int in 200:
		var d: UnitData = pool.roll(rng, 1)
		if d == null:
			break
		if d.cost == 1:
			assert_eq(d, wren)
			wrens += 1
	assert_eq(wrens, 11, "only 11 copies of Wren exist")


func test_buy_takes_from_pool_and_sell_gives_everything_back() -> void:
	var run := _run()
	var ns := run.start_night()
	var d: UnitData = ns.shop[0]
	var before_pool: int = run.pool.count(d)
	var gold: int = run.gold
	assert_true(ns.buy(0))
	assert_null(ns.shop[0])
	assert_eq(run.gold, gold - d.cost)
	assert_eq(run.pool.count(d), before_pool, "a shop unit is already out of the pool")
	assert_eq(ns.on_board_count(), 1, "goes onto the board when there's room")
	var h: int = run.board.keys()[0]
	assert_true(ns.sell(NightState.Zone.BOARD, h))
	assert_eq(run.gold, gold)
	assert_eq(run.pool.count(d), before_pool + 1)


func test_three_copies_combine_and_nine_make_a_three_star() -> void:
	var run := _run()
	var ns := run.start_night()
	var tobin := _unit(&"tobin")
	run.gold = 100
	for i: int in 9:
		ns.shop[0] = tobin
		assert_true(ns.buy(0), "buy %d" % i)
	var all := run.all_units()
	var tobins: Array[OwnedUnit] = []
	for o: OwnedUnit in all:
		if o.data == tobin:
			tobins.append(o)
	assert_eq(tobins.size(), 1)
	assert_eq(tobins[0].star, 3)
	assert_eq(tobins[0].paid, 9)
	assert_eq(tobins[0].copies(), 9)


func test_finishing_copy_can_be_bought_with_full_bench_and_board() -> void:
	var run := _run()
	var ns := run.start_night()
	run.gold = 100
	var fill: Array[StringName] = [&"wren", &"nell", &"lira", &"tilly", &"hilde", &"elodie", &"kes", &"thalia", &"dario", &"magda", &"isolde"]
	for i: int in 3:
		run.board[run.free_board_hex(null)] = OwnedUnit.new(_unit(fill[i]), 1, 1)
	for i: int in 7:
		run.bench[i] = OwnedUnit.new(_unit(fill[3 + i]), 1, 1)
	var tobin := _unit(&"tobin")
	run.bench[7] = OwnedUnit.new(tobin, 1, 1)
	run.bench[8] = OwnedUnit.new(tobin, 1, 1)
	ns.shop[0] = _unit(&"maren")
	assert_false(ns.can_buy(0), "no room")
	ns.shop[1] = tobin
	assert_true(ns.buy(1), "the finishing copy is always buyable")
	assert_eq(run.bench[7].star, 2)
	assert_null(run.bench[8])
	assert_eq(run.bench[7].paid, 3)


func test_sell_a_two_star_refunds_everything() -> void:
	var run := _run()
	var ns := run.start_night()
	run.gold = 50
	var magda := _unit(&"magda")
	run.pool.take(magda, 3)
	for i: int in 3:
		ns.shop[0] = magda
		ns.buy(0)
	var h: int = run.board.keys()[0]
	assert_eq(run.board[h].star, 2)
	var g: int = run.gold
	var pool_before: int = run.pool.count(magda)
	ns.sell(NightState.Zone.BOARD, h)
	assert_eq(run.gold, g + 6)
	assert_eq(run.pool.count(magda), pool_before + 3)


func test_move_swaps_and_respects_team_size() -> void:
	var run := _run()
	var ns := run.start_night()
	for i: int in 3:
		run.board[Hex.index(Vector2i(i, 4))] = OwnedUnit.new(_unit(&"nell"), 1, 1)
	run.bench[0] = OwnedUnit.new(_unit(&"lira"), 1, 1)
	assert_false(ns.move(NightState.Zone.BENCH, 0, NightState.Zone.BOARD, Hex.index(Vector2i(5, 5))), "team is full")
	assert_false(ns.move(NightState.Zone.BENCH, 0, NightState.Zone.BOARD, Hex.index(Vector2i(5, 2))), "enemy side")
	assert_true(ns.move(NightState.Zone.BENCH, 0, NightState.Zone.BOARD, Hex.index(Vector2i(0, 4))), "swap")
	assert_eq(run.bench[0].data.id, &"nell")
	assert_eq(run.board[Hex.index(Vector2i(0, 4))].data.id, &"lira")
	assert_true(ns.move(NightState.Zone.BOARD, Hex.index(Vector2i(0, 4)), NightState.Zone.BOARD, Hex.index(Vector2i(3, 7))))
	assert_eq(ns.on_board_count(), 3)


func test_reroll_costs_two_and_lock_keeps_the_shop() -> void:
	var run := _run()
	var ns := run.start_night()
	var g: int = run.gold
	assert_true(ns.reroll())
	assert_eq(run.gold, g - 2)
	var kept: Array[UnitData] = ns.shop.duplicate()
	ns.toggle_lock()
	ns.finish_fight(_result(true))
	assert_eq(ns.shop, kept, "locked shop stays")
	assert_false(ns.locked)
	ns.finish_fight(_result(true))
	assert_ne(ns.shop, kept, "free new shop before every fight")


func test_gold_per_fight() -> void:
	var run := _run(11)
	var ns := run.start_night()
	var g: int = run.gold
	assert_eq(ns.finish_fight(_result(true))["gold"], 6)
	assert_eq(ns.finish_fight(_result(false, 2))["gold"], 5)
	assert_eq(run.gold, g + 11)
	ns.fight = 5
	assert_true(ns.is_elite_fight())
	assert_eq(ns.gold_if_win(), 9, "elite win +3")
	run.night = 5
	assert_true(ns.is_boss_fight())
	assert_eq(ns.gold_if_win(), 14, "boss win +8")


func test_payday_adds_two_per_win() -> void:
	for seed: int in 300:
		var run := _run(seed)
		for n: int in range(2, 10):
			if run.has_modifier(n, &"payday"):
				run.night = n
				var ns := NightState.new(run)
				assert_eq(ns.gold_if_win(), 8)
				return
	fail_test("no Payday night in 300 seeds")


func test_castle_damage() -> void:
	var run := _run()
	var ns := run.start_night()
	var r := ns.finish_fight(_result(false, 3))
	assert_eq(r["castle_damage"], 3)
	assert_eq(run.castle_health, 57)
	r = ns.finish_fight(_result(false, 0))
	assert_eq(r["castle_damage"], 1, "at least 1")
	run.night = 6
	assert_eq(ns.castle_damage_for(3), 4, "+1 from night 6")
	assert_ne(String(r["why"]), "")


func test_budget_table() -> void:
	assert_eq(WaveBuilder.budget(1, 1, &"calm"), 5)
	assert_eq(WaveBuilder.budget(3, 1, &"hard"), 22)
	assert_eq(WaveBuilder.budget(4, 5, &"normal"), 41, "elite x1.15")
	assert_eq(WaveBuilder.budget(10, 5, &"final"), 105, "boss x1.25")


func test_waves_stay_in_budget_and_rows() -> void:
	for seed: int in [1, 2, 3, 40, 77]:
		var run := _run(seed)
		for n: int in range(1, 11):
			var extra: int = run.modifier_effect(n, NightModifierData.Effect.EXTRA_ENEMIES)
			for f: int in range(1, 6):
				var boss: UnitData = run.boss_for(n) if f == 5 else null
				var w := WaveBuilder.build(run.rc, seed, n, f, run.night_kind(n), run.team_size_for(n), run.enemy_type_for(n), extra, boss)
				var again := WaveBuilder.build(run.rc, seed, n, f, run.night_kind(n), run.team_size_for(n), run.enemy_type_for(n), extra, boss)
				assert_eq(w.size(), again.size(), "same seed, same wave")
				assert_lte(w.size(), run.team_size_for(n) + 2 + extra, "night %d fight %d count" % [n, f])
				var spent: int = 0
				var hexes: Dictionary = {}
				var elites: int = 0
				for p: UnitPlacement in w:
					assert_false(hexes.has(p.hex), "one unit per hex")
					hexes[p.hex] = true
					assert_false(Hex.is_player_side(p.hex))
					var row: int = Hex.cell(p.hex).y
					if p.data.is_ranged():
						assert_true(row <= 1, "ranged in the back two rows")
					else:
						assert_true(row >= 2, "melee in the front two rows")
					if p.rule_x == 2:
						elites += 1
						continue
					if p.data == boss:
						continue
					spent += WaveBuilder.value(p.data.cost, p.star)
				assert_lte(spent, WaveBuilder.budget(n, f, run.night_kind(n)), "night %d fight %d budget" % [n, f])
				assert_gt(w.size(), 0)
				if f == 5 and boss == null:
					assert_eq(elites, 1, "one elite in the 5th fight")


func test_keep_upgrade() -> void:
	var run := _run()
	run.gold = 200
	assert_eq(run.keep_price(), 15)
	assert_true(run.upgrade_keep())
	assert_eq(run.keep_tier, 2)
	assert_eq(run.keep_price(), 25)
	assert_true(run.buy_day(&"upgrade_keep"))
	assert_eq(run.keep_price(), 40)
	assert_true(run.upgrade_keep())
	assert_eq(run.keep_tier, 4)
	assert_eq(run.keep_price(), 0)
	assert_false(run.upgrade_keep())
	assert_eq(run.gold, 200 - 80)
	run.start_night()
	run.keep_tier = 2
	assert_false(run.upgrade_keep(), "never during a night")


func test_day_buys() -> void:
	var run := _run()
	run.gold = 100
	var ids: Array[StringName] = []
	for b: DayBuy in run.ready_to_buy():
		ids.append(b.id)
		assert_ne(b.display_name, "")
		assert_ne(b.effect_text, "")
	assert_has(ids, &"upgrade_keep")
	assert_has(ids, &"interest")
	assert_has(ids, &"drill")
	assert_true(run.buy_day(&"interest"))
	assert_false(run.buy_day(&"interest"), "once a run")
	assert_true(run.buy_day(&"drill"))
	assert_false(run.buy_day(&"drill"))
	run.castle_health = 50
	assert_false(run.buy_day(&"repair"), "no Walls yet")
	run.use_castle({&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1, &"walls": 1}, 1)
	run.castle_health = 50
	assert_true(run.buy_day(&"repair"))
	assert_eq(run.castle_health, 55)
	assert_eq(run.repair_price(), 8)
	var g: int = run.gold
	var ns := run.start_night()
	assert_eq(ns.interest_gold, 3)
	assert_true(run.gold >= g + 3)
	var s := ns.start_fight()
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(&"nell"), 1, 1)
	s = ns.start_fight()
	assert_eq(s.player[0].bonus(Stat.Kind.ATTACK), RunState.DRILL_ATTACK_PM, "Drill")


func test_night_modifiers_and_kinds() -> void:
	for seed: int in 200:
		var run := _run(seed)
		assert_eq(run.modifiers_for(1).size(), 0)
		assert_eq(run.modifiers_for(5).size(), 0)
		assert_eq(run.modifiers_for(10).size(), 0)
		var heavy: int = 0
		for n: int in [3, 8]:
			# A hard night is one Hurt and one Twist, never two Hurts.
			var mods := run.modifiers_for(n)
			assert_eq(mods.size(), 2)
			assert_eq(mods[0].kind, NightModifierData.Kind.HURT, "seed %d night %d opens with a Hurt" % [seed, n])
			assert_eq(mods[1].kind, NightModifierData.Kind.TWIST, "seed %d night %d has a Twist" % [seed, n])
			assert_ne(mods[0].effect, mods[1].effect)
			heavy += 1 if mods[0].heavy else 0
		assert_eq(heavy, 1, "the one heavy Hurt (Siege ladders) opens one hard night, the other gets a mild Hurt")
		for n: int in [2, 4, 6, 7, 9]:
			assert_eq(run.modifiers_for(n).size(), 1)
			assert_false(run.modifiers_for(n)[0].heavy, "heavy Hurts only come on hard nights")
		_assert_no_repeats(run, seed)
		assert_not_null(run.enemy_type_for(1))
		assert_true(run.boss_for(5) == run.rc.brannoc or run.boss_for(5) == run.rc.vex)
	assert_eq(_run().night_kind(3), &"hard")
	assert_eq(_run().night_kind(10), &"final")


func _assert_no_repeats(run: RunState, seed: int) -> void:
	var seen: Dictionary = {}
	for n: int in range(1, 11):
		for m: NightModifierData in run.modifiers_for(n):
			assert_false(seen.has(m.id), "seed %d: %s comes twice (night %d)" % [seed, m.id, n])
			seen[m.id] = true


func test_no_modifier_twice_on_difficulty_4_either() -> void:
	# Difficulty 4 adds a third modifier to each hard night: 11 of the 11 modifiers get used, still none twice.
	for seed: int in 100:
		var run := RunState.new(FightKit.content(), seed, &"isolde", 4)
		run.skip_first_night()
		for n: int in [3, 8]:
			assert_eq(run.modifiers_for(n).size(), 3)
		for n: int in [2, 4, 6, 7, 9]:
			assert_eq(run.modifiers_for(n).size(), 1, "the pool never runs dry")
		_assert_no_repeats(run, seed)


func test_new_twists_roll_on_normal_and_hard_nights() -> void:
	var where: Dictionary = {}
	for seed: int in 300:
		var run := _run(seed)
		for n: int in range(2, 10):
			for m: NightModifierData in run.modifiers_for(n):
				where[String(m.id) + ":" + String(run.night_kind(n))] = true
	for id: String in ["mud", "short_night", "horde"]:
		assert_true(where.has(id + ":normal"), "%s rolls on a normal night" % id)
		assert_true(where.has(id + ":hard"), "%s rolls on a hard night" % id)


func _night_with(id: StringName) -> NightState:
	for seed: int in 300:
		var run := _run(seed)
		for n: int in range(2, 10):
			if run.has_modifier(n, id):
				run.night = n
				return NightState.new(run)
	return null


func test_mud_slows_every_step() -> void:
	var ns := _night_with(&"mud")
	assert_not_null(ns)
	ns.run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(&"nell"), 1, 1)
	var s := ns.start_fight()
	assert_eq(s.move_ticks_pm, 1400)
	var sim := CombatSim.new(s)
	for u: CombatUnit in sim.units:
		var base: int = u.data.move_ticks if u.data.move_ticks > 0 else s.config.move_ticks
		if u.side == CombatUnit.Team.ENEMY and s.enemy_type != null and s.enemy_type.move_ticks > 0:
			base = s.enemy_type.move_ticks
		assert_eq(u.move_ticks, FixedMath.apply_pm_round(base, 1400), "both sides move 40% slower")
	var plain := FightKit.setup([FightKit.place(&"nell", 3, 4)], [])
	assert_eq(CombatSim.new(plain).units[0].move_ticks, plain.config.move_ticks, "no Mud, no change")


func test_short_night_brings_the_final_rush_to_15_seconds() -> void:
	var ns := _night_with(&"short_night")
	assert_not_null(ns)
	ns.run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(&"nell"), 1, 1)
	var s := ns.start_fight()
	assert_eq(s.final_rush_sooner_ticks, 10 * s.config.ticks_per_second)
	var sim := CombatSim.new(s)
	sim.tick = 15 * s.config.ticks_per_second - 1
	assert_eq(sim._damage_now(100), 100, "not yet")
	sim.tick = 15 * s.config.ticks_per_second
	assert_eq(sim._damage_now(100), 150, "the Final rush from 15 s")
	var plain := CombatSim.new(FightKit.setup([FightKit.place(&"nell", 3, 4)], []))
	plain.tick = 15 * s.config.ticks_per_second
	assert_eq(plain._damage_now(100), 100, "a plain night waits for 25 s")


func test_horde_brings_more_enemies_with_the_same_budget() -> void:
	var more: int = 0
	for seed: int in [1, 2, 3, 40, 77]:
		var run := _run(seed)
		for n: int in [4, 6, 7, 9]:
			for f: int in range(1, 6):
				var et := run.enemy_type_for(n)
				var plain := WaveBuilder.build(run.rc, seed, n, f, &"normal", run.team_size_for(n), et, 0, null)
				var horde := WaveBuilder.build(run.rc, seed, n, f, &"normal", run.team_size_for(n), et, 4, null)
				assert_gte(horde.size(), plain.size())
				assert_lte(horde.size(), plain.size() + 4)
				var stars_plain: int = 0
				var stars_horde: int = 0
				var spent: int = 0
				for p: UnitPlacement in plain:
					stars_plain += p.star
				for p: UnitPlacement in horde:
					stars_horde += p.star
					if p.rule_x != 2:
						spent += WaveBuilder.value(p.data.cost, p.star)
				assert_lte(spent, WaveBuilder.budget(n, f, &"normal"), "same budget")
				# Fewer stars each: the average star never goes up.
				assert_lte(stars_horde * plain.size(), stars_plain * horde.size(), "night %d fight %d stars" % [n, f])
				if horde.size() > plain.size():
					more += 1
	assert_gt(more, 10, "a Horde night usually brings more enemies")
	var ns := _night_with(&"horde")
	assert_eq(ns.run.modifier_effect(ns.run.night, NightModifierData.Effect.EXTRA_ENEMIES), 4)


func test_ghost_wave_is_the_real_fight() -> void:
	var run := _run(3)
	var ns := run.start_night()
	var ghosts := ns.ghost_wave()
	var s := ns.start_fight()
	assert_eq(s.enemies.size(), ghosts.size())
	for i: int in ghosts.size():
		assert_eq(s.enemies[i].data, ghosts[i].data)
		assert_eq(s.enemies[i].hex, ghosts[i].hex)
		assert_eq(s.enemies[i].star, ghosts[i].star)
	assert_true(s.record_events)
	assert_gt(ns.at_stake(), 0)


func test_night_ends_after_five_fights_and_dawn_pays() -> void:
	var run := _run(4)
	var ns := run.start_night()
	for i: int in 5:
		assert_false(ns.is_over())
		ns.finish_fight(_result(true))
	assert_true(ns.is_over())
	assert_eq(run.night, 2)
	assert_null(run.night_state)
	assert_eq(run.ledger["castle_income"], 5)
	assert_eq(run.ledger["combat"], 6 * 4 + 9)


func test_final_stand() -> void:
	var run := _run(4)
	run.night = 10
	var ns := run.start_night()
	ns.fight = 5
	var r := ns.finish_fight(_result(false, 4))
	assert_true(r["final_stand"])
	assert_false(run.is_over())
	assert_false(ns.is_over())
	assert_eq(ns.fight, 5)
	r = ns.finish_fight(_result(true))
	assert_true(run.is_over())
	assert_true(run.won())


func test_castle_falls() -> void:
	var run := _run(4)
	run.castle_health = 2
	var ns := run.start_night()
	ns.finish_fight(_result(false, 5))
	assert_true(run.is_over())
	assert_false(run.won())
	assert_true(ns.is_over())


func test_bot_plays_20_runs() -> void:
	var wins: int = 0
	var fights_won: int = 0
	var n: int = 20
	for i: int in n:
		var r: Dictionary = RunBot.play_run(FightKit.content(), 5000 + i)
		assert_true(r["over"], "run %d finished" % i)
		if r["won"]:
			wins += 1
		fights_won += int(r["fights_won"])
	gut.p("BOT: won %d of %d runs (%d%%), %.1f fights won per run" % [wins, n, 100 * wins / n, float(fights_won) / n])
	assert_gt(wins + 1, 0)


func test_renown() -> void:
	var run := _run(4)
	var ns := run.start_night()
	for i: int in 5:
		ns.finish_fight(_result(i < 3))
	assert_eq(run.nights_survived(), 1)
	assert_eq(run.renown_earned(), 8 + 3)


## Every copy is in the pool, owned, or showing in the shop.
func _copies_total(run: RunState) -> int:
	var t: int = 0
	for id: StringName in run.pool.left:
		t += run.pool.left[id]
	for o: OwnedUnit in run.all_units():
		t += o.copies()
	if run.night_state != null:
		for d: UnitData in run.night_state.shop:
			if d != null:
				t += 1
	return t


func test_shop_cards_go_back_to_the_pool_when_a_night_ends() -> void:
	var run := RunState.new(FightKit.content(), 13, &"isolde")
	var start: int = _copies_total(run)
	var ns := run.start_night()   # night 0
	assert_eq(_copies_total(run), start)
	run.gold = 50
	ns.buy(0)
	for i: int in 3:
		ns.finish_fight(_result(true))
	assert_eq(run.night, 1, "night 0 is over")
	assert_eq(_copies_total(run), start, "night 0's shop went back to the pool")
	ns = run.start_night()
	ns.toggle_lock()
	for i: int in 5:
		ns.finish_fight(_result(true))
	assert_eq(run.night, 2)
	assert_eq(_copies_total(run), start, "a locked shop goes back too")
	ns = run.start_night()
	run.castle_health = 1
	ns.finish_fight(_result(false, 5))
	assert_true(run.is_over())
	assert_eq(_copies_total(run), start, "and at the end of the run")
