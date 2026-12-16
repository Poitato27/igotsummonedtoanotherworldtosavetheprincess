## Helpers for the fight tests: load content and build small fights by hand.
class_name FightTestKit
extends RefCounted

static var _content: ContentSet
static var _run1: ContentSet


static func content() -> ContentSet:
	if _content == null:
		_content = load("res://data/m1_content.tres")
	return _content


static func unit(id: StringName) -> UnitData:
	return content().unit_by_id(id)


static func enemy(id: StringName) -> UnitData:
	for u: UnitData in content().enemy_templates:
		if u.id == id:
			return u
	return null


static func etype(id: StringName) -> EnemyTypeData:
	return content().enemy_type_by_id(id)


static func h(col: int, row: int) -> int:
	return Hex.index(Vector2i(col, row))


static func setup(player: Array[UnitPlacement], enemies: Array[UnitPlacement], enemy_type: StringName = &"") -> FightSetup:
	var s := FightSetup.new()
	s.config = content().config
	s.player = player
	s.enemies = enemies
	s.enemy_type = etype(enemy_type) if enemy_type != &"" else null
	s.rng_seed = 42
	s.record_events = true
	return s


static func place(data: UnitData, col: int, row: int, star: int = 1) -> UnitPlacement:
	return UnitPlacement.new(data, star, h(col, row))


## The run-1 data (M2a): 18 units, 8 traits, Night Effects, Midnight Bonuses.
static func run1() -> ContentSet:
	if _run1 == null:
		_run1 = load("res://data/run1_content.tres")
	return _run1


static func r1(id: StringName) -> UnitData:
	return run1().unit_by_id(id)


## A night for tests: one of the M2a setups (0-2), a fixed seed, no Night Effect unless asked.
static func night(setup_index: int = 0, run_seed: int = 99, partner: StringName = &"knight_commander", effect: StringName = NightOptions.NONE, enemy: StringName = &"shieldwall") -> NightState:
	var o := NightOptions.setup(setup_index)
	o.run_seed = run_seed
	o.partner = partner
	o.night_effect = effect
	o.enemy_type = enemy
	return NightState.new(run1(), o)


## Puts a fresh copy straight into the shop (for tests that need a given unit).
static func stock(ns: NightState, slot: int, id: StringName) -> void:
	var d: UnitData = run1().unit_by_id(id)
	if ns.shop[slot] != null:
		ns.copies_left[ns.shop[slot].id] += 1
	ns.copies_left[id] -= 1
	ns.shop[slot] = d


## A simple bot for property and replay tests: random legal actions, then Ready.
static func play_random_night(ns: NightState, rng: Pcg32) -> void:
	while not ns.is_over():
		for i: int in 10:
			match rng.bounded(6):
				0, 1, 2:
					ns.buy(rng.bounded(5))
				3:
					ns.reroll()
				4:
					ns.sell(NightState.Zone.BENCH, rng.bounded(9))
				5:
					ns.level_up()
		for b: int in 9:
			if ns.bench[b] != null and ns.board.size() < ns.board_limit():
				for h: int in range(28, 56):
					if not ns.board.has(h):
						ns.move(NightState.Zone.BENCH, b, NightState.Zone.BOARD, h)
						break
		var s: FightSetup = ns.ready_up()
		if s == null:
			s = ns.ready_up()
		ns.finish_fight(CombatSim.new(s).run())
