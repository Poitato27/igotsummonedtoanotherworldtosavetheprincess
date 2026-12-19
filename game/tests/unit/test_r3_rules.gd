## Review round 3 rules: GDD v2.3 and the audit's leftovers (the 10th bench slot, the Barracks guard pick,
## the Second Wind boon, night modifiers by effect, the why line in a heroine's voice, the full name on
## the unit sheet, "You need N more gold.").
extends GutTest

const ALL: Array[StringName] = [&"keep", &"barracks", &"bank", &"training_field", &"walls", &"great_hall",
		&"kitchens", &"armory", &"watchtower", &"chapel", &"war_room", &"gatehouse"]


func _run(level: int = 3, castle_level: int = 3, seed: int = 11) -> RunState:
	var run := RunState.new(FightKit.content(), seed, &"isolde")
	run.skip_first_night()
	var levels: Dictionary = {}
	for id: StringName in ALL:
		levels[id] = mini(level, Castle.by_id(id).max_level())
	run.use_castle(levels, castle_level)
	run.gold = 500
	return run


func _line(run: RunState, id: StringName) -> DayBuy:
	for b: DayBuy in run.ready_to_buy():
		if b.id == id:
			return b
	return null


# ---------------------------------------------------------------- bench

func test_castle_level_2_gives_a_10th_bench_slot() -> void:
	assert_eq(_run(1, 1).bench.size(), 9)
	var run := _run(1, 2)
	assert_eq(run.bench.size(), 10)
	var d: UnitData = FightKit.content().units_of_cost(1)[0]
	run.bench[9] = OwnedUnit.new(d, 1, 1)
	var back: RunState = RunState.from_dict(FightKit.content(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.bench.size(), 10, "kept on save and load")
	assert_not_null(back.bench[9])
	BoardGeometry.set_bench_slots(10)
	assert_gt(BoardGeometry.bench_center(9).x, BoardGeometry.bench_center(8).x, "10 slots share the wall, left to right")
	assert_almost_eq(BoardGeometry.bench_center(9).x, BoardGeometry.BENCH_X1, 0.01, "within the painted wall")
	assert_eq(BoardGeometry.bench_at(BoardGeometry.bench_center(9)), 9)
	BoardGeometry.set_bench_slots(9)


# ---------------------------------------------------------------- Barracks guard

func test_barracks_level_3_picks_1_of_3_guards() -> void:
	var run := _run(3)
	var c: ContentSet = FightKit.content()
	for id: StringName in [&"tobin", &"hilde", &"nell", &"lira"]:
		var d: UnitData = c.unit_by_id(id)
		run.bench[run.bench.find(null)] = OwnedUnit.new(d, 1, d.cost)
	assert_null(_line(_run(2), &"guard"), "level 3 only")
	var l: DayBuy = _line(run, &"guard")
	assert_not_null(l)
	assert_eq(l.price, 0, "free")
	assert_false(l.power)
	var opts: Array[Dictionary] = CastleBuys.options(run, &"guard")
	assert_eq(opts.size(), 3)
	var pick: UnitData = opts[1]["value"]
	var free_before: int = run.bench.count(null)
	assert_true(run.buy_day(&"guard", pick))
	assert_eq(run.bench.count(null), free_before - 1)
	assert_eq(run.last_guard.data, pick)
	assert_false(_line(run, &"guard").can_buy, "once a night")
	run.start_night()
	assert_eq(run.bench.count(null), free_before - 1, "no second guard when the night starts")


func test_barracks_level_3_without_a_pick_still_gives_one_of_the_3() -> void:
	var run := _run(3)
	var d: UnitData = FightKit.content().unit_by_id(&"tobin")
	run.bench[0] = OwnedUnit.new(d, 1, d.cost)
	var offer: Array[UnitData] = CastleBuys.guard_offer(run).duplicate()
	run.start_night()
	assert_not_null(run.last_guard)
	assert_true(offer.has(run.last_guard.data))


# ---------------------------------------------------------------- Second Wind

func _fight(revive: int) -> CombatSim:
	var me: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 4), FightKit.place(&"nell", 3, 7)]
	var foes: Array[UnitPlacement] = [FightKit.place(&"roland", 3, 2, 2), FightKit.place(&"magda", 4, 2, 2), FightKit.place(&"hilde", 2, 2, 2)]
	var s: FightSetup = FightKit.setup(me, foes, 5)
	s.revive_first_pm = revive
	s.record_events = true
	return CombatSim.new(s)


