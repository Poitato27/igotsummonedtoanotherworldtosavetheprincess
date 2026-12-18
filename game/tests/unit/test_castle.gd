## The castle (GDD section 6): buildings, their day buys (waits, Camp orders, run-buy prices, the power-buy
## surcharge), what the buys do to fights and shops, Renown for buildings and castle levels, and the screen.
extends GutTest

const ALL: Array[StringName] = [&"keep", &"barracks", &"bank", &"training_field", &"walls", &"great_hall",
		&"kitchens", &"armory", &"watchtower", &"chapel", &"war_room", &"gatehouse"]


func _profile() -> Profile:
	var p := Profile.new()
	p.path = "user://test_castle_profile.json"
	return p


## A run with every building at `level` and castle level 3.
func _run(level: int = 3, seed: int = 11) -> RunState:
	var run := RunState.new(FightKit.content(), seed, &"isolde")
	run.skip_first_night()
	var levels: Dictionary = {}
	for id: StringName in ALL:
		levels[id] = mini(level, Castle.by_id(id).max_level())
	run.use_castle(levels, 3)
	run.gold = 500
	return run


func _line(run: RunState, id: StringName) -> DayBuy:
	for b: DayBuy in run.ready_to_buy():
		if b.id == id:
			return b
	return null


func _next_day(run: RunState) -> void:
	run._end_night()


func _unit(cost: int, i: int = 0) -> UnitData:
	return FightKit.content().units_of_cost(cost)[i]


func test_every_building_has_data() -> void:
	assert_eq(Castle.all().size(), 12)
	var build: Dictionary = {&"walls": 20, &"great_hall": 20, &"kitchens": 30, &"armory": 30, &"watchtower": 30,
			&"chapel": 30, &"war_room": 50, &"gatehouse": 40}
	var needs: Dictionary = {&"kitchens": 2, &"armory": 2, &"watchtower": 2, &"chapel": 2, &"war_room": 3, &"gatehouse": 3}
	for b: BuildingData in Castle.all():
		assert_ne(b.display_name, "")
		assert_ne(b.about, "")
		assert_eq(b.level_texts.size(), b.max_level(), "%s: a line per level" % b.id)
		assert_eq(b.castle_level_needed, int(needs.get(b.id, 1)), String(b.id))
		if build.has(b.id):
			assert_eq(b.costs[0], build[b.id], "%s build cost" % b.id)
			assert_false(b.free)
		else:
			assert_true(b.free, "%s is free" % b.id)
		for bd: BuyData in b.buys:
			assert_ne(bd.display_name, "")
			assert_ne(bd.text_at(1), "")
			assert_false(bd.text_at(3).contains("{v}"))
	assert_eq(Castle.by_id(&"great_hall").costs, PackedInt32Array([20, 30, 70]))
	assert_eq(Castle.by_id(&"gatehouse").costs, PackedInt32Array([40, 70, 150]))
	assert_eq(Castle.by_id(&"war_room").costs, PackedInt32Array([50, 90, 180]))


func test_only_built_buildings_sell() -> void:
	var run := RunState.new(FightKit.content(), 3, &"isolde")
	run.skip_first_night()
	run.gold = 200
	var ids: Array[StringName] = []
	for b: DayBuy in run.ready_to_buy():
		ids.append(b.building)
	for id: StringName in [&"walls", &"kitchens", &"armory", &"chapel", &"war_room", &"gatehouse", &"watchtower", &"great_hall"]:
		assert_does_not_have(ids, id, "%s isn't built" % id)
	assert_false(run.buy_day(&"feast"))
	var p := _profile()
	p.buildings = {&"keep": 1, &"kitchens": 1}
	run.use_castle(Castle.levels(p), 2)
	assert_eq(run.building_level(&"barracks"), 1, "free buildings are always there")
	assert_not_null(_line(run, &"feast"))
	assert_null(_line(run, &"train_recruit"), "needs Training Field level 2")
	assert_true(run.buy_day(&"feast"))


