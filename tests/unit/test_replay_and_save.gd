## GDD §8 saves and §8b input logs: options + the input log rebuild the exact same night.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _played(setup_index: int, seed_value: int) -> NightState:
	var ns: NightState = K.night(setup_index, seed_value, &"knight_commander", NightOptions.ROLL, NightOptions.ROLL)
	K.play_random_night(ns, Pcg32.new(seed_value, 9))
	return ns


func test_replay_rebuilds_the_same_night() -> void:
	for i: int in 6:
		var a: NightState = _played(i % 3, 500 + i)
		var save: Dictionary = SaveSystem.make_save(K.run1(), a)
		var b: NightState = SaveSystem.restore(K.run1(), save)
		assert_not_null(b, "replay %d" % i)
		if b == null:
			continue
		assert_eq(b.gold, a.gold)
		assert_eq(b.castle.castle_health, a.castle.castle_health)
		assert_eq(b.results.size(), a.results.size())
		for k: int in a.results.size():
			assert_eq(b.results[k].event_hash, a.results[k].event_hash, "fight %d hash" % (k + 1))
		assert_eq(b.gold_log, a.gold_log)


func test_save_survives_json() -> void:
	var a: NightState = _played(1, 77)
	var text: String = JSON.stringify(SaveSystem.make_save(K.run1(), a))
	var b: NightState = SaveSystem.restore(K.run1(), JSON.parse_string(text))
	assert_not_null(b)
	assert_eq(b.gold, a.gold)


func test_save_from_other_data_is_refused() -> void:
	var save: Dictionary = SaveSystem.make_save(K.run1(), K.night(0, 1))
	save["data_hash"] = "123"
	assert_null(SaveSystem.restore(K.run1(), save))


func test_closed_during_a_fight_replays_that_fight() -> void:
	var a: NightState = K.night(0, 31)
	a.buy(0)
	a.buy(1)
	var setup: FightSetup = a.ready_up()
	var b: NightState = SaveSystem.restore(K.run1(), SaveSystem.make_save(K.run1(), a))
	assert_not_null(b)
	assert_true(b.pending_fight, "the fight plays again")
	assert_eq(b.fight, 1)
	var again: FightSetup = b.ready_up()
	assert_eq(CombatSim.new(again).run().event_hash, CombatSim.new(setup).run().event_hash, "same board, same seed")


func test_log_has_timestamps_and_prep_times() -> void:
	var ns: NightState = K.night(0, 5)
	ns.clock_ms = 1000
	ns.mark("prep_start")
	ns.clock_ms = 31400
	ns.buy(0)
	ns.clock_ms = 43600
	var s: FightSetup = ns.ready_up()
	ns.finish_fight(CombatSim.new(s).run())
	assert_eq(int(ns.input_log[1]["t"]), 31400)
	assert_eq(ns.prep_seconds(), PackedInt32Array([43]))


func test_replay_ignores_settings() -> void:
	# Settings change look and feel only; the one that changes a night (auto-place) is in the options.
	var a: NightState = _played(0, 12)
	var st: Settings = Settings.current()
	var before: int = st.fight_speed
	st.fight_speed = 2
	st.auto_place = not st.auto_place
	var b: NightState = SaveSystem.restore(K.run1(), SaveSystem.make_save(K.run1(), a))
	st.fight_speed = before
	st.auto_place = not st.auto_place
	assert_eq(b.gold, a.gold)
	assert_eq(b.castle.castle_health, a.castle.castle_health)
