## D17: same seed and setup = same fight, every time (event-log hash). CI runs this on Linux and Windows.
extends GutTest


func test_same_setup_same_hash() -> void:
	var cs: ContentSet = FightTestKit.content()
	for et: EnemyTypeData in cs.enemy_types:
		var a := NightRunner.new(cs, 2, 4242, et)
		var b := NightRunner.new(cs, 2, 4242, et)
		var rng := Pcg32.new(1, 1)
		var board: Array[UnitPlacement] = SimBoards.random_board(cs, 4, rng)
		var r1: FightResult = CombatSim.new(a.make_setup(board, true)).run()
		var r2: FightResult = CombatSim.new(b.make_setup(board, true)).run()
		assert_eq(r1.event_hash, r2.event_hash, String(et.id))
		assert_eq(r1.ticks, r2.ticks)


func test_locked_fight_hash() -> void:
	# One fixed fight. If this number changes, a fight rule changed: check it on purpose, then update it.
	var cs: ContentSet = FightTestKit.content()
	var nr := NightRunner.new(cs, 1, 12345, cs.enemy_type_by_id(&"raiders"))
	var me: Array[UnitPlacement] = [
		FightTestKit.place(cs.unit_by_id(&"squire"), 3, 4),
		FightTestKit.place(cs.unit_by_id(&"bowman"), 2, 6),
		FightTestKit.place(cs.unit_by_id(&"gate_warden"), 4, 5),
	]
	var r: FightResult = CombatSim.new(nr.make_setup(me, true)).run()
	gut.p("locked fight: outcome=%d ticks=%d hash=%d" % [r.outcome, r.ticks, r.event_hash])
	assert_eq(r.event_hash, LOCKED_HASH)


const LOCKED_HASH: int = -8662853655456750704


func test_bulk_runs_never_hang_and_end_by_the_clock() -> void:
	var cs: ContentSet = FightTestKit.content()
	for s: FightSetup in SimBoards.make_setups(cs, 40, 5):
		var r: FightResult = CombatSim.new(s).run()
		assert_ne(r.outcome, FightResult.Outcome.RUNNING)
		assert_lte(r.ticks, cs.config.max_ticks)
