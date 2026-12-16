## Test bots (GDD §8c). They play a night through NightState's real actions, the same ones a player uses,
## so every bot night is also a valid input log. Bots compare designs; they don't predict players.
##   B0: random legal moves.
##   B1: buys the best board it can, Knights and Royal Guard in front, ranged in the back; swaps weak
##       bench units for better ones and rerolls only when it has 14+ gold. No Level Up, no trait plan.
##   B2 (night-only, M2b): B1 + commits to a trait at midnight, uses Level Up, rerolls a little for pairs,
##       always places the partner. BT(x) = B2 committed to trait x from the start.
##   FOCUS: B2 that wants one chosen unit (D10): buys every copy, only fills its board with other units,
##       and rerolls for it while gold >= 6.
##   ALL_IN: buys every copy of one unit and rerolls while gold lasts (D13).
## Deterministic: all choices come from the bot's own Pcg32 and whole numbers.
class_name Bot
extends RefCounted

enum Kind { B0, B1, B2, FOCUS, ALL_IN }

const FRONT_COLS: Array[int] = [3, 2, 4, 1, 5, 0, 6]

var kind: Kind = Kind.B1
var rng: Pcg32
## B2: the trait it plays toward (set at midnight, or from the start for BT(x)).
var focus_trait: StringName = &""
## FOCUS / ALL_IN: the unit it wants.
var target: StringName = &""
var committed: bool = false
## BT(x): the trait it is forced into (empty = none).
var forced_trait: StringName = &""
## Most rerolls a B2 does in one prep (looking for pairs).
var b2_rerolls: int = 2


static func make(k: Kind, seed_value: int) -> Bot:
	var b := Bot.new()
	b.kind = k
	b.rng = Pcg32.new(seed_value, 77)
	return b


## BT(x): B2 committed to trait x from the start of every night.
func force_trait(tid: StringName) -> void:
	forced_trait = tid
	new_night()


## Call between nights: the army resets, so B2 picks its trait again at midnight.
func new_night() -> void:
	focus_trait = forced_trait
	committed = forced_trait != &""


static func kind_name(k: Kind) -> String:
	return ["B0", "B1", "B2", "FOCUS", "ALL_IN"][k]


## One prep: buy, sell, reroll, level, then set the board. Leaves the fight to the caller.
func prep(ns: NightState) -> void:
	if ns.is_over():
		return
	if kind == Kind.B0:
		_random_prep(ns)
		return
	if kind == Kind.B2 and not committed and ns.fight > ns.midnight_after():
		_commit(ns)
	if kind == Kind.ALL_IN:
		_all_in(ns)
	else:
		if kind != Kind.B1 and ns.fight >= 2 and ns.can_level_up() and ns.gold >= ns.cfg.level_up_price:
			ns.level_up()
		_buy_round(ns)
		var rolls: int = 0
		var max_rolls: int = 0 if kind == Kind.B1 else b2_rerolls
		while kind == Kind.FOCUS and best_star(ns, target) < 2 and ns.gold >= 6 and rolls < 60:
			ns.reroll()
			rolls += 1
			_buy_round(ns)
		while rolls < max_rolls and ns.gold >= ns.reroll_price() + 4:
			ns.reroll()
			rolls += 1
			_buy_round(ns)
		# B1 rerolls only when it is rich (it never plans ahead).
		while kind == Kind.B1 and rolls < 2 and ns.gold >= 14:
			ns.reroll()
			rolls += 1
			_buy_round(ns)
	arrange(ns)


## Midnight: pick the trait with the most different units on the board (ties: the first in the list).
func _commit(ns: NightState) -> void:
	committed = true
	var counts: Dictionary[StringName, int] = ns.trait_counts()
	var best: int = 0
	for t: TraitData in ns.content.traits:
		var n: int = counts.get(t.id, 0)
		if n > best:
			best = n
			focus_trait = t.id


# ================================================================ buying

