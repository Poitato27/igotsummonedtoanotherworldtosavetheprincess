## Review round 1 fixes in the run, the castle and saving: the Loan, building levels that each do
## something, Train recruit's price and copies, Banners in the traits list, the boon before the day,
## castle level 4, Renown rows, the play log, a fight in progress on Continue, safe saves, settings,
## one save per action, and the economy numbers in data.
extends GutTest

const ALL: Array[StringName] = [&"keep", &"barracks", &"bank", &"training_field", &"walls", &"great_hall",
		&"kitchens", &"armory", &"watchtower", &"chapel", &"war_room", &"gatehouse"]
const TEST_RUN := "user://test_meta_run.json"
const TEST_PROFILE := "user://test_meta_profile.json"
const TEST_SETTINGS := "user://test_meta_settings.json"
const TEST_FILE := "user://test_meta_safe.json"


func after_each() -> void:
	for p: String in [TEST_RUN, TEST_PROFILE, TEST_SETTINGS, TEST_FILE]:
		SafeFile.delete(p)


func _content() -> ContentSet:
	return FightKit.content()


## A run on the day before night 1 with every building at `level` and castle level 3.
func _run(level: int = 3, seed: int = 11) -> RunState:
	var run := RunState.new(_content(), seed, &"isolde")
	run.skip_first_night()
	var levels: Dictionary = {}
	for id: StringName in ALL:
		levels[id] = mini(level, Castle.by_id(id).max_level())
	run.use_castle(levels, 3)
	run.gold = 500
	return run


func _unit(cost: int, i: int = 0) -> UnitData:
	return _content().units_of_cost(cost)[i]


func _win() -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	return r


func _profile() -> Profile:
	var p := Profile.new()
	p.path = TEST_PROFILE
	return p


## Plays fights with the bot until `fights` fights are done (or the run ends). Stops in a prep.
func _play(run: RunState, fights: int) -> void:
	var done: int = 0
	while not run.is_over() and done < fights:
		if run.night_state == null:
			RunBot._day(run)
			run.start_night()
		var ns: NightState = run.night_state
		RunBot.prep(ns)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		ns.finish_fight(CombatSim.new(setup).run())
		done += 1


# ---------------------------------------------------------------- R1-RULES-C17: the Loan

func test_unpaid_loan_carries_to_the_next_dawn() -> void:
	var run := _run()
	assert_true(run.buy_day(&"loan"))
	assert_eq(run.loan_due, 20)
	assert_eq(CastleBuys._why_not(run, CastleBuys._data(&"loan")), "Bought for tonight")
	run.gold = 0
	run._end_night()   # dawn of night 2: income 5, all of it goes to the loan
	assert_eq(run.gold, 0)
	assert_eq(run.loan_due, 15, "the 15 you couldn't pay is still owed")
	assert_eq(int(run.ledger["loan"]), 5, "the day ledger shows what was paid back")
	run.gold = 100
	run._end_night()
	assert_eq(run.loan_due, 0)
	assert_eq(run.gold, 100 + 6 - 15)
	assert_ne(CastleBuys._why_not(run, CastleBuys._data(&"loan")), "Pay back your last loan first")


func test_no_new_loan_while_one_is_owed() -> void:
	var run := _run()
	run.loan_due = 4
	assert_eq(CastleBuys._why_not(run, CastleBuys._data(&"loan")), "Pay back your last loan first")


# ---------------------------------------------------------------- R1-RULES-C18, R1-META-D4/D19: levels

func test_every_level_does_something() -> void:
	for b: BuildingData in Castle.all():
		for t: String in b.level_texts:
			assert_false(t.contains("Nothing new"), "%s: %s" % [b.id, t])
		for i: int in range(1, b.level_texts.size()):
			assert_ne(b.level_texts[i], b.level_texts[i - 1], "%s level %d" % [b.id, i + 1])
		for bd: BuyData in b.buys:
			for l: int in [1, 2, 3]:
				assert_false(bd.text_at(l).contains("{"), "%s level %d: %s" % [bd.id, l, bd.text_at(l)])


