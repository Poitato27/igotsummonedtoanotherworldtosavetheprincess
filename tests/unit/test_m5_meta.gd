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
	# Floor 15 in the first 3 runs only. Give up run = no floor.
	assert_eq(MetaRules.points(meta, 4, 0, 0, false, 0, false, 9, false), 4, "run 9 -> no floor")
	assert_eq(MetaRules.points(meta, 0, 0, 0, false, 0, false, 2, false), 15, "run 2 -> floor 15")
	assert_eq(MetaRules.points(meta, 0, 0, 0, false, 0, false, 3, false), 15, "run 3 -> floor 15")
	assert_eq(MetaRules.points(meta, 0, 0, 0, false, 0, false, 4, false), 0, "run 4 -> no floor")
	assert_eq(MetaRules.points(meta, 0, 0, 0, false, 0, false, 1, true), 0, "Give up run gets no floor")
	# Difficulty: +10% a level, rounded down. Assist: x1.0.
	assert_eq(MetaRules.points(meta, 11, 3, 0, false, 3, false, 9, false), 26, "20 x 1.3 = 26")
	assert_eq(MetaRules.points(meta, 11, 3, 0, false, 0, true, 9, false), 20, "20 x 1.0 = 20")


func test_unlock_list_and_prices() -> void:
	assert_eq(meta.castle_works.size(), 4, "Walls, Reserve, Tithe, Drill Yard")
	assert_eq(meta.unlocks.size(), 11, "relics 5-11 and 4 perks")
	var ids: Dictionary[StringName, bool] = {}
	for u: UnlockData in meta.unlocks:
		assert_false(ids.has(u.id), "unique id %s" % u.id)
		ids[u.id] = true
		assert_ne(u.display_name, "", "%s has a name" % u.id)
		assert_ne(u.text, "", "%s has a text" % u.id)
		assert_true(u.kind == UnlockData.Kind.RELIC or u.kind == UnlockData.Kind.STARTING_PERK, "no unit or building unlocks")
		assert_eq(meta.price(u), 15 if u.kind == UnlockData.Kind.RELIC else 25)
	assert_eq(meta.work(&"walls").prices, PackedInt32Array([40, 80]))
	assert_eq(meta.work(&"reserve").prices, PackedInt32Array([20]))
	assert_eq(meta.work(&"tithe").prices, PackedInt32Array([30, 50]))
	assert_eq(meta.work(&"drill_yard").prices, PackedInt32Array([90, 130]))
	# 440 Castle Works + 4 relics x 15 + 4 perks x 25 (relics 9-11 add 45 more when they are built).
	assert_eq(meta.total_price(), 440 + 105 + 100)
	assert_eq(meta.free_after_run_1.size(), 0, "no units are given or bought")


func test_buying() -> void:
	var p := Profile.new()
	var oc: UnlockData = meta.unlock(&"old_comrades")
	p.unlock_points = 14
	assert_false(MetaRules.buy(meta, p, oc), "14 < 15")
	p.unlock_points = 20
	assert_true(MetaRules.buy(meta, p, oc))
	assert_eq(p.unlock_points, 5)
	assert_true(MetaRules.has(p, oc))
	p.unlock_points = 100
	assert_false(MetaRules.buy(meta, p, oc), "can't buy twice")
	assert_eq(p.unlock_points, 100)


func test_castle_works_ranks() -> void:
	var p := Profile.new()
	var walls: CastleWorkData = meta.work(&"walls")
	p.unlock_points = 39
	assert_false(MetaRules.buy_work(p, walls))
	p.unlock_points = 130
	assert_true(MetaRules.buy_work(p, walls))
	assert_eq(p.unlock_points, 90)
	assert_eq(MetaRules.work_rank(p, walls), 1)
	assert_true(MetaRules.buy_work(p, walls))
	assert_eq(p.unlock_points, 10)
	assert_false(MetaRules.buy_work(p, walls), "max rank 2")
	assert_eq(MetaRules.next_buy(meta, p)["name"], "Old Comrades", "cheapest left: a relic at 15")


func test_castle_works_in_a_run() -> void:
	var p := Profile.new()
	p.runs_started = 3
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	r.set_castle_works(meta, MetaRules.all_works(meta))
	assert_eq(r.castle_max, 50, "Walls 2: +10")
	assert_eq(r.gold, 25, "Reserve: +5 start gold")
	assert_eq(r.night_pay(), 10, "Tithe 2: +2 night pay")
	assert_eq(r.night_options().drill_yard_pm, 60, "Drill Yard 2: +6%")
	assert_eq(r.gold_log_total(), r.purse())
	var off: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	assert_eq(off.castle_max, 40, "Castle Works off")
	assert_eq(off.night_pay(), 8)
	assert_eq(off.night_options().drill_yard_pm, 0)


