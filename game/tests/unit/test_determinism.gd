## Same setup + same seed = same fight, every time and on every PC (GDD section 11).
## CI runs this on Linux and Windows, so a fight that plays out differently on one of them fails.
extends GutTest

## One fixed fight. If this number changes, a fight rule changed: check it on purpose, then update it.
const LOCKED_HASH: int = -8216884217940566165


func _locked_fight() -> FightResult:
	var me: Array[UnitPlacement] = [
		FightKit.place(&"isolde", 3, 4), FightKit.place(&"hilde", 2, 4), FightKit.place(&"maren", 3, 6),
		FightKit.place(&"nell", 1, 7), FightKit.place(&"elodie", 5, 6, 2),
	]
	var foes: Array[UnitPlacement] = [
		FightKit.place(&"roland", 3, 2), FightKit.place(&"tobin", 2, 3, 2), FightKit.place(&"dario", 4, 0),
		FightKit.place(&"kes", 1, 1), FightKit.place(&"tilly", 5, 1),
	]
	return CombatSim.new(FightKit.setup(me, foes, 12345)).run()


func test_locked_fight_hash() -> void:
	var r: FightResult = _locked_fight()
	gut.p("locked fight: outcome=%d ticks=%d hash=%d" % [r.outcome, r.ticks, r.event_hash])
	assert_eq(r.event_hash, LOCKED_HASH)


func test_same_setup_same_hash() -> void:
	assert_eq(_locked_fight().event_hash, _locked_fight().event_hash)


func test_fights_always_end_by_the_clock() -> void:
	var cs: ContentSet = FightKit.content()
	var rng := Pcg32.new(5, 1)
	for i: int in 40:
		var me: Array[UnitPlacement] = []
		var foes: Array[UnitPlacement] = []
		var used: Dictionary = {}
		for k: int in 6:
			var hm: int = 28 + rng.bounded(28)
			var hf: int = rng.bounded(28)
			if not used.has(hm):
				used[hm] = true
				me.append(UnitPlacement.new(cs.units[rng.bounded(20)], 1 + rng.bounded(2), hm))
			if not used.has(hf):
				used[hf] = true
				foes.append(UnitPlacement.new(cs.units[rng.bounded(20)], 1 + rng.bounded(2), hf))
		var r: FightResult = CombatSim.new(FightKit.setup(me, foes, i)).run()
		assert_ne(r.outcome, FightResult.Outcome.RUNNING)
		assert_lte(r.ticks, cs.config.max_ticks)