func test_barracks_level_3_copies_a_3_cost() -> void:
	var run := _run(3)
	var u: UnitData = _unit(3)
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(u, 1, 3)
	run.night = 6
	run.start_night()
	assert_not_null(run.last_guard)
	assert_eq(run.last_guard.data, u, "level 3: a copy of a 3-cost unit you own")
	var run2 := _run(2)
	run2.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(u, 1, 3)
	run2.night = 6
	run2.start_night()
	assert_not_null(run2.last_guard)
	assert_ne(run2.last_guard.data, u, "level 2: only 1- and 2-costs")
	assert_lte(run2.last_guard.data.cost, 2)


func test_gatehouse_and_war_room_levels() -> void:
	var gate: BuyData = CastleBuys._data(&"open_gate")
	var plan: BuyData = CastleBuys._data(&"battle_plan")
	var r1 := _run(1)
	var r2 := _run(2)
	var r3 := _run(3)
	assert_eq(CastleBuys.wait_for(r1, gate), 2)
	assert_eq(CastleBuys.wait_for(r2, gate), 2)
	assert_eq(CastleBuys.wait_for(r3, gate), 1, "Gatehouse level 3: Open the gate waits 1 night")
	assert_eq(CastleBuys.wait_for(r1, plan), 3)
	assert_eq(CastleBuys.wait_for(r2, plan), 2, "War Room level 2: Battle plan rests 2 nights")
	assert_true(r2.buy_day(&"battle_plan"))
	assert_eq(r2.team_size(), r2.team_size_for(1) + 1)
	assert_true(r3.buy_day(&"battle_plan"))
	assert_eq(r3.team_size(), r3.team_size_for(1) + 1, "War Room level 3: still one extra unit")
	assert_true(r1.buy_day(&"trader"))
	assert_eq(r1.start_night().free_rerolls, 3)
	assert_true(r2.buy_day(&"trader"))
	r2.night_state = null
	assert_eq(r2.start_night().free_rerolls, 5, "Gatehouse level 2: 5 free rerolls")


## War Room level 3: the extra unit from Battle plan starts each fight with full mana; the others don't.
func test_war_room_level_3_extra_unit_full_mana() -> void:
	for lvl: int in [2, 3]:
		var run := _run(lvl)
		assert_true(run.buy_day(&"battle_plan"))
		var ns: NightState = run.start_night()
		var x: int = 0
		while ns.on_board_count() < run.team_size() and x < 40:
			x += 1
			var u: UnitData = _unit(1, x % 3)
			var hexes: Array = []
			for c: int in Hex.COLS:
				for r: int in range(4, 8):
					var h: int = Hex.index(Vector2i(c, r))
					if not run.board.has(h):
						hexes.append(h)
			run.board[hexes[0]] = OwnedUnit.new(u, 1, 1)
		var s: FightSetup = ns.start_fight()
		var full: int = 0
		for i: int in s.player.size():
			if s.player[i].start_mana >= CastleBuys.BATTLE_PLAN_MANA:
				full += 1
				assert_eq(i, s.player.size() - 1, "the extra one is last in board order")
		assert_eq(full, 1 if lvl == 3 else 0, "level %d" % lvl)


func test_archers_shot_only_first_wave_at_every_level() -> void:
	var with3 := _run(3, 5)
	var none3 := _run(3, 5)
	assert_true(with3.buy_day(&"archers_shot"))
	var a: NightState = with3.start_night()
	var b: NightState = none3.start_night()
	assert_eq(a.ghost_wave().size(), b.ghost_wave().size() - 1, "first wave")
	a.fight = 2
	b.fight = 2
	assert_eq(a.ghost_wave().size(), b.ghost_wave().size(), "only the first wave, even at Watchtower level 3")
	a.fight = 3
	b.fight = 3
	assert_eq(a.ghost_wave().size(), b.ghost_wave().size(), "not the third")
	var with2 := _run(2, 5)
	var none2 := _run(2, 5)
	assert_true(with2.buy_day(&"archers_shot"))
	var c: NightState = with2.start_night()
	var d: NightState = none2.start_night()
	c.fight = 2
	d.fight = 2
	assert_eq(c.ghost_wave().size(), d.ghost_wave().size(), "level 2: only the first wave")


