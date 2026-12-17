## GDD §5 day, §3 run flow, §7 bond points (M3): day shop prices, limits and undo, buildings, events,
## Start Night into the night, bond from wins, run saves.
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")


func before_each() -> void:
	RunFlow.saving = false
	RunFlow.run = null
	RunFlow.day = null


func _run(run_number: int, seed: int = 4242, partner: StringName = &"knight_commander") -> RunState:
	var p := Profile.new()
	p.runs_started = run_number - 1
	return RunState.start(cs, dc, p, partner, seed)


## A run sitting at the day before `night` with `gold` (castle at `castle`).
func _day(night: int, gold: int, run_number: int = 2, castle: int = 40, seed: int = 4242) -> DayState:
	var r: RunState = _run(run_number, seed)
	r.night = night
	r.phase = RunState.Phase.DAY
	r.gold = gold
	r.castle_health = castle
	return DayState.new(r)


## Plays a night with no units moved: Ready every fight with the auto-placed board.
func _play_night(o: NightOptions) -> NightState:
	var ns := NightState.new(cs, o)
	while not ns.is_over():
		# Buy what fits so the board is not empty, then fight.
		for s: int in ns.shop.size():
			if ns.shop[s] != null and ns.gold >= ns.shop[s].cost and ns.board.size() < ns.board_limit():
				ns.buy(s)
		var setup: FightSetup = ns.ready_up()
		if setup == null:
			setup = ns.ready_up()
		ns.finish_fight(CombatSim.new(setup).run())
	return ns


func test_run_1_has_no_day_1_and_run_2_does() -> void:
	assert_eq(_run(1).phase, RunState.Phase.NIGHT, "run 1 starts at night 1 prep")
	assert_eq(_run(2).phase, RunState.Phase.DAY, "run 2 starts with day 1")
	assert_eq(_run(1).gold, 20, "20 start gold")


func test_night_pay_and_treasury() -> void:
	var d: DayState = _day(2, 50)
	assert_eq(d.night_options().night_pay, 8)
	assert_true(d.buy("b:treasury"))
	assert_eq(d.gold_now(), 42, "Treasury level 1 costs 8")
	assert_eq(d.night_options().night_pay, 11, "pay 8 -> 11 tonight")
	assert_false(d.buy("b:treasury"), "1 level per building a day")
	d.run.buildings[&"treasury"] = 1
	var d2: DayState = DayState.new(d.run)
	assert_true(d2.buy("b:treasury"))
	assert_eq(d2.gold_now(), 50 - 9, "Treasury level 2 costs 9")
	assert_eq(d2.night_options().night_pay, 14)


func test_barracks_start_level_and_cap_7() -> void:
	var d: DayState = _day(3, 100)
	assert_eq(d.night_options().start_level, 5, "night 3 base start level 5")
	assert_true(d.buy("b:barracks"))
	assert_eq(d.night_options().start_level, 6)
	d.run.buildings[&"barracks"] = 2
	var d2: DayState = DayState.new(d.run)
	assert_eq(d2.night_options().start_level, 7, "every start-level cap is 7")


func test_chapel_heals_at_the_next_dawn_only() -> void:
	var d: DayState = _day(2, 30, 2, 20)
	assert_true(d.buy("b:chapel"))
	assert_eq(d.castle_now(), 20, "Chapel works from the next dawn")
	d.run.buildings[&"chapel"] = 1
	var d2: DayState = DayState.new(d.run)
	assert_eq(d2.dawn_healed, 5)
	assert_eq(d2.castle_now(), 25)


func test_heal_castle_prices_and_max() -> void:
	var d: DayState = _day(2, 30, 2, 30)
	assert_true(d.buy(DayState.ROW_HEAL))
	assert_true(d.buy(DayState.ROW_HEAL))
	assert_eq(d.gold_now(), 30 - 5 - 8, "5, then 8")
	assert_eq(d.castle_now(), 40, "never above max")
	assert_false(d.buy(DayState.ROW_HEAL), "2 a day")
	var full: DayState = _day(2, 30, 2, 40)
	assert_false(full.buy(DayState.ROW_HEAL), "greyed out at full health")