## How much the bot wants this shop unit (higher = better; <= 0 = skip).
func score(ns: NightState, d: UnitData) -> int:
	var s: int = d.cost * 10
	var pairs: int = ns.owned_count(d.id, 1)
	if pairs >= 2:
		s += 60
	elif pairs == 1:
		s += 25
	if ns.owned_count(d.id, 2) > 0:
		s += 15
	var counts: Dictionary[StringName, int] = ns.trait_counts()
	for t: TraitData in d.traits():
		if counts.get(t.id, 0) > 0:
			s += 8
		if t.id == focus_trait:
			s += 40
	if (kind == Kind.FOCUS or kind == Kind.ALL_IN) and d.id == target:
		s += 500
	return s


## Buys the best units it can afford while it has room (or can make room).
func _buy_round(ns: NightState) -> void:
	for guard: int in 12:
		var best: int = -1
		var best_score: int = 0
		for s: int in ns.shop.size():
			var d: UnitData = ns.shop[s]
			if d == null or ns.gold < ns.price_of(d):
				continue
			var sc: int = score(ns, d)
			if sc > best_score:
				best_score = sc
				best = s
		if best < 0:
			return
		var d: UnitData = ns.shop[best]
		var combines: bool = ns.owned_count(d.id, 1) >= 2
		var wanted: bool = combines or ns.owned_count(d.id, 1) == 1 or (kind != Kind.B1 and d.id == target)
		var spare: int = 2 if kind == Kind.B1 else (0 if kind == Kind.FOCUS else 3)
		var room: bool = _owned_count(ns) < ns.board_limit() + spare
		if not wanted and not room:
			if kind == Kind.FOCUS:
				return   # saves its gold for rerolls
			# Full: swap the weakest bench unit for a better one, else stop.
			if not _sell_weakest_bench(ns, _value_of(d, 1)):
				return
		if not combines and ns.bench_free_slot() < 0 and ns.board.size() >= ns.board_limit():
			if not _sell_weakest_bench(ns, _value_of(d, 1)):
				return
		if not ns.buy(best):
			return


func _sell_weakest_bench(ns: NightState, than: int) -> bool:
	var worst: int = -1
	var worst_v: int = than
	for i: int in ns.cfg.bench_size:
		var u: OwnedUnit = ns.bench[i]
		if u == null or u.is_partner:
			continue
		var v: int = _value(u) + (40 if ns.owned_count(u.data.id, 1) >= 2 else 0) + (500 if u.data.id == target else 0)
		if v < worst_v:
			worst_v = v
			worst = i
	if worst < 0:
		return false
	return ns.sell(NightState.Zone.BENCH, worst)


func _all_in(ns: NightState) -> void:
	for guard: int in 400:
		for s: int in ns.shop.size():
			var d: UnitData = ns.shop[s]
			if d != null and d.id == target and ns.gold >= ns.price_of(d):
				if ns.owned_count(d.id, 1) < 2 and ns.bench_free_slot() < 0 and ns.board.size() >= ns.board_limit():
					_sell_weakest_bench(ns, 100000)
				ns.buy(s)
		if ns.owned_count(target, 3) > 0 or ns.gold < ns.reroll_price():
			break
		ns.reroll()
	# Fill free board spots with whatever is cheap, so the fights are not hopeless.
	for s: int in ns.shop.size():
		var d: UnitData = ns.shop[s]
		if d != null and ns.gold >= ns.price_of(d) and _owned_count(ns) < ns.board_limit():
			ns.buy(s)


# ================================================================ board

## Highest star of a unit you own (0 = none). The partner doesn't count.
static func best_star(ns: NightState, id: StringName) -> int:
	for star: int in [3, 2, 1]:
		if ns.owned_count(id, star) > 0:
			return star
	return 0


static func _value_of(d: UnitData, star: int) -> int:
	return d.cost * [1, 1, 3, 9][clampi(star, 1, 3)]


func _value(u: OwnedUnit) -> int:
	return 100000 if u.is_partner else _value_of(u.data, u.star) + (500 if u.data.id == target else 0) + (6 if focus_trait != &"" and _has(u.data, focus_trait) else 0)


static func _has(d: UnitData, tid: StringName) -> bool:
	for t: TraitData in d.traits():
		if t.id == tid:
			return true
	return false


func _owned_count(ns: NightState) -> int:
	return ns.board.size() + _bench_count(ns)


