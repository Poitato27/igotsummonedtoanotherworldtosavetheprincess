## Bots that play whole runs headless, for the balance tests (GDD section 13) and the bot test.
## SIMPLE buys the best unit it can afford, fills the board and upgrades the Keep around nights 2 / 4 / 7.
## GOOD also builds around traits, uses the castle's buys (the Camp order that fits tonight's enemy type,
## boss night buys, Blessing, Champion, Banner, Hire, Repair, Savings) and picks boons.
## GREEDY plays like GOOD but goes Bank first: Savings and Interest before anything else on nights 1 to 3.
class_name RunBot
extends RefCounted

enum Style { SIMPLE, GOOD, GREEDY }

const KEEP_NIGHTS: Array[int] = [2, 4, 7]
## Bond's numbers (src/hangout/bond.gd), kept here so the bots never load the Game autoload's scripts.
const BOND_PER_WIN: int = 1
const BOND_RUN_CAP: int = 40


static func value(o: OwnedUnit) -> int:
	return o.data.cost * [1, 3, 9][o.star - 1]


## Plays one run to the end with the simple bot. Returns {"won", "night", "castle", "fights_won", "fights"}.
static func play_run(content: ContentSet, run_seed: int, max_fights: int = 200) -> Dictionary:
	return play(content, run_seed, {"style": Style.SIMPLE, "max_fights": max_fights})


## Plays one run to the end. `opts`:
##   style (Style, default GOOD), difficulty (int, default Normal), castle_level (int, default 1),
##   levels (Dictionary building id -> level; default: the free buildings at level 1),
##   no_buys (bool: no building buys), heroine (StringName: forced into the army on night 1),
##   boss_buys (int: night buys to make on the night 10 boss night, the "Boss nights" test),
##   gear (CastleGear.AUTO / FORCED_ON / FORCED_OFF, default AUTO: with the Armory),
##   gear_piece (StringName: every carrier elite wears this piece), max_fights (int).
## Returns the run's numbers: won, night, castle, fights_won, fights, over, plus
##   kinds: {"normal": [won, played], "elite": [...], "boss": [...]}, gold: {"units", "keep", "buys"},
##   keep_nights: [night tier 2 opened, tier 3, tier 4] (0 = never), bought: buy id -> times,
##   camp: [nights with a Camp order, nights it matched the enemy type], night1: [won, played],
##   fight_seconds (sum of fight time at x1), heroine_bond (bond the forced heroine or the advisor got),
##   gear_worn: piece id -> board placements over all fights, carriers: [won, played] for the first
##   three carrier elites (nights 1, 3, 4).
static func play(content: ContentSet, run_seed: int, opts: Dictionary = {}) -> Dictionary:
	var style: Style = opts.get("style", Style.GOOD)
	var run := RunState.new(content, run_seed, &"isolde", int(opts.get("difficulty", RunState.NORMAL)))
	if opts.has("levels") or opts.has("castle_level"):
		run.use_castle(opts.get("levels", {&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1}),
				int(opts.get("castle_level", 1)))
	run.gear_mode = int(opts.get("gear", CastleGear.AUTO))
	run.gear_test_piece = opts.get("gear_piece", &"")
	var st := {"kinds": {"normal": [0, 0], "elite": [0, 0], "boss": [0, 0]}, "gold": {"units": 0, "keep": 0, "buys": 0},
			"keep_nights": [0, 0, 0], "camp": [0, 0], "night1": [0, 0], "fight_seconds": 0.0, "heroine_bond": 0,
			"gear_worn": {}, "carriers": [0, 0], "tally": {}}
	var heroine: StringName = opts.get("heroine", &"")
	var bond_id: StringName = heroine if heroine != &"" else run.advisor
	var max_fights: int = int(opts.get("max_fights", 200))
	var fights: int = 0
	while not run.is_over() and fights < max_fights:
		if style != Style.SIMPLE and run.boon_pending:
			var bc: Array[BoonData] = run.boon_choices()
			if not bc.is_empty():
				run.add_boon(bc[0].id)
		if style == Style.SIMPLE:
			_day(run, st)
		else:
			_good_day(run, st, style, opts)
		_place_pending(run, st)
		var ns: NightState = run.start_night()
		if heroine != &"" and run.night == 1:
			_force(run, heroine)
		while not ns.is_over() and fights < max_fights:
			if style == Style.SIMPLE:
				prep(ns, st)
			else:
				good_prep(ns, st)
			_place_pending(run, st)
			if style != Style.SIMPLE:
				place_gear(ns, st)
			var kind: String = "boss" if ns.is_boss_fight() else ("elite" if ns.is_elite_fight() else "normal")
			var on_board: bool = false
			for h: Variant in run.board:
				if (run.board[h] as OwnedUnit).data.id == bond_id:
					on_board = true
			var carrier: bool = CastleGear.carrier_fight(ns)
			var setup: FightSetup = ns.start_fight()
			setup.record_events = false
			var sim := CombatSim.new(setup)
			var r: FightResult = sim.run()
			var night: int = run.night
			if style != Style.SIMPLE:
				_note_fight(sim, st)
			if carrier and night <= 4:
				st["carriers"][1] += 1
				if r.won():
					st["carriers"][0] += 1
			ns.finish_fight(r)
			fights += 1
			st["fight_seconds"] = float(st["fight_seconds"]) + float(r.ticks) / float(content.config.ticks_per_second)
			if night > 0:
				var k: Array = st["kinds"][kind]
				k[1] += 1
				if r.won():
					k[0] += 1
			if night == 1:
				st["night1"][1] += 1
				if r.won():
					st["night1"][0] += 1
			if r.won() and on_board and night > 0:
				st["heroine_bond"] = mini(BOND_RUN_CAP, int(st["heroine_bond"]) + BOND_PER_WIN)
	st.merge({"won": run.won(), "night": run.night, "castle": run.castle_health, "fights_won": run.fights_won,
			"fights": fights, "over": run.is_over(), "bought": run.bought.duplicate()})
	return st