func test_undo_gives_gold_back_and_second_drops_to_first_price() -> void:
	var d: DayState = _day(2, 40, 2, 20)
	assert_true(d.buy(DayState.ROW_HEAL))
	assert_true(d.buy(DayState.ROW_HEAL))
	assert_eq(d.gold_now(), 27)
	assert_true(d.undo(DayState.ROW_HEAL))
	assert_eq(d.gold_now(), 35, "undo gives back the 8")
	# Hang Out twice, undo the first: the second drops to the first price.
	var u: Array[UnitData] = d.tonight_units().filter(func(x: UnitData) -> bool: return x.cost == 1)
	assert_true(d.buy("hang:" + String(u[0].id)))
	assert_true(d.buy("hang:" + String(u[1].id)))
	assert_eq(d.gold_now(), 35 - 3 - 5, "Hang Out 3, the 2nd 5")
	assert_true(d.undo("hang:" + String(u[0].id)))
	assert_eq(d.gold_now(), 35 - 3, "the 2nd Hang Out now costs the 1st price")
	# Hire: 3 x cost + 2, undo gives it back.
	assert_true(d.buy("hire:" + String(u[0].id)))
	assert_eq(d.gold_now(), 35 - 3 - 5, "Hire a 1-cost 2★ = 5")
	assert_true(d.undo("hire:" + String(u[0].id)))
	assert_eq(d.gold_now(), 35 - 3)


func test_hire_rules() -> void:
	var d: DayState = _day(2, 60)
	var tonight: Array[UnitData] = d.tonight_units()
	var three: Array[UnitData] = tonight.filter(func(x: UnitData) -> bool: return x.cost >= 3)
	assert_false(d.buy("hire:" + String(three[0].id)), "3-5 cost units can't be Hired")
	assert_false(d.buy("hire:knight_commander"), "not the partner")
	var two: Array[UnitData] = tonight.filter(func(x: UnitData) -> bool: return x.cost == 2)
	assert_true(d.buy("hire:" + String(two[0].id)))
	assert_eq(d.gold_now(), 60 - 8, "a 2-cost Hire = 3 x 2 + 2")
	assert_false(d.buy("hire:" + String(two[1].id)), "1 Hire a day")
	# Start Night: the Hired unit waits on tonight's bench (or field) at 2★, using 3 copies, and sells for 3 x cost.
	var o: NightOptions = d.start_night()
	var ns := NightState.new(cs, o)
	var found: int = 0
	for u: OwnedUnit in ns._all_owned():
		if not u.is_partner and u.data == two[0]:
			found += 1
			assert_eq(u.star, 2)
			assert_eq(u.copies, 3)
			assert_eq(u.paid, 6, "a Hired 2★ sells for 3 x cost")
	assert_eq(found, 1)
	assert_eq(ns.copies_left[two[0].id], cs.config.copies_by_cost[1] - 3)


func test_hire_is_off_on_run_1_and_sergeant_opens_3_cost() -> void:
	var r: RunState = _run(1)
	r.night = 2
	r.phase = RunState.Phase.DAY
	r.gold = 40
	var d := DayState.new(r)
	var one: UnitData = d.tonight_units().filter(func(x: UnitData) -> bool: return x.cost == 1)[0]
	assert_false(d.buy("hire:" + String(one.id)), "no Hire on run 1")
	var d2: DayState = _day(2, 40)
	d2.run.relics.append(&"hiring_sergeant")
	var three: UnitData = d2.tonight_units().filter(func(x: UnitData) -> bool: return x.cost == 3)[0]
	assert_true(d2.buy("hire:" + String(three.id)))
	assert_eq(d2.gold_now(), 40 - 11, "Hiring Sergeant: a 3-cost 2★ for 11")


func test_war_chest_carries_max_25_on_days_1_to_3() -> void:
	var d: DayState = _day(2, 40)
	assert_eq(d.carry(), 25)
	assert_eq(d.stays_home(), 15)
	var o: NightOptions = d.start_night()
	assert_eq(o.start_gold, 25)
	assert_eq(d.run.gold, 25)
	assert_eq(d.run.coffers, 15)
	assert_eq(d.run.purse(), 40)
	# The coffers are back in the purse at the next dawn.
	d.run.phase = RunState.Phase.DAY
	d.run.night = 3
	var d3 := DayState.new(d.run)
	assert_eq(d3.gold_now(), 40)
	# Day 4 has no cap.
	d.run.night = 4
	var d4 := DayState.new(d.run)
	assert_eq(d4.carry(), 40)
	assert_eq(d4.stays_home(), 0)


func test_hang_out_gives_two_more_copies() -> void:
	var d: DayState = _day(2, 20)
	var u: UnitData = d.tonight_units().filter(func(x: UnitData) -> bool: return x.cost == 3)[0]
	assert_true(d.buy("hang:" + String(u.id)))
	var ns := NightState.new(cs, d.start_night())
	assert_eq(ns.copies_left[u.id], cs.config.copies_by_cost[2] + 2)


