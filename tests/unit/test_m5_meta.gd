## GDD §6 meta (M5 part 2): Unlock Points, buying unlocks, what a new player has closed, the free units
## after run 1, the Market, quitting a run, and the Unlocks page.
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")
var meta: MetaContent = preload("res://data/meta/meta_content.tres")


func before_each() -> void:
	RunFlow.saving = false
	RunFlow.run = null
	RunFlow.day = null
	RunFlow.profile = null


func _run(p: Profile, seed: int = 4242) -> RunState:
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", seed)
	r.closed = MetaRules.closed_for(meta, p)
	return r


func test_points_formula() -> void:
	# 1 per fight won, 3 per night survived, 5 per boss, 15 for a win.
	assert_eq(MetaRules.points(meta, 6, 1, 0, false, 0, false, 5, false), 9)
	assert_eq(MetaRules.points(meta, 26, 4, 2, true, 0, false, 5, false), 26 + 12 + 10 + 15)
	# Floor 8: 4+ fights won, or one of the first 3 runs. Quit = no floor.
	assert_eq(MetaRules.points(meta, 4, 0, 0, false, 0, false, 9, false), 8, "4 fights won -> floor 8")
	assert_eq(MetaRules.points(meta, 3, 0, 0, false, 0, false, 9, false), 3, "3 fights, run 9 -> no floor")
	assert_eq(MetaRules.points(meta, 0, 0, 0, false, 0, false, 2, false), 8, "run 2 -> floor 8")
	assert_eq(MetaRules.points(meta, 0, 0, 0, false, 0, false, 1, true), 0, "a quit run gets no floor")
	# Difficulty: +10% a level, rounded down. Easy: x0.75.
	assert_eq(MetaRules.points(meta, 11, 3, 0, false, 3, false, 9, false), 26, "20 x 1.3 = 26")
	assert_eq(MetaRules.points(meta, 11, 3, 0, false, 0, true, 9, false), 15, "20 x 0.75 = 15")


func test_unlock_list_and_prices() -> void:
	assert_eq(meta.unlocks.size(), 18, "GDD §6: 18 unlocks")
	var total: int = 0
	for u: UnlockData in meta.unlocks:
		total += meta.price(u)
	assert_eq(total, 420, "about 425 points in all")
	var ids: Dictionary[StringName, bool] = {}
	for u: UnlockData in meta.unlocks:
		assert_false(ids.has(u.id), "unique id %s" % u.id)
		ids[u.id] = true
		assert_ne(u.display_name, "", "%s has a name" % u.id)
		assert_ne(u.text, "", "%s has a text" % u.id)
		if u.kind == UnlockData.Kind.UNIT:
			var unit: UnitData = cs.unit_by_id(u.target)
			assert_not_null(unit, "unit %s exists" % u.target)
			assert_true(unit.needs_unlock, "%s is an unlock unit" % u.target)
		if u.kind == UnlockData.Kind.BUILDING:
			assert_true(dc.building(u.target).needs_unlock, "%s needs an unlock" % u.target)
	for id: StringName in meta.free_after_run_1:
		assert_true(cs.unit_by_id(id).needs_unlock, "free unit %s is an unlock unit" % id)
	# Every unlock unit is either free after run 1 or for sale.
	for u: UnitData in cs.unlock_units:
		assert_true(meta.free_after_run_1.has(u.id) or meta.locked_targets().has(String(u.id)), "%s can be got" % u.id)
	assert_eq(meta.price(meta.unlock(&"castle_spy")), 15)
	assert_eq(meta.price(meta.unlock(&"crossbow_captain")), 25)
	assert_eq(meta.price(meta.unlock(&"spymaster")), 40)


func test_buying() -> void:
	var p := Profile.new()
	var spy: UnlockData = meta.unlock(&"castle_spy")
	p.unlock_points = 14
	assert_false(MetaRules.buy(meta, p, spy), "14 < 15")
	p.unlock_points = 20
	assert_true(MetaRules.buy(meta, p, spy))
	assert_eq(p.unlock_points, 5)
	assert_true(MetaRules.has(p, spy))
	p.unlock_points = 100
	assert_false(MetaRules.buy(meta, p, spy), "can't buy twice")
	assert_eq(p.unlock_points, 100)


func test_new_player_has_everything_closed() -> void:
	var p := Profile.new()
	var r: RunState = _run(p)
	assert_eq(r.open_units().size(), 0, "no unlock units in the shop on run 1")
	assert_eq(r.night_options().unlocked_units.size(), 0)
	assert_false(r.is_open(&"market"))
	assert_true(r.is_open(&"treasury"), "things that are not unlocks are open")
	assert_true(r.is_open(&"whetstones"))
	for u: UnitData in r.unit_pool():
		assert_false(u.needs_unlock, "%s is not in the pool" % u.id)


func test_bought_and_free_units_join_the_pool() -> void:
	var p := Profile.new()
	p.free_units = [&"elven_ranger", &"elven_druid"]
	p.unlocked = PackedStringArray(["spymaster"])
	var r: RunState = _run(p)
	var open: PackedStringArray = r.open_units()
	assert_true(open.has("elven_ranger"))
	assert_true(open.has("elven_druid"))
	assert_true(open.has("spymaster"))
	assert_false(open.has("moonbow"))
	var ns := NightState.new(cs, r.night_options())
	var pool: Array[UnitData] = cs.pool(ns.opts.unlocked_units)
	assert_eq(pool.size(), cs.units.size() + 3)