func test_walls_add_health_and_fix_at_dawn() -> void:
	var run := _run(2)
	assert_eq(run.castle_max, 70, "60 + 5 per Walls level")
	assert_eq(run.castle_health, 70)
	run.castle_health = 50
	_next_day(run)
	assert_eq(run.castle_health, 52, "level 2 fixes 2 every dawn")


func test_night_buys_wait() -> void:
	for id: StringName in [&"boiling_oil", &"holy_water", &"battle_plan", &"open_gate", &"trader", &"archers_shot", &"loan"]:
		var run := _run()
		var bd: BuyData = CastleBuys._data(id)
		assert_true(run.buy_day(id), "%s night 1" % id)
		assert_false(run.buy_day(id), "%s: once tonight" % id)
		assert_eq(_line(run, id).why_not, "Bought for tonight")
		var wait: int = CastleBuys.wait_for(run, bd)
		for w: int in wait:
			_next_day(run)
			assert_false(_line(run, id).can_buy, "%s rests night %d" % [id, run.night])
			assert_string_starts_with(_line(run, id).why_not, "Ready in")
		_next_day(run)
		assert_true(run.buy_day(id), "%s ready again after %d nights" % [id, wait])


func test_one_camp_order_a_night() -> void:
	var run := _run()
	assert_true(run.buy_day(&"drill"))
	for id: StringName in [&"feast", &"shield_wall"]:
		assert_false(run.buy_day(id), "%s: one Camp order a night" % id)
	_next_day(run)
	for id: StringName in [&"drill", &"feast", &"shield_wall"]:
		assert_eq(_line(run, id).why_not, "Ready in 1 night")
	_next_day(run)
	assert_true(run.buy_day(&"shield_wall"))
	assert_false(run.buy_day(&"feast"))


func test_power_buy_surcharge() -> void:
	var run := _run()
	run.castle_health = 10
	var paid: Array[int] = []
	for id: StringName in [&"drill", &"boiling_oil", &"holy_water", &"interest", &"repair", &"battle_plan"]:
		var price: int = _line(run, id).price
		var before: int = run.gold
		assert_true(run.buy_day(id), String(id))
		assert_eq(before - run.gold, price, "%s costs what its tag says" % id)
		paid.append(price)
	assert_eq(paid, [8, 10, 8 + 5, 10, 6, 15 + 10], "3rd +5, 4th +10; Interest and Repair are not power buys")
	# Not power buys (GDD section 6): no surcharge, and they don't count.
	for id: StringName in [&"repair", &"savings", &"interest", &"muster", &"hire", &"open_gate", &"trader", &"archers_shot", &"loan", &"upgrade_keep", &"dinner"]:
		assert_false(CastleBuys._data(id).power, "%s is not a power buy" % id)
	for id: StringName in [&"drill", &"feast", &"shield_wall", &"boiling_oil", &"holy_water", &"battle_plan", &"champion", &"banner", &"blessing", &"train_recruit"]:
		assert_true(CastleBuys._data(id).power, "%s is a power buy" % id)
	# One-off buys have no icon kind of their own.
	for id: StringName in [&"hire", &"train_recruit", &"repair", &"dinner"]:
		assert_eq(CastleBuys._data(id).kind, &"now", "%s is a one-off buy" % id)
	assert_eq(_line(run, &"trader").price, 4)
	assert_eq(_line(run, &"archers_shot").price, 4)
	assert_eq(_line(run, &"loan").price, 0)
	assert_eq(run.keep_price(), _line(run, &"upgrade_keep").price)
	assert_true(run.buy_day(&"trader"))
	assert_eq(run.power_today, 4)
	_next_day(run)
	assert_eq(run.power_today, 0, "a new day starts the count again")
	assert_eq(_line(run, &"savings").price, 10)