func test_hang_out_partner_is_rested() -> void:
	var d: DayState = _day(2, 20)
	assert_true(d.buy("hang:knight_commander"))
	assert_eq(d.gold_now(), 17, "Hang Out 3")
	assert_true(d.is_rested())
	assert_false(d.buy("hang:knight_commander"), "not the same unit twice")
	var o: NightOptions = d.start_night()
	assert_eq(o.partner_start_mana, 20)
	assert_eq(d.run.bond_total(&"knight_commander"), 6, "+6 bond")
	var ns := NightState.new(cs, o)
	for p: UnitPlacement in ns.placements():
		if p.data.id == &"knight_commander":
			assert_eq(p.start_mana, 20, "+20 mana at the start of every fight")


func test_hang_out_prices_and_limit() -> void:
	var d: DayState = _day(2, 30)
	var t: Array[UnitData] = d.tonight_units()
	assert_true(d.buy("hang:" + String(t[0].id)))
	assert_true(d.buy("hang:" + String(t[1].id)))
	assert_eq(d.gold_now(), 30 - 3 - 5)
	assert_false(d.buy("hang:" + String(t[2].id)), "2 a day")


func test_hang_out_that_fills_a_step_cannot_be_undone() -> void:
	var d: DayState = _day(2, 30)
	var u: UnitData = d.tonight_units()[0]
	d.run.bonds_start[u.id] = 6
	d = DayState.new(d.run)
	assert_true(d.buy("hang:" + String(u.id)))
	assert_false(d.undo("hang:" + String(u.id)), "6 + 6 = 12 fills step 1 (10)")


func test_bond_cap_40_per_run() -> void:
	var r: RunState = _run(2)
	var u: UnitData = cs.unit_by_id(&"knight_commander")
	assert_eq(r.add_bond(u, 35, "test"), 35)
	assert_eq(r.add_bond(u, 10, "test"), 5, "max 40 a run")
	assert_true(r.full_for_run(u))
	assert_eq(r.bond_steps.size(), 2, "hearts 1 (20) and 2 (40)")


func test_normal_bar_stops_at_20() -> void:
	var r: RunState = _run(2)
	var u: UnitData = cs.units.filter(func(x: UnitData) -> bool: return not x.is_romance())[0]
	assert_eq(r.add_bond(u, 30, "test"), 20)
	assert_true(BondRules.bar_full(r.dcfg, u, r.bond_total(u.id)))


func test_scout_shows_every_wave() -> void:
	var d: DayState = _day(2, 20)
	assert_true(d.buy(DayState.ROW_SCOUT))
	assert_eq(d.gold_now(), 16)
	assert_eq(d.scout_lines().size(), cs.config.fights_in_night(2))
	assert_true(d.scout_lines()[-1].begins_with("Big fight"))
	assert_false(d.buy(DayState.ROW_SCOUT), "once a day")


func test_preview_matches_the_real_night() -> void:
	var d: DayState = _day(3, 30)
	var o: NightOptions = d.start_night()
	var ns := NightState.new(cs, o)
	assert_eq(ns.night_effect, d.night_effect, "the dawn card's Night Effect is tonight's")
	assert_eq(ns.enemy_type, d.enemy_type)
	assert_eq(ns.tonight, d.dawn_units, "tonight's units match the day shop's list")
	for f: int in ns.waves.size():
		assert_eq(ns.waves[f].size(), d.preview.waves[f].size(), "Scout shows the real waves")


func test_start_night_carries_gold_and_logs_it() -> void:
	var d: DayState = _day(2, 30, 2, 30)
	d.run.gold_log.clear()
	d.run.gold_log.append(["start gold", 30, "test"])
	d.buy("b:treasury")
	d.buy(DayState.ROW_HEAL)
	var o: NightOptions = d.start_night()
	assert_eq(o.start_gold, 17)
	assert_eq(o.castle_health, 36)
	var ns := NightState.new(cs, o)
	assert_eq(ns.gold, 17 + 11, "carried gold + night pay")
	assert_eq(d.run.gold_log_total(), d.run.gold, "gold log adds up")


func test_full_run_flow_two_nights_and_bond_from_wins() -> void:
	var r: RunState = _run(1, 99)
	var ns: NightState = _play_night(r.night_options())
	var won: int = ns.results.filter(func(x: FightResult) -> bool: return x.won()).size()
	r.finish_night(ns)
	if ns.castle.is_fallen():
		assert_true(r.is_over())
		return
	assert_eq(r.phase, RunState.Phase.DAY)
	assert_eq(r.night, 2)
	assert_eq(r.fights_won, won)
	assert_eq(r.bond_this_run(&"knight_commander"), mini(40, won * 2), "partner +2 per win")
	assert_eq(r.gold, ns.gold, "gold carries into the day")
	assert_eq(r.gold_log_total(), r.gold, "gold log adds up over the run")
	var d := DayState.new(r)
	var o: NightOptions = d.start_night()
	assert_eq(o.night, 2)
	var ns2: NightState = _play_night(o)
	r.finish_night(ns2)
	assert_eq(r.gold_log_total(), r.purse(), "still adds up after night 2 (with the coffers)")