func test_feast_drill_and_banner_level_3() -> void:
	var run := _run(3)
	run.castle_health = 40
	assert_true(run.buy_day(&"feast"))
	assert_eq(run.castle_health, 40 + EconomyConfig.main().feast_heal, "Kitchens level 3: the Feast heals the castle")
	var run2 := _run(2)
	run2.castle_health = 40
	assert_true(run2.buy_day(&"feast"))
	assert_eq(run2.castle_health, 40)
	var d3 := _run(3)
	d3.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(1), 1, 1)
	assert_true(d3.buy_day(&"drill"))
	assert_eq(d3.start_night().start_fight().player[0].start_mana, EconomyConfig.main().drill_mana, "Training Field level 3")
	var d2 := _run(2)
	d2.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(_unit(1), 1, 1)
	assert_true(d2.buy_day(&"drill"))
	assert_eq(d2.start_night().start_fight().player[0].start_mana, 0)
	# Banner: twice at Armory level 2, three times at level 3.
	for lvl: int in [2, 3]:
		var r := _run(lvl)
		var bought: int = 0
		for i: int in 4:
			if r.buy_day(&"banner", r.content.traits[i].id):
				bought += 1
			r._end_night()
			r.gold = 500
		assert_eq(bought, lvl, "Banners at Armory level %d" % lvl)
	var one := _run(2)
	assert_true(one.buy_day(&"banner", one.content.traits[0].id))
	one._end_night()
	assert_false(one.buy_day(&"banner", one.content.traits[0].id), "one Banner a trait")


func test_dinner_gives_every_heroine_bond() -> void:
	var keep: Profile = Game.profile
	var keep_run: RunState = Game.run
	Game.profile = _profile()
	var run := _run(3)
	var a: UnitData = _content().unit_by_id(&"isolde")
	var b: UnitData = _content().unit_by_id(&"maren")
	var other: UnitData = _content().unit_by_id(&"tobin")
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(a, 1, a.cost)
	run.bench[0] = OwnedUnit.new(b, 1, b.cost)
	run.bench[1] = OwnedUnit.new(b, 1, b.cost)
	run.bench[2] = OwnedUnit.new(other, 1, other.cost)
	assert_eq(_line(run, &"dinner").price, 8)
	assert_true(run.buy_day(&"dinner"))
	assert_eq(EconomyConfig.main().dinner_bond, 4)
	assert_false(run.bond_due.has(other.id), "Dinner is for heroines")
	assert_eq(int(run.bond_due.get(b.id, 0)), EconomyConfig.main().dinner_bond)
	Game.run = run
	Game._pay_bond_due()
	assert_true(run.bond_due.is_empty())
	assert_eq(Bond.bond_of(Game.profile, a.id), EconomyConfig.main().dinner_bond)
	assert_eq(Bond.bond_of(Game.profile, b.id), EconomyConfig.main().dinner_bond, "copies count once")
	run._end_night()
	assert_null(_line(run, &"dinner"), "once a run")
	assert_null(_line(_run(2), &"dinner"), "Great Hall level 3 only")
	Game.profile = keep
	Game.run = keep_run


func _line(run: RunState, id: StringName) -> DayBuy:
	for b: DayBuy in run.ready_to_buy():
		if b.id == id:
			return b
	return null


# ---------------------------------------------------------------- R1-RULES-D15 (b): Champion bond

func test_champion_gets_bond_for_every_night_she_fights() -> void:
	var run := _run(2)
	var her: UnitData = _content().unit_by_id(&"isolde")
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(her, 1, her.cost)
	assert_true(run.buy_day(&"champion", her.id))
	var ns: NightState = run.start_night()
	for i: int in 5:
		ns.start_fight()
		ns.finish_fight(_win())
	assert_eq(int(run.bond_due.get(her.id, 0)), 1, "one night, one bond")
	run.board.clear()
	ns = run.start_night()
	for i: int in 5:
		ns.start_fight()
		ns.finish_fight(_win())
	assert_eq(int(run.bond_due.get(her.id, 0)), 1, "no bond for a night she sat out")
	var keep: Profile = Game.profile
	var keep_run: RunState = Game.run
	Game.profile = _profile()
	Game.run = run
	Game._pay_bond_due()
	assert_eq(Bond.bond_of(Game.profile, her.id), 1)
	assert_true(run.bond_due.is_empty())
	Game.profile = keep
	Game.run = keep_run