func test_run_buy_prices_grow() -> void:
	var run := _run(1)
	assert_eq(_line(run, &"savings").price, 10)
	assert_true(run.buy_day(&"savings"))
	assert_null(_line(run, &"savings"), "Bank level 1: once a run")
	run = _run(3)
	var prices: Array[int] = []
	for i: int in 3:
		prices.append(_line(run, &"savings").price)
		assert_true(run.buy_day(&"savings"))
		_next_day(run)
	assert_eq(prices, [10, 15, 20])
	assert_null(_line(run, &"savings"), "Bank level 3: 3 times")
	var trait_id: StringName = FightKit.content().traits[0].id
	prices.clear()
	for i: int in 3:
		prices.append(_line(run, &"muster").price)
		assert_true(run.buy_day(&"muster", trait_id))
		_next_day(run)
	assert_eq(prices, [8, 12, 16])
	assert_null(_line(run, &"muster"), "3 times a run")
	assert_eq(run.pool.muster[trait_id], 3)
	assert_false(run.buy_day(&"muster", trait_id))
	assert_true(run.buy_day(&"banner", trait_id))
	_next_day(run)
	assert_eq(_line(run, &"banner").price, 30)
	run.castle_health = 1
	var r: Array[int] = []
	for i: int in 3:
		r.append(run.repair_price())
		assert_true(run.buy_day(&"repair"))
		_next_day(run)
	assert_eq(r, [6, 8, 10])


func test_hire_and_train_recruit() -> void:
	var run := _run()
	var offer: Array[UnitData] = CastleBuys.hire_offer(run)
	assert_eq(offer.size(), 4, "castle level 3: Hire shows 4")
	var u: UnitData = offer[0]
	var before: int = run.gold
	assert_false(run.buy_day(&"hire"), "Hire needs a pick")
	assert_true(run.buy_day(&"hire", u))
	assert_eq(before - run.gold, u.cost + 4)
	assert_eq(run.bench[0].data, u)
	assert_false(run.buy_day(&"hire", CastleBuys.hire_offer(run)[0]), "once a night")
	_next_day(run)
	var o: UnitData = CastleBuys.hire_offer(run)[0]
	assert_eq(o, u, "one is always a copy of a unit you own")
	before = run.gold
	assert_true(run.buy_day(&"hire", o))
	assert_eq(before - run.gold, o.cost + 6, "each hire costs 2 more")
	_next_day(run)
	var one := OwnedUnit.new(_unit(2, 1), 1, 2)
	run.bench[5] = one
	var opts: Array[Dictionary] = CastleBuys.options(run, &"train_recruit")
	assert_gt(opts.size(), 0)
	before = run.gold
	assert_true(run.buy_day(&"train_recruit", one))
	assert_eq(one.star, 2)
	assert_eq(before - run.gold, 4 * 2 + 6)


func test_buys_change_the_fight() -> void:
	var run := _run(2)
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(1), 1, 1)
	run.board[Hex.index(Vector2i(3, 6))] = OwnedUnit.new(_unit(1, 1), 1, 1)
	assert_true(run.buy_day(&"feast"))
	assert_true(run.buy_day(&"boiling_oil"))
	assert_true(run.buy_day(&"holy_water"))
	assert_true(run.buy_day(&"battle_plan"))
	assert_eq(run.team_size(), run.team_size_for(1) + 1, "Battle plan: one more unit")
	var ns := run.start_night()
	var s := ns.start_fight()
	assert_eq(s.player[0].bonus(Stat.Kind.HEALTH), 80, "Feast at Kitchens level 2")
	assert_eq(s.player[0].shield_pm, 80)
	assert_eq(s.enemy_health_pm, -80)
	var sim := CombatSim.new(s)
	assert_gt(sim.units[0].shield, 0, "Holy water shield")
	var run2 := _run(3)
	run2.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(1), 1, 1)
	run2.board[Hex.index(Vector2i(3, 6))] = OwnedUnit.new(_unit(1, 1), 1, 1)
	assert_true(run2.buy_day(&"shield_wall"))
	assert_true(run2.buy_day(&"archers_shot"))
	assert_true(run2.buy_day(&"trader"))
	var ns2 := run2.start_night()
	var s2 := ns2.start_fight()
	assert_eq(s2.player[0].armor_flat, 12, "front row: Shield wall at Armory level 3")
	assert_eq(s2.player[1].armor_flat, 0, "back row: no Shield wall")
	assert_eq(ns2.reroll_price(), 0, "Trader: free rerolls")
	assert_eq(ns2.free_rerolls, 5, "Trader at Gatehouse level 3: 5 free rerolls")
	var g: int = run2.gold
	for i: int in 5:
		assert_true(ns2.reroll())
	assert_eq(run2.gold, g)
	assert_eq(ns2.reroll_price(), NightState.REROLL_PRICE)
	# Archer's shot: one enemy fewer in the first wave than without it.
	var run3 := _run(3)
	var ns3 := run3.start_night()
	assert_eq(ns2.ghost_wave().size(), ns3.ghost_wave().size() - 1, "Archer's shot")