func test_events_only_from_run_3() -> void:
	for seed: int in range(1, 40):
		var d: DayState = _day(2, 30, 2, 40, seed)
		assert_null(d.event, "no events on run 2")
	var seen: int = 0
	for seed: int in range(1, 60):
		var d: DayState = _day(3, 30, 3, 40, seed)
		if d.event != null:
			seen += 1
	assert_between(seen, 15, 45, "about 50% of days")


func test_every_event_can_be_answered() -> void:
	var kinds: Dictionary[int, bool] = {}
	for seed: int in range(1, 400):
		var d: DayState = _day(2 + seed % 3, 40, 3, 40, seed)
		if d.event == null:
			continue
		d.run.bonds_start[&"knight_commander"] = 30
		kinds[d.event.kind] = true
		var gold0: int = d.gold_now()
		assert_true(d.choose_event(seed % 2), "%s answers" % d.event.id)
		assert_false(d.event_pending())
		assert_true(d.gold_now() <= gold0)
		var o: NightOptions = d.start_night()
		var ns := NightState.new(cs, o)
		assert_not_null(ns)
		assert_true(d.run.used_events.has(d.event.id))
	assert_gte(kinds.size(), 5, "most event kinds show up over many seeds")


func test_merchant_and_quiet_word_effects() -> void:
	var r: RunState = _run(3)
	r.night = 3
	r.phase = RunState.Phase.DAY
	r.gold = 40
	var d := DayState.new(r)
	d.event = dc.event(&"travelling_merchant")
	d.event_text = d._event_words(d.event)
	assert_true(d.choose_event(0))
	assert_eq(d.gold_now(), 31)
	assert_eq(d.night_options().start_level, 6, "+1 start level tonight")
	var d2 := DayState.new(r)
	d2.event = dc.event(&"a_quiet_word")
	d2.event_text = d2._event_words(d2.event)
	assert_true(d2.choose_event(1))
	assert_eq(d2.night_options().free_rerolls, 1)
	d2.start_night()
	assert_eq(r.bond_total(&"knight_commander"), 5, "+5 bond")


func test_day_save_replays() -> void:
	var d: DayState = _day(2, 50, 2, 30)
	d.buy("b:treasury")
	d.buy(DayState.ROW_HEAL)
	d.buy("hang:knight_commander")
	d.undo(DayState.ROW_HEAL)
	var again: DayState = DayState.restore(d.run, JSON.parse_string(JSON.stringify(d.to_dict())))
	assert_eq(again.gold_now(), d.gold_now())
	assert_eq(again.buys.size(), d.buys.size())


func test_run_state_round_trip() -> void:
	var r: RunState = _run(2)
	r.buildings[&"chapel"] = 1
	r.add_bond(cs.unit_by_id(&"court_mage"), 7, "night 1")
	r.gold_log.append(["Scout", -4, "day 2"])
	var back: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(r.to_dict()))
	assert_eq(back.level_of(&"chapel"), 1)
	assert_eq(back.bond_total(&"court_mage"), 7)


func test_tonight_text_lines_are_short() -> void:
	for b: BuildingData in dc.buildings:
		for t: String in b.level_text:
			assert_lte(t.length(), 60, "%s: max 60 characters" % b.id)
	var d: DayState = _day(2, 60)
	for row: Dictionary in d.castle_rows() + d.unit_rows(true):
		assert_lte(str(row["tonight"]).length(), 60, str(row.get("title", row.get("unit", ""))))


func test_voiced_lines_copy_matches_tools() -> void:
	var src: String = ProjectSettings.globalize_path("res://") + "tools/voice/lines.csv"
	if not FileAccess.file_exists(src):
		pass_test("tools/ not present")
		return
	assert_eq(FileAccess.get_file_as_string("res://writing/voiced_lines.csv"), FileAccess.get_file_as_string(src),
		"writing/voiced_lines.csv is a copy of tools/voice/lines.csv: copy it again after editing lines")


# ================================================================ M3 part 2: relics, chats, Heart 3