# ---------------------------------------------------------------- gear

## How much a unit wants a piece: the Suits column first, then the unit's worth and what she did in
## her last fight (the tally: damage dealt and taken).
static func gear_score(o: OwnedUnit, g: GearData, st: Dictionary = {}) -> int:
	var s: int = value(o) * 10
	if g.suits_role(o.data.role):
		s += 1000
	var t: Dictionary = st.get("tally", {})
	s += int(t.get(o.data.id, 0)) / 50
	return s


## "Who gets it?": the waiting piece goes to the board unit it suits best (or the chest, or melts).
static func _place_pending(run: RunState, st: Dictionary = {}) -> void:
	if run.gear_pending.is_empty():
		return
	var g: GearData = CastleGear.data(run.gear_pending["id"])
	var best: OwnedUnit = null
	for h: Variant in run.board:
		var o: OwnedUnit = run.board[h]
		if o.gear == &"" and (best == null or gear_score(o, g, st) > gear_score(best, g, st)):
			best = o
	if best != null:
		CastleGear.give_pending(run, best)
	elif not CastleGear.pending_to_chest(run):
		CastleGear.melt_pending(run)


## Before each fight: every piece you own goes to the board unit it suits best (greedy, the pieces in
## a fixed order), the rest wait in the chest. Counts each worn piece in st["gear_worn"].
static func place_gear(ns: NightState, st: Dictionary = {}) -> void:
	var run: RunState = ns.run
	var pieces: Array[Dictionary] = []
	for p: Dictionary in run.gear_chest:
		pieces.append(p)
	for o: OwnedUnit in run.all_units():
		if o.gear != &"":
			pieces.append(CastleGear.strip(o))
	if pieces.is_empty():
		return
	run.gear_chest.clear()
	var hexes: Array = run.board.keys()
	hexes.sort()
	var free: Array[OwnedUnit] = []
	for h: Variant in hexes:
		free.append(run.board[h])
	var spare: Array[Dictionary] = []
	for p: Dictionary in pieces:
		var g: GearData = CastleGear.data(p["id"])
		var best: int = -1
		for i: int in free.size():
			if best < 0 or gear_score(free[i], g, st) > gear_score(free[best], g, st):
				best = i
		if best < 0:
			spare.append(p)
			continue
		CastleGear.put_on(free[best], p)
		free.remove_at(best)
		var worn: Dictionary = st.get("gear_worn", {})
		worn[g.id] = int(worn.get(g.id, 0)) + 1
		st["gear_worn"] = worn
	for p: Dictionary in spare:
		CastleGear.stash(run, p)


