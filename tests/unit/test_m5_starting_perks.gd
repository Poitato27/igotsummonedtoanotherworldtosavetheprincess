## GDD §6 starting perks (M5 part 3): which are open, and what each one does.
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")
var meta: MetaContent = preload("res://data/meta/meta_content.tres")


func before_each() -> void:
	RunFlow.saving = false
	RunFlow.run = null
	RunFlow.day = null
	RunFlow.profile = null


func _run(perk: StringName, run_number: int = 3, seed: int = 4242) -> RunState:
	var p := Profile.new()
	p.runs_started = run_number - 1
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", seed)
	r.set_starting_perk(meta.starting_perk(perk))
	return r


func _day(r: RunState, night: int, gold: int) -> DayState:
	r.night = night
	r.phase = RunState.Phase.DAY
	r.gold = gold
	return DayState.new(r)


func _ids(list: Array[StartingPerkData]) -> Array[StringName]:
	var out: Array[StringName] = []
	for p: StartingPerkData in list:
		out.append(p.id)
	return out


func test_data() -> void:
	assert_eq(meta.starting_perks.size(), 7, "Spymaster is cut for 1.0")
	for p: StartingPerkData in meta.starting_perks:
		assert_ne(p.display_name, "")
		assert_lte(p.text.length(), 60, "%s text fits" % p.id)
		if not p.free and p.kind != StartingPerkData.Kind.SWORN_SHIELD:
			assert_not_null(meta.unlock(p.id), "%s is an unlock" % p.id)
	assert_true(meta.starting_perk(&"full_coffers").free)
	assert_true(meta.starting_perk(&"fortified").free)


func test_which_are_open() -> void:
	var p := Profile.new()
	var isolde: UnitData = cs.unit_by_id(&"knight_commander")
	var dcfg: DayConfig = dc.config
	assert_eq(_ids(MetaRules.open_starting_perks(meta, p, isolde, dcfg, false)), [&"full_coffers", &"fortified"] as Array[StringName])
	p.unlocked = PackedStringArray(["tactician", "collector"])
	var open: Array[StringName] = _ids(MetaRules.open_starting_perks(meta, p, isolde, dcfg, false))
	assert_false(open.has(&"tactician"), "hidden until Level Up is on")
	assert_true(open.has(&"collector"))
	assert_true(_ids(MetaRules.open_starting_perks(meta, p, isolde, dcfg, true)).has(&"tactician"))
	assert_false(open.has(&"sworn_shield"))
	p.bonds[isolde.id] = dcfg.romance_bar
	p.heart3_done.append(isolde.id)
	assert_false(_ids(MetaRules.open_starting_perks(meta, p, isolde, dcfg, true)).has(&"sworn_shield"), "100 points alone is not Heart 5 (M6)")
	p.heart5_done.append(isolde.id)
	assert_true(_ids(MetaRules.open_starting_perks(meta, p, isolde, dcfg, true)).has(&"sworn_shield"), "Heart 5")
	assert_false(_ids(MetaRules.open_starting_perks(meta, p, cs.unit_by_id(&"court_mage"), dcfg, true)).has(&"sworn_shield"), "only for her")


func test_full_coffers_fortified() -> void:
	var base: RunState = _run(&"")
	var coffers: RunState = _run(&"full_coffers")
	assert_eq(coffers.gold, base.gold + 15)
	assert_eq(coffers.gold_log_total(), coffers.gold, "logged")
	var fort: RunState = _run(&"fortified")
	assert_eq(fort.castle_max, base.castle_max + 10)
	assert_eq(fort.castle_health, base.castle_health + 10)


func test_veteran_start_level() -> void:
	var base: RunState = _run(&"")
	var vet: RunState = _run(&"veteran")
	for n: int in range(1, 5):
		base.night = n
		vet.night = n
		assert_eq(vet.start_level(), base.start_level() + (1 if n <= 2 else 0), "night %d" % n)


func test_tactician_level_up_costs_half() -> void:
	var r: RunState = _run(&"tactician")
	r.night = 2
	var o: NightOptions = r.night_options()
	o.start_gold = 30
	var ns := NightState.new(cs, o)
	assert_eq(ns.level(), 4)
	assert_eq(ns.level_up_price(), 4, "2 x level 4 = 8, half = 4")
	var g: int = ns.gold
	assert_true(ns.level_up())
	assert_eq(ns.gold, g - 4)


func test_master_builder_halves_first_two_building_levels() -> void:
	var r: RunState = _run(&"master_builder")
	var d: DayState = _day(r, 2, 80)
	var full: int = dc.building(&"treasury").price_for(1)
	var bar: int = dc.building(&"barracks").price_for(1)
	var chap: int = dc.building(&"chapel").price_for(1)
	assert_true(d.buy("b:treasury"))
	assert_eq(d.gold_now(), 80 - (full >> 1), "first level half price")
	assert_true(d.buy("b:barracks"))
	assert_eq(d.gold_now(), 80 - (full >> 1) - (bar >> 1), "second level half price too")
	assert_true(d.buy("b:chapel"))
	assert_eq(d.gold_now(), 80 - (full >> 1) - (bar >> 1) - chap, "third one full")
	d.undo("b:chapel")
	d.undo("b:barracks")
	d.undo("b:treasury")
	assert_eq(d.gold_now(), 80)
	r.buildings[&"chapel"] = 1
	r.buildings[&"barracks"] = 1
	var d2: DayState = _day(r, 2, 50)
	assert_true(d2.buy("b:treasury"), str(d2.row_info("b:treasury")))
	assert_eq(d2.gold_now(), 50 - full, "only the run's first 2 building levels")


func test_collector_shows_4_relics() -> void:
	var r: RunState = _run(&"collector")
	r.offer_relics()
	assert_eq(r.relic_choices.size(), 4)
	var base: RunState = _run(&"")
	base.offer_relics()
	assert_eq(base.relic_choices.size(), 3)


func test_sworn_shield_partner_2_star_one_night_earlier() -> void:
	var r: RunState = _run(&"sworn_shield")
	r.night = 2
	var ns := NightState.new(cs, r.night_options())
	assert_eq(ns.partner_star(), 2)
	var base: RunState = _run(&"")
	base.night = 2
	assert_eq(NightState.new(cs, base.night_options()).partner_star(), 1)
	r.night = 1
	assert_eq(NightState.new(cs, r.night_options()).partner_star(), 1)


func test_saved_with_the_run() -> void:
	var r: RunState = _run(&"collector")
	var r2: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(r2.starting_perk.id, &"collector")


func test_run_flow_only_takes_open_perks() -> void:
	RunFlow.new_run(&"knight_commander", false, 777, &"collector")
	assert_null(RunFlow.run.starting_perk, "Collector not bought")
	RunFlow.new_run(&"knight_commander", false, 778, &"full_coffers")
	assert_eq(RunFlow.run.starting_perk.id, &"full_coffers")