func test_open_the_gate_and_savings_and_loan() -> void:
	var run := _run()
	run.keep_tier = 4
	assert_true(run.buy_day(&"open_gate"))
	var row: Array = CastleBuys.shop_odds(run)
	assert_eq(row, [14, 27, 28, 22, 9])
	var g: int = run.gold
	assert_true(run.buy_day(&"loan"))
	assert_eq(run.gold, g + 15)
	assert_true(run.buy_day(&"savings"))
	g = run.gold
	run.start_night()
	assert_eq(run.gold, g + 2, "Savings: +2 when a night starts")
	run.night_state = null
	g = run.gold
	_next_day(run)
	assert_eq(run.gold, g + 3 + run.night - 20, "the Loan is paid back at dawn")


func test_renown_builds_and_upgrades() -> void:
	var p := _profile()
	p.renown = 150
	assert_eq(Castle.level(p, &"barracks"), 1, "free at level 1")
	assert_eq(Castle.level(p, &"walls"), 0)
	assert_eq(Castle.next_cost(p, &"walls"), 20)
	assert_true(Castle.raise(p, &"walls"))
	assert_eq(p.renown, 130)
	assert_eq(Castle.level(p, &"walls"), 1)
	assert_eq(Castle.next_cost(p, &"walls"), 40)
	assert_true(Castle.raise(p, &"walls"))
	assert_true(Castle.raise(p, &"walls"))
	assert_eq(p.renown, 0, "20 + 40 + 90")
	assert_eq(Castle.next_cost(p, &"walls"), -1, "top level")
	assert_false(Castle.raise(p, &"walls"))
	assert_eq(Castle.next_cost(p, &"keep"), -1, "the Keep has no levels")


func test_locked_buildings_cant_be_bought() -> void:
	var p := _profile()
	p.renown = 1000
	for id: StringName in [&"kitchens", &"armory", &"watchtower", &"chapel"]:
		assert_eq(Castle.why_not(p, id), "Needs castle level 2")
		assert_false(Castle.raise(p, id))
	for id: StringName in [&"war_room", &"gatehouse"]:
		p.castle_level = 2
		assert_eq(Castle.why_not(p, id), "Needs castle level 3")
		assert_false(Castle.raise(p, id))
		p.castle_level = 1
	assert_eq(p.renown, 1000, "nothing spent")
	p.renown = 10
	assert_false(Castle.raise(p, &"great_hall"), "not enough Renown")
	assert_eq(Castle.why_not(p, &"great_hall"), "You need 10 more Renown")
	p.castle_level = 2
	p.renown = 30
	assert_true(Castle.raise(p, &"kitchens"))
	assert_eq(p.renown, 0)