static func _note_fight(sim: CombatSim, st: Dictionary) -> void:
	var t: Dictionary = {}
	for u: CombatUnit in sim.units:
		if u.side == CombatUnit.Team.PLAYER:
			t[u.data.id] = maxi(int(t.get(u.data.id, 0)), u.damage_dealt + u.damage_taken)
	st["tally"] = t


static func _force(run: RunState, id: StringName) -> void:
	var d: UnitData = run.content.unit_by_id(id)
	var slot: int = run.bench.find(null)
	if d == null or slot < 0:
		return
	run.pool.take(d)
	run.bench[slot] = OwnedUnit.new(d, 1, d.cost)


static func _target_tier(night: int) -> int:
	var t: int = 1
	for n: int in KEEP_NIGHTS:
		if night >= n:
			t += 1
	return t


static func _keep(run: RunState, st: Dictionary) -> void:
	if run.keep_tier < _target_tier(run.night):
		var price: int = run.keep_price()
		if run.upgrade_keep():
			st["gold"]["keep"] += price
			st["keep_nights"][run.keep_tier - 2] = run.night


static func _day(run: RunState, st: Dictionary = {}) -> void:
	if st.is_empty():
		st = {"gold": {"units": 0, "keep": 0, "buys": 0}, "keep_nights": [0, 0, 0]}
	_keep(run, st)
	if run.castle_health < run.castle_max - 15 and run.gold >= run.repair_price() + 6:
		_buy(run, st, &"repair")


## Buys a day buy (with `pick` when it has one) and counts its gold. True when bought.
static func _buy(run: RunState, st: Dictionary, id: StringName, pick: Variant = null) -> bool:
	var before: int = run.gold
	if not run.buy_day(id, pick):
		return false
	if st.has("gold"):
		st["gold"]["buys"] += before - run.gold
	return true


static func _line(run: RunState, id: StringName) -> DayBuy:
	for b: DayBuy in run.ready_to_buy():
		if b.id == id:
			return b
	return null


## Buys it if it's open and leaves `keep` gold; the first pick when it has a pick.
static func _try(run: RunState, st: Dictionary, id: StringName, keep: int = 0) -> bool:
	var l: DayBuy = _line(run, id)
	if l == null or not l.can_buy or run.gold - l.price < keep:
		return false
	if l.pick == &"":
		return _buy(run, st, id)
	var opts: Array[Dictionary] = CastleBuys.options(run, id)
	if opts.is_empty():
		return false
	var best: Dictionary = opts[0]
	match l.pick:
		&"trait":
			best = _best_trait_option(run, opts)
		&"heroine":
			for o: Dictionary in opts:
				for h: Variant in run.board:
					if (run.board[h] as OwnedUnit).data.id == o["value"]:
						best = o
	if run.gold - int(best["price"]) < keep:
		return false
	return _buy(run, st, id, best["value"])