func test_drill_yard_is_a_real_stat() -> void:
	var o := NightOptions.new()
	o.run_seed = 5
	o.night = 1
	o.start_gold = 0
	var ns := NightState.new(cs, o)
	var hp0: int = _first_ally_hp(ns)
	o.drill_yard_pm = 60
	var ns2 := NightState.new(cs, o)
	assert_eq(_first_ally_hp(ns2), FixedMath.apply_pm(hp0, 1060))


func _first_ally_hp(ns: NightState) -> int:
	var setup: FightSetup = ns.make_setup(false)
	var sim := CombatSim.new(setup)
	return sim.units.filter(func(u: CombatUnit) -> bool: return u.side == CombatUnit.Team.PLAYER)[0].max_hp


func test_the_company_is_the_same_20() -> void:
	var p := Profile.new()
	var r1: RunState = _run(p)
	assert_eq(r1.open_units().size(), 0, "run 1: the 18 starters")
	assert_eq(r1.unit_pool().size(), 18)
	p.runs_started = 1
	var r2: RunState = _run(p)
	assert_eq(r2.unit_pool().size(), 20, "run 2+: the fixed 20")
	assert_true(r2.open_units().has("elven_ranger"))
	assert_true(r2.open_units().has("elven_druid"))
	for u: UnitData in cs.cut_units:
		assert_false(r2.unit_pool().has(u), "%s is cut for 1.0" % u.id)
	var ns := NightState.new(cs, r2.night_options())
	assert_eq(ns.tonight.size(), 19, "all 20 but the partner are in the shop")
	assert_true(r1.is_open(&"treasury"), "things that are not unlocks are open")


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


func test_finish_run_gives_points() -> void:
	var p := Profile.new()
	var r: RunState = _run(p)
	r.fights_won = 2
	r.phase = RunState.Phase.OVER
	var pts: int = MetaRules.finish_run(meta, p, r)
	assert_eq(pts, 15, "run 1 floor")
	assert_eq(p.unlock_points, 15)
	assert_eq(p.points_earned, 15)
	# Everything bought: points go to Title points.
	for u: UnlockData in meta.unlocks:
		p.unlocked.append(String(u.id))
	p.works = MetaRules.all_works(meta)
	p.runs_started = 6
	var r2: RunState = _run(p)
	r2.fights_won = 10
	MetaRules.finish_run(meta, p, r2)
	assert_eq(p.unlock_points, 15)
	assert_eq(p.title_points, 10)
	assert_eq(MetaRules.closed_for(meta, p).size(), 0)


func test_profile_saves_meta() -> void:
	var p := Profile.new()
	p.unlock_points = 31
	p.unlocked = PackedStringArray(["old_comrades", "veteran"])
	p.works = {&"walls": 2, &"tithe": 1}
	p.points_earned = 77
	p.title_points = 4
	var q: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(q.unlock_points, 31)
	assert_eq(q.unlocked, PackedStringArray(["old_comrades", "veteran"]))
	assert_eq(q.works, {&"walls": 2, &"tithe": 1} as Dictionary[StringName, int])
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
	assert_eq(RunFlow.last_points, 15, "run 1 floor")
	assert_eq(RunFlow.profile.unlock_points, 15)
	var row: String = DayScreen.points_row(RunFlow.run, RunFlow.last_points, RunFlow.last_free_units, RunFlow.profile)
	assert_string_contains(row, "+15 Unlock Points")
	assert_string_contains(row, "Can buy: Old Comrades", "even a lost run 1 buys a relic")


func test_unlocks_page_rows() -> void:
	var page := UnlocksMenu.new()
	page.profile = Profile.new()
	page.profile.unlock_points = 10
	var oc: UnlockData = meta.unlock(&"old_comrades")
	assert_eq(page.row_label(oc), "Old Comrades · 15 points · need 5 more")
	assert_string_contains(page.row_help(oc), "Need 5 more points")
	assert_string_contains(page.text_of(oc), "Relic")
	page.profile.unlocked.append("old_comrades")
	assert_eq(page.row_label(oc), "✓ Old Comrades")
	var walls: CastleWorkData = meta.work(&"walls")
	assert_eq(page.work_label(walls), "Walls 0 / 2 · 40 points · need 30 more")
	page.profile.unlock_points = 50
	assert_eq(page.work_label(walls), "Walls 0 / 2 · 40 points · can buy")
	page.profile.works[&"walls"] = 2
	assert_eq(page.work_label(walls), "✓ Walls 2 / 2")
	page.free()