func test_second_wind_brings_the_first_fallen_unit_back() -> void:
	var b: BoonData = BoonSet.default().by_id(&"second_wind")
	assert_not_null(b, "the 12th boon")
	assert_eq(BoonSet.default().boons.filter(func(x: BoonData) -> bool: return not x.small).size(), 12, "12 big boons")
	assert_eq(b.revive_first_pm, 300)
	var plain: FightResult = _fight(0).run()
	var again: FightResult = _fight(0).run()
	assert_eq(plain.ticks, again.ticks, "without the boon the fight plays as before")
	var with: CombatSim = _fight(300)
	var r: FightResult = with.run()
	if plain.first_fall_tick >= 0:
		assert_true(r.first_fall_tick != plain.first_fall_tick or r.units_lost < plain.units_lost or r.ticks != plain.ticks,
				"the first fall is undone once")


func test_second_wind_goes_into_the_fight_setup() -> void:
	var run := _run(1)
	assert_true(run.add_boon(&"second_wind"))
	var ns: NightState = run.start_night()
	var d: UnitData = FightKit.content().unit_by_id(&"tobin")
	run.board[run.free_board_hex(d)] = OwnedUnit.new(d, 1, d.cost)
	assert_eq(ns.start_fight().revive_first_pm, 300)


# ---------------------------------------------------------------- night modifiers

func test_every_night_modifier_has_an_effect_in_data() -> void:
	for f: String in DirAccess.get_files_at("res://data/run/modifiers"):
		if not f.ends_with(".tres"):
			continue
		var m: NightModifierData = load("res://data/run/modifiers/" + f) as NightModifierData
		assert_ne(m.effect, NightModifierData.Effect.NONE, "%s has an effect" % m.id)
		assert_ne(m.value, 0, "%s has a value" % m.id)


# ---------------------------------------------------------------- texts

func test_need_gold_says_how_much() -> void:
	var run := _run(1)
	run.gold = 3
	var l: DayBuy = _line(run, &"drill")
	assert_false(l.can_buy)
	assert_eq(l.need_gold, l.price - 3)
	assert_eq(l.why_not, "You need %d more gold." % (l.price - 3))


func test_why_line_in_the_first_heroines_voice() -> void:
	WhyLine.set_voices({"voices": {"maren": {"win": "Good.", "loss": "Bad."}}})
	var run := _run(1)
	assert_eq(WhyLine.voiced(run, "Clean win.", true), "Clean win.", "no heroine on the board: plain")
	var tobin: UnitData = FightKit.content().unit_by_id(&"tobin")
	var maren: UnitData = FightKit.content().unit_by_id(&"maren")
	run.board[Hex.index(Vector2i(1, 7))] = OwnedUnit.new(maren, 1, 3)
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(tobin, 1, 1)
	assert_eq(WhyLine.first_heroine(run), &"maren")
	var t: String = WhyLine.voiced(run, "Clean win.", true)
	assert_eq(t, "Maren: \"Clean win. Good.\"")
	WhyLine.reset_voices()
	var real: Variant = WhyLine.voices()
	assert_true(real is Dictionary and (real as Dictionary).has("voices"), "the writer's file loads")


func test_unit_sheet_shows_the_full_name() -> void:
	var sheet := UnitSheet.new()
	add_child_autofree(sheet)
	await wait_process_frames(1)
	sheet.show_unit(FightKit.content().unit_by_id(&"isolde"))
	var fn: Label = sheet.find_child("FullName", true, false) as Label
	assert_not_null(fn)
	assert_eq(fn.text, "Isolde Varn")


func test_difficulty_texts_say_health() -> void:
	var rules: Dictionary = (load("res://scenes/new_run.gd") as GDScript).get_script_constant_map()["RULES"]
	for k: Variant in rules:
		var t: String = rules[k]
		assert_false(t.contains("stronger") or t.contains("weaker"), "only enemy health changes: %s" % t)
