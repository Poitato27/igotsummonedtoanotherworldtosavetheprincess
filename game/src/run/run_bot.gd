## A simple bot that plays whole runs headless (balance checks and the bot test).
## Buys the best unit it can afford, fills the board, upgrades the Keep around nights 2 / 4 / 7.
class_name RunBot
extends RefCounted

const KEEP_NIGHTS: Array[int] = [2, 4, 7]


static func value(o: OwnedUnit) -> int:
	return o.data.cost * [1, 3, 9][o.star - 1]


## Plays one run to the end. Returns {"won", "night", "castle", "fights_won", "fights"}.
static func play_run(content: ContentSet, run_seed: int, max_fights: int = 200) -> Dictionary:
	var run := RunState.new(content, run_seed, &"isolde")
	var fights: int = 0
	while not run.is_over() and fights < max_fights:
		_day(run)
		var ns: NightState = run.start_night()
		while not ns.is_over() and fights < max_fights:
			prep(ns)
			var setup: FightSetup = ns.start_fight()
			setup.record_events = false
			var r: FightResult = CombatSim.new(setup).run()
			ns.finish_fight(r)
			fights += 1
	return {"won": run.won(), "night": run.night, "castle": run.castle_health, "fights_won": run.fights_won,
			"fights": fights, "over": run.is_over()}


static func _target_tier(night: int) -> int:
	var t: int = 1
	for n: int in KEEP_NIGHTS:
		if night >= n:
			t += 1
	return t


static func _day(run: RunState) -> void:
	if run.keep_tier < _target_tier(run.night):
		run.upgrade_keep()
	if run.castle_health < run.castle_max - 15 and run.gold >= run.repair_price() + 6:
		run.buy_day(&"repair")


static func _reserve(ns: NightState) -> int:
	var run: RunState = ns.run
	if run.keep_tier < _target_tier(run.night + 1) and ns.fight >= 4:
		return run.keep_price()
	return 0


static func prep(ns: NightState) -> void:
	var run: RunState = ns.run
	var rerolls: int = 0
	for guard: int in 40:
		_fill_board(ns)
		if _buy_best(ns):
			continue
		if rerolls < 4 and run.gold - _reserve(ns) >= ns.reroll_price() + 4:
			ns.reroll()
			rerolls += 1
			continue
		break
	_fill_board(ns)


static func _buy_best(ns: NightState) -> bool:
	var run: RunState = ns.run
	var best: int = -1
	var best_score: int = -1
	for i: int in ns.shop.size():
		var d: UnitData = ns.shop[i]
		if d == null or run.gold - d.cost < _reserve(ns):
			continue
		var owned: int = run._copies(d, 1).size()
		var score: int = d.cost * 10 + owned * 25
		if score > best_score:
			best_score = score
			best = i
	if best < 0:
		return false
	var d: UnitData = ns.shop[best]
	if not ns.can_buy(best):
		# Full bench and board: make room by selling the weakest bench unit, if it's worth less.
		var w: int = _weakest_bench(run)
		if w < 0 or run.gold < d.cost:
			return false
		var o: OwnedUnit = run.bench[w]
		if value(o) > d.cost or (value(o) == d.cost and run._copies(o.data, o.star).size() >= run._copies(d, 1).size()):
			return false
		ns.sell(NightState.Zone.BENCH, w)
	return ns.buy(best)


static func _weakest_bench(run: RunState) -> int:
	var w: int = -1
	for i: int in run.bench.size():
		var o: OwnedUnit = run.bench[i]
		if o != null and (w < 0 or value(o) < value(run.bench[w])):
			w = i
	return w


static func _fill_board(ns: NightState) -> void:
	var run: RunState = ns.run
	for i: int in run.bench.size():
		var o: OwnedUnit = run.bench[i]
		if o == null:
			continue
		if ns.on_board_count() < run.team_size():
			ns.move(NightState.Zone.BENCH, i, NightState.Zone.BOARD, run.free_board_hex(o.data))
			continue
		# Swap with the weakest board unit if this one is stronger.
		var weakest: int = -1
		for h: int in run.board:
			if weakest < 0 or value(run.board[h]) < value(run.board[weakest]):
				weakest = h
		if weakest >= 0 and value(o) > value(run.board[weakest]):
			ns.move(NightState.Zone.BENCH, i, NightState.Zone.BOARD, weakest)
