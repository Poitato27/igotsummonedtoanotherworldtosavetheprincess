## Saving a run (GDD section 10): save after every action, load to the same screen with the same shop
## and the same fights. Boons after the night 5 boss. Renown paid at run end.
extends GutTest

const TEST_PATH := "user://test_run.json"
const TEST_PROFILE := "user://test_profile_run.json"


func after_each() -> void:
	RunSave.delete(TEST_PATH)
	RunSave.delete(TEST_PROFILE)


func _content() -> ContentSet:
	return FightKit.content()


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


func _reload(run: RunState) -> RunState:
	RunSave.save(run, TEST_PATH)
	return RunSave.load_run(_content(), TEST_PATH)


func test_day_round_trip() -> void:
	var run := RunState.new(_content(), 4242, &"maren", RunState.STORY)
	_play(run, 13)
	assert_true(run.is_day(), "night 0 and two nights done: it's day")
	var loaded: RunState = _reload(run)
	assert_not_null(loaded)
	assert_eq(loaded.to_dict(), run.to_dict())
	assert_true(loaded.is_day())
	assert_eq(loaded.advisor, &"maren")
	assert_true(loaded.story_mode())
	assert_eq(loaded.difficulty, RunState.STORY)
	assert_eq(loaded.enemy_type_for(5), run.enemy_type_for(5), "same night map from the seed")
	assert_eq(loaded.boss_for(5), run.boss_for(5))


func test_prep_round_trip_keeps_the_shop() -> void:
	var run := RunState.new(_content(), 777, &"isolde")
	_play(run, 7)
	var ns: NightState = run.night_state
	assert_not_null(ns, "mid night")
	RunBot.prep(ns)
	ns.toggle_lock()
	var loaded: RunState = _reload(run)
	assert_eq(loaded.to_dict(), run.to_dict())
	var lns: NightState = loaded.night_state
	assert_not_null(lns)
	assert_eq(lns.fight, ns.fight)
	assert_eq(lns.shop, ns.shop, "same shop cards")
	assert_true(lns.locked)
	# A reroll after loading gives the same new shop.
	run.gold += 10
	loaded.gold += 10
	ns.reroll()
	lns.reroll()
	assert_eq(lns.shop, ns.shop, "same reroll")
	assert_eq(loaded.pool.left, run.pool.left)


func test_loaded_run_plays_the_same_next_fight() -> void:
	var run := RunState.new(_content(), 31337, &"isolde")
	_play(run, 12)
	RunBot.prep(run.night_state)
	var loaded: RunState = _reload(run)
	var a: FightResult = CombatSim.new(run.night_state.start_fight()).run()
	var b: FightResult = CombatSim.new(loaded.night_state.start_fight()).run()
	assert_eq(b.event_hash, a.event_hash, "same fight hash")
	assert_eq(b.outcome, a.outcome)
	run.night_state.finish_fight(a)
	loaded.night_state.finish_fight(b)
	assert_eq(loaded.to_dict(), run.to_dict())


func test_loaded_run_plays_out_the_same() -> void:
	var run := RunState.new(_content(), 9001, &"isolde")
	_play(run, 8)
	var loaded: RunState = _reload(run)
	_play(run, 60)
	_play(loaded, 60)
	assert_eq(loaded.to_dict(), run.to_dict(), "the whole rest of the run plays the same")


func test_no_save_and_broken_save() -> void:
	assert_null(RunSave.load_run(_content(), TEST_PATH))
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{oops")
	f.close()
	assert_null(RunSave.load_run(_content(), TEST_PATH))


func test_finished_run_does_not_load() -> void:
	var run := RunState.new(_content(), 5, &"isolde")
	run._finish(false)
	RunSave.save(run, TEST_PATH)
	assert_null(RunSave.load_run(_content(), TEST_PATH))


# ---------------------------------------------------------------- boons

func test_boon_data_loads() -> void:
	var all: Array[BoonData] = BoonSet.default().boons
	assert_gte(all.size(), 8)
	var ids: Dictionary = {}
	for b: BoonData in all:
		assert_ne(b.id, &"")
		assert_ne(b.text, "")
		assert_false(ids.has(b.id), "ids are unique")
		ids[b.id] = true


func test_boon_choices_are_three_new_ones_and_fixed_by_seed() -> void:
	var run := RunState.new(_content(), 12, &"isolde")
	var c: Array[BoonData] = run.boon_choices()
	assert_eq(c.size(), 3)
	assert_ne(c[0], c[1])
	assert_ne(c[1], c[2])
	assert_ne(c[0], c[2])
	assert_eq(RunState.new(_content(), 12, &"isolde").boon_choices(), c, "same seed, same pick")
	run.add_boon(c[0].id)
	assert_false(run.boon_choices().has(c[0]), "never offers one you have")


func test_beating_the_night_5_boss_gives_a_boon_pick() -> void:
	var run := RunState.new(_content(), 3, &"isolde")
	run.night = 5
	var ns: NightState = run.start_night()
	ns.fight = 5
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	ns.finish_fight(r)
	assert_true(run.boon_pending)
	assert_true(run.is_day())
	var loaded: RunState = _reload(run)
	assert_true(loaded.boon_pending, "saved")
	var id: StringName = loaded.boon_choices()[0].id
	assert_true(loaded.add_boon(id))
	assert_false(loaded.boon_pending)
	assert_eq(_reload(loaded).boons, [id] as Array[StringName], "boons are saved")


func test_boons_hook_into_fights_gold_and_castle() -> void:
	var run := RunState.new(_content(), 8, &"isolde")
	var g: int = run.gold
	run.add_boon(&"war_chest")
	assert_eq(run.gold, g + 15)
	run.castle_health = 40
	run.add_boon(&"stone_walls")
	assert_eq(run.castle_max, 70)
	assert_eq(run.castle_health, 50)
	var ns: NightState = run.start_night()
	var lose: int = ns.gold_if_lose()
	run.add_boon(&"hard_lessons")
	assert_eq(ns.gold_if_lose(), lose + 2)
	run.add_boon(&"sharp_steel")
	run.board[Hex.index(Vector2i(3, 5))] = OwnedUnit.new(_content().unit_by_id(&"hilde"), 1, 1)
	var s: FightSetup = ns.start_fight()
	assert_eq(s.player[0].bonus(Stat.Kind.ATTACK), 50)
	run.add_boon(&"knights_oath")
	var knight: UnitData = null
	for u: UnitData in _content().units:
		if u.has_trait(&"knight"):
			knight = u
			break
	run.board.clear()
	run.board[Hex.index(Vector2i(3, 5))] = OwnedUnit.new(knight, 1, 1)
	assert_eq(ns.start_fight().player[0].start_mana, 20)


# ---------------------------------------------------------------- renown

func test_run_end_pays_renown_into_the_profile() -> void:
	var p := Profile.load_or_new(TEST_PROFILE)
	p.renown = 10
	var run := RunState.new(_content(), 99, &"isolde")
	_play(run, 12)
	run._finish(false)
	var earned: int = run.renown_earned()
	assert_gt(earned, 0)
	p.add_run(run)
	var q := Profile.load_or_new(TEST_PROFILE)
	assert_eq(q.renown, 10 + earned)
	assert_eq(q.runs_played, 1)
	assert_eq(q.runs_won, 0)