func test_castle_levels() -> void:
	var p := _profile()
	p.renown = 500
	assert_eq(Castle.castle_price(p), 60)
	assert_false(Castle.raise_castle(p), "needs night 4 once or 4 runs")
	p.runs_played = 4
	assert_true(Castle.raise_castle(p))
	assert_eq(p.castle_level, 2)
	assert_eq(p.renown, 440)
	assert_eq(Castle.castle_price(p), 150)
	assert_false(Castle.raise_castle(p))
	p.runs_played = 8
	assert_true(Castle.raise_castle(p))
	assert_eq(Castle.castle_price(p), 250)
	assert_false(Castle.raise_castle(p), "needs a won run")
	p.runs_won = 1
	assert_false(Castle.raise_castle(p), "a Story win doesn't count")
	p.normal_wins = 1
	assert_true(Castle.raise_castle(p))
	assert_eq(p.castle_level, 4)
	assert_eq(p.renown, 500 - 60 - 150 - 250)
	assert_eq(Castle.castle_price(p), -1)
	assert_false(Castle.raise_castle(p))


func test_blessing_gives_a_boon() -> void:
	var run := _run(2)
	var opts: Array[Dictionary] = CastleBuys.options(run, &"blessing")
	assert_eq(opts.size(), 2, "Chapel level 2: pick 1 of 2")
	assert_eq(opts[0]["price"], 10)
	assert_true(run.buy_day(&"blessing", opts[1]["value"]))
	assert_has(run.boons, opts[1]["value"])
	_next_day(run)
	assert_eq(CastleBuys.options(run, &"blessing")[0]["price"], 20, "10, then 20")