# ---------------------------------------------------------------- R1-RULES-C19: Train recruit

func test_train_recruit_price_and_copies_match_a_2_star() -> void:
	var run := _run(2)
	var u: UnitData = _unit(2, 1)
	var o := OwnedUnit.new(u, 1, u.cost)
	run.pool.take(u)
	run.bench[3] = o
	var left: int = run.pool.count(u)
	assert_true(run.buy_day(&"train_recruit", o))
	assert_eq(o.star, 2)
	assert_eq(o.paid, 3 * u.cost, "worth what a 2-star made from 3 copies is worth")
	assert_eq(run.pool.count(u), left - 2)
	run.start_night()
	var g: int = run.gold
	var in_pool: int = run.pool.count(u)
	assert_true(run.night_state.sell(NightState.Zone.BENCH, 3))
	assert_eq(run.gold, g + 3 * u.cost)
	assert_eq(run.pool.count(u), in_pool + 3, "all 3 copies back")


func test_train_recruit_with_one_copy_left() -> void:
	var run := _run(2)
	var u: UnitData = _unit(2, 1)
	var o := OwnedUnit.new(u, 1, u.cost)
	run.bench[3] = o
	run.pool.left[u.id] = 1
	assert_true(run.buy_day(&"train_recruit", o))
	assert_eq(o.paid, 2 * u.cost)
	assert_eq(o.copies(), 2, "it stands for the 2 copies really taken")
	assert_eq(run.pool.count(u), 0)
	run.start_night()
	var in_pool: int = run.pool.count(u)
	assert_true(run.night_state.sell(NightState.Zone.BENCH, 3))
	assert_eq(run.pool.count(u), in_pool + 2, "only the copies taken go back")
	var back: RunState = RunState.from_dict(_content(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.to_dict(), run.to_dict())


# ---------------------------------------------------------------- R1-HUD-C20: Banner in prep traits

func test_active_traits_count_banners_like_the_fight() -> void:
	var run := _run(2)
	var u: UnitData = _unit(1)
	var t: TraitData = u.traits[0]
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(u, 1, 1)
	var ns: NightState = run.start_night()
	var before: int = _count(ns, t)
	run.banners[t.id] = 1
	assert_eq(_count(ns, t), before + 1)
	var sim := CombatSim.new(ns.start_fight())
	assert_eq(int(sim.trait_counts.get(t.id, 0)), _count(ns, t), "prep and fight agree")


func _count(ns: NightState, t: TraitData) -> int:
	for d: Dictionary in ns.active_traits():
		if d["trait"] == t:
			return int(d["count"])
	return 0


# ---------------------------------------------------------------- R1-SAVE-C23: boon before the day

func test_back_to_the_wall_goes_to_the_boon_first() -> void:
	var keep: RunState = Game.run
	var run := _run(1)
	Game.run = run
	assert_eq(Game.route(Game.DAY), Game.DAY)
	run.boon_pending = true
	assert_eq(Game.route(Game.DAY), Game.BOON)
	assert_eq(Game.route(Game.CASTLE), Game.CASTLE)
	Game.run = keep


# ---------------------------------------------------------------- R1-RULES-D24: castle level 4

func test_story_win_does_not_open_castle_level_4() -> void:
	var p := _profile()
	p.castle_level = 3
	p.renown = 1000
	var story := RunState.new(_content(), 3, &"isolde", RunState.STORY)
	story._finish(true)
	p.add_run(story)
	assert_eq(p.runs_won, 1)
	assert_eq(p.normal_wins, 0)
	assert_false(Castle.raise_castle(p))
	var normal := RunState.new(_content(), 3, &"isolde", RunState.NORMAL)
	normal._finish(true)
	p.add_run(normal)
	assert_eq(p.normal_wins, 1)
	assert_true(Castle.raise_castle(p))
	# An old profile without normal_wins: a win that opened difficulty 1 was on Normal.
	var old := Profile.new()
	old.from_dict({"runs_won": 1, "difficulty_open": 1})
	assert_eq(old.normal_wins, 1)
	old.from_dict({"runs_won": 1, "difficulty_open": 0})
	assert_eq(old.normal_wins, 0)


# ---------------------------------------------------------------- R1-META-W22: Renown rows

func test_renown_rows_add_up() -> void:
	for diff: int in [RunState.STORY, 0, 1, 3, 5]:
		for won: bool in [false, true]:
			var r := RunState.new(_content(), 9, &"isolde", diff)
			r.night = 7
			r.fights_won = 23
			r._finish(won)
			var sum: int = 0
			for row: Dictionary in r.renown_rows():
				sum += int(row["value"])
				assert_ne(String(row["label"]), "")
			assert_eq(sum, r.renown_earned())
			var base: int = 8 * r.nights_survived() + 23 + (30 if won else 0)
			var want: int = base * (100 + 15 * diff) / 100 if diff > 0 else base
			assert_eq(r.renown_earned(), want, "same Renown as before")
			var has_level_row: bool = r.renown_rows().any(func(row: Dictionary) -> bool: return row["id"] == &"difficulty")
			assert_eq(has_level_row, diff > 0)


# ---------------------------------------------------------------- R1-SAVE-D21: play log

func test_play_log_records_every_night() -> void:
	var run := RunState.new(_content(), 4242, &"maren")
	_play(run, 13)
	assert_eq(run.night_log.size(), 3, "night 0, 1 and 2")
	var played: int = 0
	for e: Dictionary in run.night_log:
		played += int(e["wins"]) + int(e["losses"])
		assert_ne(String(e["enemy"]), "")
	assert_eq(played, 13)
	assert_eq(run.night_log[2]["modifiers"].size(), run.modifiers_for(2).size())
	assert_eq(run.night_log[2]["kind"], String(run.night_kind(2)))
	assert_true(run.is_day())
	run.gold = 100
	assert_true(run.buy_day(&"savings"))
	run.start_night()
	assert_true(run.log_entry_for(3)["buys"].has("Savings"), "the day's buys go on the next night")
	RunSave.save(run, TEST_RUN)
	var back: RunState = RunSave.load_run(_content(), TEST_RUN)
	assert_eq(back.night_log, run.night_log)
	var p := _profile()
	run._finish(false)
	p.add_run(run)
	var q := Profile.load_or_new(TEST_PROFILE)
	assert_eq(q.last_run()["log"], run.night_log, "the profile keeps the last run's log")
	assert_eq(int(q.last_run()["renown"]), run.renown_earned())
	assert_eq(q.to_dict(), p.to_dict())


func test_night_5_boon_goes_on_the_log() -> void:
	var run := _run(1)
	run.night = 5
	run.start_night()
	run.boon_pending = true
	var id: StringName = run.boon_choices()[0].id
	assert_true(run.add_boon(id))
	assert_eq(run.log_entry_for(5)["boon"], BoonSet.default().by_id(id).display_name)


func test_hard_nights_are_known_from_the_start() -> void:
	var run := RunState.new(_content(), 1, &"isolde")
	assert_eq(run.hard_nights(), [3, 8] as Array[int])
	assert_eq(run.night_summary(8)["kind"], &"hard")
	assert_eq(int(run.night_summary(8)["modifier_count"]), 2)
	assert_eq(run.night_summary(5)["boss"], run.boss_for(5))


# ---------------------------------------------------------------- R1-RULES-C16: a fight in progress

func test_quit_in_a_fight_plays_the_same_fight_on_continue() -> void:
	var run := RunState.new(_content(), 31337, &"isolde")
	_play(run, 9)
	var ns: NightState = run.night_state
	RunBot.prep(ns)
	var setup: FightSetup = ns.start_fight()
	assert_true(ns.fight_started)
	RunSave.save(run, TEST_RUN)   # what Game saves before the fight plays
	# What the fight would have given if it had played to the end.
	var want: Dictionary = ns.finish_fight(CombatSim.new(setup).run())
	var after: RunState = run
	# Quit and Continue: the loaded run resolves it.
	var loaded: RunState = RunSave.load_run(_content(), TEST_RUN)
	assert_true(loaded.night_state.fight_started, "the save knows a fight was on")
	var out: Dictionary = loaded.night_state.resolve_started_fight()
	assert_false(out.is_empty())
	var got: Dictionary = out["result"]
	assert_eq(got["won"], want["won"])
	assert_eq(got["castle_damage"], want["castle_damage"])
	assert_eq(loaded.castle_health, after.castle_health, "no free retry")
	assert_eq(loaded.gold, after.gold)
	assert_false(loaded.night_state != null and loaded.night_state.fight_started)


func test_game_continue_resolves_the_fight() -> void:
	var keep_run: RunState = Game.run
	var keep_night: NightState = Game.night
	var keep_profile: Profile = Game.profile
	Game.profile = _profile()
	var run := RunState.new(_content(), 777, &"isolde")
	_play(run, 7)
	RunBot.prep(run.night_state)
	var fight_no: int = run.night_state.fight
	run.night_state.start_fight()
	Game.run = run
	Game.night = run.night_state
	Game._resolve_started_fight()
	assert_eq(int(Game.resumed_result.get("fight", 0)), fight_no)
	assert_true(Game.resumed_result.has("won"))
	assert_false(run.night_state != null and run.night_state.fight_started)
	assert_true(Game.continue_line().begins_with("Night") or Game.continue_line().begins_with("The day"))
	Game.resumed_result = {}
	Game.run = keep_run
	Game.night = keep_night
	Game.profile = keep_profile


# ---------------------------------------------------------------- R1-SAVE-C15: safe saves

func test_broken_save_falls_back_to_the_bak() -> void:
	assert_true(SafeFile.write_json(TEST_FILE, {"n": 1}))
	assert_true(SafeFile.write_json(TEST_FILE, {"n": 2}))
	assert_true(FileAccess.file_exists(TEST_FILE + ".bak"))
	assert_false(FileAccess.file_exists(TEST_FILE + ".tmp"), "the temp file was renamed")
	assert_eq(int(SafeFile.read_json(TEST_FILE)["n"]), 2)
	var f := FileAccess.open(TEST_FILE, FileAccess.WRITE)
	f.store_string("{\"n\": 3, broken")
	f.close()
	assert_eq(int(SafeFile.read_json(TEST_FILE)["n"]), 1, "the .bak, one save back")
	SafeFile.delete(TEST_FILE)
	assert_false(SafeFile.exists(TEST_FILE))
	assert_null(SafeFile.read_json(TEST_FILE))


func test_broken_profile_loads_the_bak() -> void:
	var p := _profile()
	p.renown = 77
	p.save()
	p.renown = 99
	p.save()
	var f := FileAccess.open(TEST_PROFILE, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	assert_eq(Profile.load_or_new(TEST_PROFILE).renown, 77, "not a new empty profile")


func test_run_save_delete_takes_the_bak_too() -> void:
	var run := _run(1)
	RunSave.save(run, TEST_RUN)
	RunSave.save(run, TEST_RUN)
	RunSave.delete(TEST_RUN)
	assert_false(RunSave.exists(TEST_RUN))
	assert_null(RunSave.load_run(_content(), TEST_RUN), "an ended run doesn't come back from its .bak")


# ---------------------------------------------------------------- R1-MENU-D9, R1-SAVE-C14: settings

func test_settings_save_and_load() -> void:
	var s := Settings.new()
	s.path = TEST_SETTINGS
	assert_true(s.auto_continue(), "after a fight: go on by itself by default (GDD section 5)")
	assert_eq(s.fight_speed(), 1.0)
	assert_true(s.set_value("fight_speed", 4.0))
	assert_true(s.set_value("text_size", "large"))
	assert_true(s.set_value("colorblind_rings", true))
	assert_true(s.set_value("reduced_motion", true))
	assert_true(s.set_value("auto_continue", false))
	assert_true(s.set_value("master_volume", 0.43))
	assert_false(s.set_value("no_such_key", 1))
	assert_false(s.set_value("fight_speed", 4.0), "unchanged")
	s.save()
	var t := Settings.load_or_new(TEST_SETTINGS)
	assert_eq(t.to_dict(), s.to_dict())
	assert_eq(t.fight_speed(), 4.0)
	assert_eq(t.text_size(), &"large")
	assert_gt(t.text_scale(), 1.0)
	assert_true(t.colorblind_rings())
	assert_true(t.reduced_motion())
	assert_false(t.auto_continue())
	assert_almost_eq(t.master_volume(), 0.4, 0.001)
	assert_ne(t.ring_color(true), Settings.new().ring_color(true))
	t.set_value("text_size", "huge")
	assert_eq(t.text_size(), &"normal", "unknown sizes fall back")
	t.set_value("fight_speed", 50.0)
	assert_eq(t.fight_speed(), 4.0)
	assert_false(t.adult_content() and not Settings.adult_pack_found())


func test_game_settings_and_text_scale() -> void:
	var keep: Settings = Game.settings
	var st := Settings.new()
	st.path = TEST_SETTINGS
	Game.settings = st
	var heard: Array[String] = []
	var cb := func(k: String) -> void: heard.append(k)
	Game.settings_changed.connect(cb)
	Game.fight_speed = 2.0
	assert_eq(Game.fight_speed, 2.0)
	assert_eq(heard, ["fight_speed"] as Array[String])
	Game.set_setting("text_size", "large")
	assert_gt(Period.text_scale, 1.0)
	assert_eq(Period.label("x", Period.BODY).get_theme_font_size("font_size"), Period.size(Period.BODY))
	assert_gt(Period.size(Period.BODY), Period.BODY)
	Game.set_setting("text_size", "normal")
	assert_eq(Period.size(Period.BODY), Period.BODY)
	assert_true(SafeFile.exists(TEST_SETTINGS), "saved on change")
	Game.settings_changed.disconnect(cb)
	Game.settings = keep


func test_settings_panel_builds() -> void:
	var p := SettingsPanel.new()
	add_child_autofree(p)
	await get_tree().process_frame
	assert_gte(p._rows.get_child_count(), 7, "speed, screen, sound, text size, rings, motion, after a fight")


# ---------------------------------------------------------------- R1-PERF-C26: one save per action

func test_saves_are_coalesced() -> void:
	var keep: RunState = Game.run
	var run := _run(1)
	Game.run = run
	Game._save_queued = false
	Game._on_run_changed()
	assert_true(Game._save_queued)
	Game._on_run_changed()
	Game._on_run_changed()
	assert_true(Game._save_queued, "one save waits for the end of the frame")
	Game._save_queued = false
	Game.run = keep


# ---------------------------------------------------------------- R1-CODE-C24: numbers in data

func test_economy_numbers_live_in_data() -> void:
	var e: EconomyConfig = EconomyConfig.main()
	assert_eq(e.resource_path, EconomyConfig.PATH)
	assert_eq(e.start_gold, 10)
	assert_eq(e.castle_health, 60)
	assert_eq(e.team_size, [3, 4, 5, 5, 6, 6, 7, 7, 8, 8] as Array[int])
	assert_eq(e.keep_prices, [15, 25, 40] as Array[int])
	assert_eq(e.gold_per_fight, 5)
	assert_eq(ShopPool.odds(4), [20, 27, 28, 18, 7])
	assert_eq(RunState.START_GOLD, e.start_gold)
	assert_eq(NightState.REROLL_PRICE, e.reroll_price)
	assert_eq(CastleBuys._data(&"loan").text_at(3), "You get %d gold now and pay back %d at the next dawn. What you can't pay then waits for the dawn after." % [e.loan_gold, e.loan_back])
	for m: NightModifierData in RunContent.default().modifiers:
		assert_false(m.rule_text.contains("{"), String(m.id))
		assert_ne(m.rule_text, "")
	var holy: NightModifierData = null
	for m: NightModifierData in RunContent.default().modifiers:
		if m.id == &"holy_night":
			holy = m
	assert_eq(holy.value, 250)
	assert_true(holy.rule_text.contains("%d%%" % holy.shown))