static func _best_trait_option(run: RunState, opts: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = _trait_counts(run)
	var best: Dictionary = opts[0]
	for o: Dictionary in opts:
		if int(counts.get(o["value"], 0)) > int(counts.get(best["value"], 0)):
			best = o
	return best


static func _trait_counts(run: RunState) -> Dictionary:
	var counts: Dictionary = {}
	var seen: Dictionary = {}
	for h: Variant in run.board:
		var d: UnitData = (run.board[h] as OwnedUnit).data
		if seen.has(d.id):
			continue
		seen[d.id] = true
		for t: TraitData in d.traits:
			counts[t.id] = int(counts.get(t.id, 0)) + 1
	return counts


static func _good_day(run: RunState, st: Dictionary, style: Style, opts: Dictionary) -> void:
	_keep(run, st)
	if run.night <= 0 or bool(opts.get("no_buys", false)):
		return
	var keep_next: int = run.keep_price() if run.keep_tier < _target_tier(run.night + 1) else 0
	if style == Style.GREEDY and run.night <= 3:
		_try(run, st, &"interest")
		_try(run, st, &"savings")
	if run.castle_health < run.castle_max - 15:
		_try(run, st, &"repair", keep_next)
	# The Camp order that fits tonight's enemy type.
	var et: EnemyTypeData = run.enemy_type_for(run.night)
	for b: DayBuy in run.ready_to_buy():
		if et != null and b.kind == &"night" and b.effect_text.contains("Best against %s" % et.display_name):
			if _try(run, st, b.id, keep_next):
				st["camp"][1] += 1
	if run.camp_ordered_tonight():
		st["camp"][0] += 1
	var nk: StringName = RunState.KINDS[clampi(run.night, 1, RunState.NIGHTS) - 1]
	var boss_night: bool = nk == &"boss" or nk == &"final"
	if boss_night:
		var want: int = int(opts.get("boss_buys", 3)) if run.night == RunState.NIGHTS else 3
		var made: int = 0
		for id: StringName in [&"boiling_oil", &"holy_water", &"battle_plan"]:
			if made < want and _try(run, st, id, keep_next):
				made += 1
	_try(run, st, &"guard")
	_try(run, st, &"buy_back", keep_next)
	_try(run, st, &"champion", keep_next)
	_try(run, st, &"blessing", keep_next + 4)
	_try(run, st, &"banner", keep_next + 6)
	if run.night <= 3:
		_try(run, st, &"savings", keep_next + 4)
	if run.night <= 2:
		_try(run, st, &"archers_shot", keep_next + 10)
	if run.keep_tier >= 4:
		_try(run, st, &"open_gate", keep_next + 15)
	_try(run, st, &"muster", keep_next + 10)
	_try(run, st, &"hire", keep_next + 8)
	_try(run, st, &"trader", keep_next + 25)
	_try(run, st, &"train_recruit", keep_next + 25)
	_try(run, st, &"dinner", keep_next + 30)
	if run.night <= 6:
		_try(run, st, &"interest", keep_next + 30)


static func _reserve(ns: NightState) -> int:
	var run: RunState = ns.run
	if run.keep_tier < _target_tier(run.night + 1) and ns.fight >= 4:
		return run.keep_price()
	return 0


static func prep(ns: NightState, st: Dictionary = {}) -> void:
	var run: RunState = ns.run
	var rerolls: int = 0
	for guard: int in 40:
		_fill_board(ns)
		if _buy_best(ns, st, false):
			continue
		if rerolls < 4 and run.gold - _reserve(ns) >= ns.reroll_price() + 4:
			_reroll(ns, st)
			rerolls += 1
			continue
		break
	_fill_board(ns)


## The good bot's prep: like the simple one, but it values units that share traits with its board.
static func good_prep(ns: NightState, st: Dictionary = {}) -> void:
	var run: RunState = ns.run
	var rerolls: int = 0
	for guard: int in 40:
		_fill_board(ns)
		if _buy_best(ns, st, true):
			continue
		if rerolls < 3 and run.gold - _reserve(ns) >= ns.reroll_price() + 6:
			_reroll(ns, st)
			rerolls += 1
			continue
		break
	_fill_board(ns)


static func _reroll(ns: NightState, st: Dictionary) -> void:
	var before: int = ns.run.gold
	if ns.reroll() and st.has("gold"):
		st["gold"]["units"] += before - ns.run.gold


static func _buy_best(ns: NightState, st: Dictionary, traits: bool) -> bool:
	var run: RunState = ns.run
	var counts: Dictionary = _trait_counts(run) if traits else {}
	var best: int = -1
	var best_score: int = -1
	for i: int in ns.shop.size():
		var d: UnitData = ns.shop[i]
		if d == null or run.gold - d.cost < _reserve(ns):
			continue
		var owned: int = run._copies(d, 1).size()
		var score: int = d.cost * 10 + owned * 25
		for t: TraitData in d.traits:
			score += 6 * int(counts.get(t.id, 0))
		if score > best_score:
			best_score = score
			best = i
	if best < 0:
		return false
	var d: UnitData = ns.shop[best]
	var before: int = run.gold
	if not ns.can_buy(best):
		# Full bench and board: make room by selling the weakest bench unit, if it's worth less.
		var w: int = _weakest_bench(run)
		if w < 0 or run.gold < d.cost:
			return false
		var o: OwnedUnit = run.bench[w]
		if value(o) > d.cost or (value(o) == d.cost and run._copies(o.data, o.star).size() >= run._copies(d, 1).size()):
			return false
		ns.sell(NightState.Zone.BENCH, w)
	var ok: bool = ns.buy(best)
	if st.has("gold"):
		st["gold"]["units"] += before - run.gold
	return ok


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