func _bench_count(ns: NightState) -> int:
	var n: int = 0
	for u: OwnedUnit in ns.bench:
		if u != null:
			n += 1
	return n


## 0 front (Knights and melee Royal Guard), 1 middle (other melee), 2 back (ranged).
static func _line(d: UnitData) -> int:
	if d.is_ranged():
		return 2
	if d.role == UnitData.Role.KNIGHT or _has(d, &"royal_guard"):
		return 0
	return 1


## Puts the strongest units on the board (the partner always), then sorts them into rows.
func arrange(ns: NightState) -> void:
	var all: Array[OwnedUnit] = []
	for h: int in ns.board:
		all.append(ns.board[h])
	for u: OwnedUnit in ns.bench:
		if u != null:
			all.append(u)
	all.sort_custom(func(a: OwnedUnit, b: OwnedUnit) -> bool:
		var va: int = _value(a)
		var vb: int = _value(b)
		return va > vb if va != vb else a.uid < b.uid)
	var chosen: Array[OwnedUnit] = all.slice(0, ns.board_limit())
	# 1. Units that leave the board go to the bench (or are sold if the bench is full).
	for h: int in ns.board.keys():
		var u: OwnedUnit = ns.board[h]
		if not chosen.has(u):
			var free: int = ns.bench_free_slot()
			if free >= 0 and free < ns.cfg.bench_size:
				ns.move(NightState.Zone.BOARD, h, NightState.Zone.BENCH, free)
			else:
				ns.sell(NightState.Zone.BOARD, h)
	# 2. Target hexes by line.
	var rows: Array = [[4, 5], [5, 6], [7, 6]]
	var used: Dictionary[int, bool] = {}
	var plan: Array[Array] = []
	chosen.sort_custom(func(a: OwnedUnit, b: OwnedUnit) -> bool:
		var la: int = _line(a.data)
		var lb: int = _line(b.data)
		if la != lb:
			return la < lb
		return _value(a) > _value(b) if _value(a) != _value(b) else a.uid < b.uid)
	for u: OwnedUnit in chosen:
		var spot: int = -1
		for r: int in rows[_line(u.data)]:
			for c: int in FRONT_COLS:
				var h: int = Hex.index(Vector2i(c, r))
				if not used.has(h):
					spot = h
					break
			if spot >= 0:
				break
		if spot < 0:
			for h: int in range(Hex.PLAYER_FIRST_ROW * Hex.COLS, Hex.COUNT):
				if not used.has(h):
					spot = h
					break
		used[spot] = true
		plan.append([u, spot])
	# 3. Move each unit to its hex (swaps put the other unit where this one was).
	for item: Array in plan:
		var u: OwnedUnit = item[0]
		var to: int = item[1]
		var at: Array = _where(ns, u)
		if at.is_empty() or (at[0] == NightState.Zone.BOARD and at[1] == to):
			continue
		ns.move(at[0], at[1], NightState.Zone.BOARD, to)


static func _where(ns: NightState, u: OwnedUnit) -> Array:
	for h: int in ns.board:
		if ns.board[h] == u:
			return [NightState.Zone.BOARD, h]
	for i: int in ns.bench.size():
		if ns.bench[i] == u:
			return [NightState.Zone.BENCH, i]
	return []


# ================================================================ B0

func _random_prep(ns: NightState) -> void:
	for i: int in 10:
		match rng.bounded(6):
			0, 1, 2:
				ns.buy(rng.bounded(ns.shop.size()))
			3:
				ns.reroll()
			4:
				ns.sell(NightState.Zone.BENCH, rng.bounded(ns.cfg.bench_size))
			5:
				ns.level_up()
	for b: int in ns.bench.size():
		if ns.bench[b] != null and ns.board.size() < ns.board_limit():
			var free: Array[int] = []
			for h: int in range(Hex.PLAYER_FIRST_ROW * Hex.COLS, Hex.COUNT):
				if not ns.board.has(h):
					free.append(h)
			if not free.is_empty():
				ns.move(NightState.Zone.BENCH, b, NightState.Zone.BOARD, free[rng.bounded(free.size())])