func test_castle_buys_survive_save_and_load() -> void:
	var run := _run(3)
	var t: StringName = FightKit.content().traits[0].id
	assert_true(run.buy_day(&"drill"))
	assert_true(run.buy_day(&"muster", t))
	assert_true(run.buy_day(&"loan"))
	var back: RunState = RunState.from_dict(FightKit.content(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.building_level(&"gatehouse"), 3)
	assert_eq(back.power_today, 1, "Muster isn't a power buy")
	assert_eq(back.loan_due, 20)
	assert_eq(back.pool.muster.get(t, 0), 1)
	assert_eq(_line(back, &"feast").why_not, "One Camp order a night")
	assert_eq(_line(back, &"muster").price, 12, "2nd Muster, never a surcharge")


func test_watchtower_scouts() -> void:
	var run := _run(0)
	assert_eq(CastleBuys.scout_nights(run), 0)
	for l: int in [1, 2, 3]:
		run.use_castle({&"watchtower": l}, 2)
		assert_eq(CastleBuys.scout_nights(run), [2, 4, 10][l - 1])


func test_barracks_level_2_brings_a_copy() -> void:
	var run := _run(2)
	var u: UnitData = _unit(2)
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(u, 1, 2)
	run.night = 6
	run.start_night()
	assert_not_null(run.last_guard, "level 2: a guard even from night 5 on")
	assert_eq(run.last_guard.data, u)


func test_castle_screen_between_runs() -> void:
	Game.run = null
	Game.night = null
	var keep: Profile = Game.profile
	Game.profile = _profile()
	Game.profile.renown = 50
	var scene: Node = (load("res://scenes/castle.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	var f: Control = get_viewport().gui_get_focus_owner()
	assert_true(f != null and scene.is_ancestor_of(f), "a control has focus")
	assert_false(scene.get("day"))
	var ev := InputEventAction.new()
	ev.action = "ui_right"
	ev.pressed = true
	var before: StringName = scene.get("_sel")
	scene.call("_input", ev)
	await wait_process_frames(1)
	assert_ne(scene.get("_sel"), before, "right walks to the next building")
	scene.call("_select", &"walls")
	scene.call("_raise", &"walls")
	assert_eq(Game.profile.building_level(&"walls"), 1)
	assert_eq(Game.profile.renown, 30)
	Game.profile = keep


func test_castle_screen_in_the_day() -> void:
	Game.run = RunState.new(Game.content, 4, &"isolde")
	Game.run.skip_first_night()
	Game.run.gold = 50
	Game.night = null
	var scene: Node = (load("res://scenes/castle.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	assert_true(scene.get("day"))
	scene.call("_select", &"training_field")
	var drill: DayBuy = null
	for b: DayBuy in CastleBuys.for_building(Game.run, &"training_field"):
		if b.id == &"drill":
			drill = b
	scene.call("_buy", drill)
	assert_eq(Game.run.gold, 42)
	assert_true(Game.run.drill_tonight)
	Game.run = null


func test_battle_plan_unit_goes_back_to_the_bench_next_night() -> void:
	var run := _run(3)
	run.night = 3   # nights 3 and 4 both have team size 5
	for i: int in run.team_size_for(3) + 1:
		run.board[Hex.index(Vector2i(i, 4))] = OwnedUnit.new(_unit(1, i), 1, 1)
	assert_true(run.buy_day(&"battle_plan"))
	var ns := run.start_night()
	assert_eq(ns.on_board_count(), 6, "Battle plan: 6 on the board tonight")
	for i: int in 5:
		ns.finish_fight(_result_win())
	assert_eq(run.night, 4)
	assert_eq(run.team_size(), 5)
	assert_eq(run.board.size(), run.team_size(), "the extra unit left the board at dawn")
	assert_false(run.board.has(Hex.index(Vector2i(5, 4))), "the one on the highest hex")
	var on_bench: bool = false
	for o: OwnedUnit in run.bench:
		if o != null and o.data == _unit(1, 5):
			on_bench = true
	assert_true(on_bench, "and it's on the bench")


func test_full_bench_sells_the_extra_unit_at_dawn() -> void:
	var run := _run(3)
	run.night = 3
	run.tonight[&"battle_plan"] = true
	for i: int in 6:
		run.board[Hex.index(Vector2i(i, 4))] = OwnedUnit.new(_unit(1, i), 1, 1)
		run.pool.take(_unit(1, i))
	for i: int in run.bench.size():
		run.bench[i] = OwnedUnit.new(_unit(2, i % 4), 1, 2)
	var ns := run.start_night()
	var gold: int = run.gold
	var win: int = ns.gold_if_win()
	var left: int = run.pool.count(_unit(1, 5)) + ns.shop.count(_unit(1, 5))
	ns.finish_fight(_result_win())
	run._end_night()
	assert_eq(run.board.size(), run.team_size())
	assert_eq(run.gold, gold + win + int(run.ledger["castle_income"]) + 1, "sold for what it cost")
	assert_eq(run.pool.count(_unit(1, 5)), left + 1, "sold back into the pool")


func _result_win() -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	return r


func test_castle_level_2_by_reaching_night_4() -> void:
	var p := _profile()
	p.renown = 500
	assert_eq(Castle.best_night(p), 0)
	var run := RunState.new(FightKit.content(), 5, &"isolde")
	run.night = 3
	run._finish(false)
	p.add_run(run)
	assert_eq(p.best_night, 3)
	assert_false(Castle.raise_castle(p), "night 3 is not enough, and 1 run is not 4")
	var run2 := RunState.new(FightKit.content(), 6, &"isolde")
	run2.night = 4
	run2._finish(false)
	p.add_run(run2)
	assert_eq(Castle.best_night(p), 4)
	assert_true(Castle.raise_castle(p), "reached night 4 once")
	assert_eq(p.castle_level, 2)
	var q := Profile.new()
	q.from_dict(p.to_dict())
	assert_eq(q.best_night, 4, "saved in the profile")
	var won := RunState.new(FightKit.content(), 7, &"isolde")
	won.night = 10
	won._finish(true)
	q.add_run(won)
	assert_eq(q.best_night, 10, "a won run counts as night 10")
	if FileAccess.file_exists(p.path):
		DirAccess.remove_absolute(p.path)


func test_castle_level_2_by_playing_4_runs() -> void:
	var p := _profile()
	p.renown = 500
	for i: int in 4:
		var run := RunState.new(FightKit.content(), 20 + i, &"isolde")
		run.night = 1
		run._finish(false)
		p.add_run(run)
	assert_eq(p.best_night, 1)
	assert_eq(p.runs_played, 4)
	assert_true(Castle.raise_castle(p), "4 runs played")
	if FileAccess.file_exists(p.path):
		DirAccess.remove_absolute(p.path)