func test_run_1_relic_pick_is_1_of_2_from_the_simplest() -> void:
	var r: RunState = _run(1)
	r.offer_relics()
	assert_eq(r.relic_choices.size(), 2, "run 1: pick 1 of 2")
	for id: StringName in r.relic_choices:
		assert_true(dc.relic(id).run_1)
	var r2: RunState = _run(2)
	r2.offer_relics()
	assert_eq(r2.relic_choices.size(), 3, "later runs: 1 of 3")
	assert_true(r2.pick_relic(r2.relic_choices[0]))
	if r2.relics.is_empty():   # War Drums / Crest: the trait step
		assert_true(r2.pick_relic(r2.relic_choices[0]))
	r2.offer_relics()
	assert_false(r2.relic_choices.has(r2.relics[0]), "never a relic you have")


func test_relics_change_the_night() -> void:
	var r: RunState = _run(2)
	r.relics.assign([&"battle_standard", &"whetstones", &"mana_crystals", &"old_bell"])
	var o: NightOptions = r.night_options()
	var ns := NightState.new(cs, NightOptions.from_dict(o.to_dict()))
	var pl: Array[UnitPlacement] = ns.placements()
	assert_false(pl.is_empty())
	var top: int = 0
	for p: UnitPlacement in pl:
		top = maxi(top, p.data.cost)
	var extra: int = 0
	for p: UnitPlacement in pl:
		var want: int = 100
		if p.data.cost == top and extra == 0:
			want = 200
			extra += 1
		assert_eq(p.bonus(Stat.Kind.HEALTH), want, "Battle Standard +10% health, +10% more on the highest-cost unit")
	assert_eq(pl[0].bonus(Stat.Kind.ATTACK), 100, "Whetstones +10% attack")
	assert_gte(pl[0].start_mana, 10, "Mana Crystals +10 mana")
	var lost := FightResult.new()
	lost.outcome = FightResult.Outcome.LOSS_WIPED
	lost.threat_alive = 3
	assert_eq(ns.castle.after_fight(lost, 1, false), 3, "Old Bell: 1 + 3 - 1")


func test_night_end_offers_a_relic_except_after_night_4() -> void:
	var r: RunState = _run(1, 99)
	var ns: NightState = _play_night(r.night_options())
	r.finish_night(ns)
	if not r.is_over():
		assert_eq(r.relic_choices.size(), 2)
	var r4: RunState = _run(2, 5)
	r4.night = 4
	r4.phase = RunState.Phase.NIGHT
	var ns4: NightState = _play_night(r4.night_options())
	r4.finish_night(ns4)
	assert_true(r4.relic_choices.is_empty(), "no relic after the last night")


func test_heart_3_needs_its_challenge() -> void:
	var r: RunState = _run(2)
	var isolde: UnitData = cs.unit_by_id(&"knight_commander")
	r.bonds_start[isolde.id] = 70
	assert_eq(r.open_stage(isolde), 2, "70 points but no challenge: heart 3 waits")
	r.heart3_done.append(isolde.id)
	assert_eq(r.open_stage(isolde), 3)


func test_dawn_order_partner_heart_first_then_steps() -> void:
	var r: RunState = _run(2)
	r.bonds_start[&"knight_commander"] = 25
	var normal: Array[UnitData] = cs.units.filter(func(u: UnitData) -> bool: return not u.is_romance())
	r.bonds_start[normal[0].id] = 12
	r.bonds_start[normal[1].id] = 20
	var seen := PackedStringArray()
	var q: PackedStringArray = ChatBook.dawn_queue(r, seen)
	assert_eq(q, PackedStringArray(["chat_knight_commander_heart1"]), "the partner's heart plays alone")
	seen.append(q[0])
	q = ChatBook.dawn_queue(r, seen)
	assert_eq(q.size(), 2, "then up to 2 step chats")
	for k: String in q:
		assert_true(k.contains("_step"))
		assert_false(ChatBook.view(k, cs).is_empty())


func test_every_open_chat_has_words() -> void:
	for u: UnitData in cs.units:
		for st: int in range(1, ChatBook.stage_count(u, dc.config) + 1):
			var v: Dictionary = ChatBook.view(ChatBook.key(u, dc.config, st), cs)
			assert_false(v.is_empty(), "%s stage %d is written" % [u.id, st])
			if not v.is_empty():
				assert_false(str(v["text"]).contains("ADULT SCENE"), "no adult placeholder in the base game")


func test_night_bond_preview_matches_what_the_night_gives() -> void:
	var r: RunState = _run(1, 99)
	var ns: NightState = _play_night(r.night_options())
	var preview: Dictionary = r.night_bond(ns, ns.results.size())
	r.finish_night(ns)
	for id: StringName in preview:
		assert_eq(r.bond_this_run(id), preview[id], String(id))