func test_closed_relics_are_never_offered() -> void:
	var p := Profile.new()
	p.runs_started = 4
	var r: RunState = _run(p)
	r.closed = PackedStringArray(["whetstones", "old_bell"])   # stand-ins: any relic id can be an unlock
	for n: int in range(1, 4):
		r.night = n
		r.offer_relics()
		assert_false(r.relic_choices.has(&"whetstones"))
		assert_false(r.relic_choices.has(&"old_bell"))
		assert_gt(r.relic_choices.size(), 0)


func test_market_hidden_until_unlocked() -> void:
	var p := Profile.new()
	p.runs_started = 3
	var r: RunState = _run(p)
	r.night = 2
	r.phase = RunState.Phase.DAY
	r.gold = 60
	var d := DayState.new(r)
	assert_false(d.castle_rows().any(func(x: Dictionary) -> bool: return str(x["row"]) == "b:market"))
	assert_false(d.buy("b:market"))
	p.unlocked = PackedStringArray(["market"])
	r.closed = MetaRules.closed_for(meta, p)
	var d2 := DayState.new(r)
	assert_true(d2.castle_rows().any(func(x: Dictionary) -> bool: return str(x["row"]) == "b:market"))
	assert_false(d2.night_options().market_free_reroll)
	assert_true(d2.buy("b:market"))
	assert_true(d2.night_options().market_free_reroll, "bought today: on tonight")


func test_market_free_reroll_after_midnight() -> void:
	var o := NightOptions.new()
	o.run_seed = 99
	o.night = 2
	o.run_number = 3
	o.start_gold = 200
	o.market_free_reroll = true
	var ns := NightState.new(cs, o)
	assert_eq(ns.reroll_price(), cs.config.reroll_price, "before Midnight rerolls cost")
	while ns.fight <= ns.midnight_after():
		var setup: FightSetup = ns.ready_up()
		if setup == null:
			setup = ns.ready_up()
		ns.finish_fight(CombatSim.new(setup).run())
		if ns.is_over():
			break
	assert_false(ns.is_over())
	assert_eq(ns.reroll_price(), 0, "after Midnight: first reroll free")
	var g: int = ns.gold
	assert_true(ns.reroll())
	assert_eq(ns.gold, g, "it was free")
	assert_eq(ns.reroll_price(), cs.config.reroll_price, "only the first")


func test_finish_run_gives_points_and_free_units() -> void:
	var p := Profile.new()
	var r: RunState = _run(p)
	r.fights_won = 2
	r.phase = RunState.Phase.OVER
	var pts: int = MetaRules.finish_run(meta, p, r)
	assert_eq(pts, 8, "run 1 floor")
	assert_eq(p.unlock_points, 8)
	assert_eq(p.points_earned, 8)
	assert_eq(p.free_units, [&"elven_ranger", &"elven_druid"] as Array[StringName])
	assert_false(MetaRules.closed_for(meta, p).has("elven_ranger"))
	# Everything bought: points go to Title points.
	for u: UnlockData in meta.unlocks:
		p.unlocked.append(String(u.id))
	p.runs_started = 6
	var r2: RunState = _run(p)
	r2.fights_won = 10
	MetaRules.finish_run(meta, p, r2)
	assert_eq(p.unlock_points, 8)
	assert_eq(p.title_points, 10)
	assert_eq(MetaRules.closed_for(meta, p).size(), 0)


func test_profile_saves_meta() -> void:
	var p := Profile.new()
	p.unlock_points = 31
	p.unlocked = PackedStringArray(["market", "moonbow"])
	p.free_units = [&"elven_ranger"]
	p.points_earned = 77
	p.title_points = 4
	var q: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(q.unlock_points, 31)
	assert_eq(q.unlocked, PackedStringArray(["market", "moonbow"]))
	assert_eq(q.free_units, [&"elven_ranger"] as Array[StringName])
	assert_eq(q.points_earned, 77)
	assert_eq(q.title_points, 4)


func test_run_saves_closed_list() -> void:
	var r: RunState = _run(Profile.new())
	var r2: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(r2.closed, r.closed)
	assert_gt(r2.closed.size(), 0)


func test_run_flow_awards_points_when_the_run_ends() -> void:
	RunFlow.new_run(&"knight_commander", false, 777)
	assert_gt(RunFlow.run.closed.size(), 0, "new player: unlocks closed")
	var o: NightOptions = RunFlow.run.night_options()
	o.castle_health = 1
	var ns := NightState.new(cs, o)
	while not ns.is_over():
		var setup: FightSetup = ns.ready_up()
		if setup == null:
			setup = ns.ready_up()
		ns.finish_fight(CombatSim.new(setup).run())
	RunFlow.night_over(ns)
	assert_true(RunFlow.run.is_over(), "castle at 1 falls")
	assert_eq(RunFlow.last_points, 8, "run 1 floor")
	assert_eq(RunFlow.profile.unlock_points, 8)
	assert_eq(RunFlow.last_free_units.size(), 2)
	var row: String = DayScreen.points_row(RunFlow.run, RunFlow.last_points, RunFlow.last_free_units, RunFlow.profile)
	assert_string_contains(row, "+8 Unlock Points")
	assert_string_contains(row, "join the shop for good")


func test_unlocks_page_rows() -> void:
	var page := UnlocksMenu.new()
	page.profile = Profile.new()
	page.profile.unlock_points = 10
	var spy: UnlockData = meta.unlock(&"castle_spy")
	assert_eq(page.row_label(spy), "Sable Finch · 15 points")
	assert_string_contains(page.row_help(spy), "Need 5 more points")
	assert_string_contains(page.text_of(spy), "1-cost")
	page.profile.unlocked.append("castle_spy")
	assert_eq(page.row_label(spy), "✓ Sable Finch")
	page.free()
