## One run: 10 nights of 5 fights, with a day before each night (GDD sections 4 and 6).
## Headless: the screens read it and call its functions; nothing here touches Nodes.
class_name RunState
extends RefCounted

signal changed

const NIGHTS: int = 10
const FIGHTS_PER_NIGHT: int = 5
const BENCH_SLOTS: int = 9
const START_GOLD: int = 10
const CASTLE_HEALTH: int = 60
const TEAM_SIZE: Array[int] = [3, 4, 5, 5, 6, 6, 7, 7, 8, 8]
const KINDS: Array[StringName] = [&"calm", &"normal", &"hard", &"normal", &"boss", &"normal", &"normal", &"hard", &"normal", &"final"]
## Price to reach Keep tier 2, 3, 4.
const KEEP_PRICES: Array[int] = [15, 25, 40]
const INTEREST_PRICE: int = 10
const DRILL_PRICE: int = 8
const DRILL_ATTACK_PM: int = 60
const REPAIR_PRICE: int = 6
const REPAIR_HEALTH: int = 5
## Story mode: enemies 20% weaker and +20 castle health.
const STORY_ENEMY_HEALTH_PM: int = -200
const STORY_CASTLE_BONUS: int = 20

var content: ContentSet
var rc: RunContent
var run_seed: int = 0
var advisor: StringName = &""
var story_mode: bool = false
## 1..10, the night you are on (or about to start).
var night: int = 1
var gold: int = 0
var castle_health: int = CASTLE_HEALTH
var castle_max: int = CASTLE_HEALTH
## 1..4
var keep_tier: int = 1
## Gold since last dawn: {"castle_income", "interest", "combat", "spent"}.
var ledger: Dictionary = {}
## hex (int) -> OwnedUnit, kept between nights.
var board: Dictionary = {}
## 9 slots, null = empty.
var bench: Array[OwnedUnit] = []
var pool: ShopPool
## The night being played, or null in the day.
var night_state: NightState
var fights_won: int = 0
var fights_played: int = 0
## Set when the run is over.
var _won: bool = false
var _lost: bool = false

# Building buys
var has_interest: bool = false
## Drill is on for the night being played (or bought for tonight).
var drill_tonight: bool = false
## A Camp order (Drill) can be bought again from this night on.
var camp_ready_night: int = 1
var repairs_bought: int = 0
## What the Barracks gave at the start of the last night: a unit, or 2 gold.
var last_guard: OwnedUnit
var last_guard_gold: int = 0
## Bond (src/hangout/bond.gd): unit id -> bond gained this run (capped), and unit id -> the night whose
## day she last had a Hang Out (once per unit a day).
var bond_run: Dictionary = {}
var hangout_day: Dictionary = {}

var _types: Array[EnemyTypeData] = []
var _mods: Array[Array] = []
var _boss5: UnitData


func _init(p_content: ContentSet, p_run_seed: int, p_advisor: StringName, p_story_mode: bool = false) -> void:
	content = p_content
	rc = RunContent.default()
	run_seed = p_run_seed
	advisor = p_advisor
	story_mode = p_story_mode
	pool = ShopPool.new(content)
	bench.resize(BENCH_SLOTS)
	if story_mode:
		castle_max += STORY_CASTLE_BONUS
		castle_health = castle_max
	gold = START_GOLD
	_roll_nights()
	_dawn()


# ---------------------------------------------------------------- the run map

func night_kind(n: int) -> StringName:
	return KINDS[clampi(n, 1, NIGHTS) - 1]


func team_size() -> int:
	return team_size_for(night)


func team_size_for(n: int) -> int:
	return TEAM_SIZE[clampi(n, 1, NIGHTS) - 1]


func enemy_type_for(n: int) -> EnemyTypeData:
	return _types[clampi(n, 1, NIGHTS) - 1]


func modifiers_for(n: int) -> Array[NightModifierData]:
	var out: Array[NightModifierData] = []
	out.assign(_mods[clampi(n, 1, NIGHTS) - 1])
	return out


func has_modifier(n: int, id: StringName) -> bool:
	for m: NightModifierData in modifiers_for(n):
		if m.id == id:
			return true
	return false


## The boss of night 5 or 10, else null.
func boss_for(n: int) -> UnitData:
	if n == 5:
		return _boss5
	if n == 10:
		return rc.malgrave
	return null


func _roll_nights() -> void:
	var trng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.ENEMY_TYPE, 0, 0)
	_boss5 = rc.brannoc if trng.bounded(2) == 0 else rc.vex
	var prev: EnemyTypeData = null
	for n: int in range(1, NIGHTS + 1):
		var kind: StringName = night_kind(n)
		var et: EnemyTypeData
		if n == 5:
			et = rc.brannoc_army if _boss5 == rc.brannoc else rc.vex_army
		elif n == 10:
			et = rc.malgrave_army
		else:
			# Never the same type two nights in a row.
			var choices: Array[EnemyTypeData] = []
			for t: EnemyTypeData in rc.enemy_types:
				if t != prev:
					choices.append(t)
			et = choices[trng.bounded(choices.size())]
			prev = et
		_types.append(et)
		var mrng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.NIGHT_MODIFIER, n, 0)
		var mods: Array[NightModifierData] = []
		if kind == &"normal":
			var pool_m: Array[NightModifierData] = []
			for m: NightModifierData in rc.modifiers:
				if not (n == 2 and m.id == &"siege_ladders"):
					pool_m.append(m)
			mods.append(pool_m[mrng.bounded(pool_m.size())])
		elif kind == &"hard":
			var hurts: Array[NightModifierData] = []
			for m: NightModifierData in rc.modifiers:
				if m.kind == NightModifierData.Kind.HURTS:
					hurts.append(m)
			var a: int = mrng.bounded(hurts.size())
			var b: int = mrng.bounded(hurts.size() - 1)
			if b >= a:
				b += 1
			mods.append(hurts[mini(a, b)])
			mods.append(hurts[maxi(a, b)])
		_mods.append(mods)


# ---------------------------------------------------------------- day

func _dawn() -> void:
	ledger = {"castle_income": 0, "interest": 0, "combat": 0, "spent": 0}
	if night_state != null:
		ledger["combat"] = night_state.combat_gold
		ledger["interest"] = night_state.interest_gold
		ledger["spent"] = night_state.spent_gold
	var income: int = 3 + night
	gold += income
	ledger["castle_income"] = income
	changed.emit()


func spend(amount: int) -> void:
	gold -= amount
	ledger["spent"] = int(ledger.get("spent", 0)) + amount
	if night_state != null:
		night_state.spent_gold += amount


func keep_price() -> int:
	return 0 if keep_tier >= 4 else KEEP_PRICES[keep_tier - 1]


func upgrade_keep() -> bool:
	var p: int = keep_price()
	if p <= 0 or gold < p or night_state != null or is_over():
		return false
	spend(p)
	keep_tier += 1
	changed.emit()
	return true


func repair_price() -> int:
	return REPAIR_PRICE + 2 * repairs_bought


## Building buys you can use today (GDD section 6). Lines you can't afford still show, with can_buy false.
func ready_to_buy() -> Array[DayBuy]:
	var out: Array[DayBuy] = []
	if keep_tier < 4:
		var k := DayBuy.new(&"upgrade_keep", "Upgrade Keep", "Your shop sells %d-cost units from now on." % (keep_tier + 2), keep_price(), &"keep", &"run")
		out.append(k)
	if not has_interest:
		out.append(DayBuy.new(&"interest", "Interest", "When a night starts, +1 gold for every 10 gold you have (up to 3).", INTEREST_PRICE, &"bank", &"run"))
	var d := DayBuy.new(&"drill", "Drill", "Your whole team hits 6% harder tonight. Best against Brutes.", DRILL_PRICE, &"training_field", &"night")
	if drill_tonight:
		d.can_buy = false
		d.why_not = "Bought for tonight"
	elif night < camp_ready_night:
		d.can_buy = false
		d.why_not = "Ready in %d night%s" % [camp_ready_night - night, "" if camp_ready_night - night == 1 else "s"]
	out.append(d)
	var r := DayBuy.new(&"repair", "Repair", "Your castle gets %d health back." % REPAIR_HEALTH, repair_price(), &"walls", &"now")
	if castle_health >= castle_max:
		r.can_buy = false
		r.why_not = "The walls are fine"
	out.append(r)
	for b: DayBuy in out:
		if b.can_buy and gold < b.price:
			b.can_buy = false
			b.why_not = "Not enough gold"
	return out


func buy_day(id: StringName) -> bool:
	if night_state != null or is_over():
		return false
	if id == &"upgrade_keep":
		return upgrade_keep()
	for b: DayBuy in ready_to_buy():
		if b.id != id:
			continue
		if not b.can_buy:
			return false
		spend(b.price)
		match id:
			&"interest":
				has_interest = true
			&"drill":
				drill_tonight = true
				camp_ready_night = night + 2
			&"repair":
				repairs_bought += 1
				castle_health = mini(castle_max, castle_health + REPAIR_HEALTH)
		changed.emit()
		return true
	return false


## Day -> night. Interest, then the Barracks guard, then the first shop.
func start_night() -> NightState:
	if is_over():
		return night_state
	if night_state != null and not night_state.is_over():
		return night_state
	var ns := NightState.new(self)
	night_state = ns
	ledger = {"castle_income": 0, "interest": 0, "combat": 0, "spent": 0}
	if has_interest:
		var i: int = mini(3, gold / 10)
		gold += i
		ns.interest_gold = i
		ledger["interest"] = i
	_barracks_guard()
	ns.begin()
	changed.emit()
	return ns


## Barracks level 1: a random 1-cost unit joins your bench. Full bench, or from night 5 on: 2 gold.
func _barracks_guard() -> void:
	last_guard = null
	last_guard_gold = 0
	var slot: int = bench.find(null)
	if night >= 5 or slot < 0:
		last_guard_gold = 2
		gold += 2
		return
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.SHOP, night, 0, 999)
	var ones: Array[UnitData] = []
	var total: int = 0
	for u: UnitData in content.units_of_cost(1):
		if pool.count(u) > 0:
			ones.append(u)
			total += pool.count(u)
	if total <= 0:
		last_guard_gold = 2
		gold += 2
		return
	var r: int = rng.bounded(total)
	for u: UnitData in ones:
		r -= pool.count(u)
		if r < 0:
			pool.take(u)
			last_guard = OwnedUnit.new(u, 1, 0)
			bench[slot] = last_guard
			combine_all()
			return


## Called by NightState when the night's last fight is done.
func _end_night() -> void:
	drill_tonight = false
	if is_over():
		return
	night += 1
	_dawn()
	night_state = null


func _finish(won_run: bool) -> void:
	if won_run:
		_won = true
	else:
		_lost = true
		castle_health = 0


func is_over() -> bool:
	return _won or _lost


func won() -> bool:
	return _won


## Nights you got through (a won run counts all 10).
func nights_survived() -> int:
	return NIGHTS if _won else night - 1


## Renown this run earns (GDD section 4): 8 per night survived, 1 per fight won, 30 for a win.
func renown_earned() -> int:
	return 8 * nights_survived() + fights_won + (30 if _won else 0)


func is_day() -> bool:
	return night_state == null and not is_over()


# ---------------------------------------------------------------- units

func on_board_count() -> int:
	return board.size()


static func is_board_hex(h: int) -> bool:
	return h >= 0 and h < Hex.COUNT and Hex.is_player_side(h)


## A free hex for a newly placed unit: melee in front, ranged in the back, middle columns first.
func free_board_hex(d: UnitData) -> int:
	var rows: Array[int] = [4, 5, 6, 7]
	if d != null and d.is_ranged():
		rows = [7, 6, 5, 4]
	for r: int in rows:
		for c: int in WaveBuilder.COLUMN_ORDER:
			var h: int = Hex.index(Vector2i(c, r))
			if not board.has(h):
				return h
	return Hex.INVALID


## Every copy of one unit at one star, board first (by hex), then bench (by slot).
func _copies(d: UnitData, star: int) -> Array[Array]:
	var out: Array[Array] = []
	var hexes: Array = board.keys()
	hexes.sort()
	for h: int in hexes:
		var o: OwnedUnit = board[h]
		if o.data == d and o.star == star:
			out.append([NightState.Zone.BOARD, h])
	for i: int in bench.size():
		var o: OwnedUnit = bench[i]
		if o != null and o.data == d and o.star == star:
			out.append([NightState.Zone.BENCH, i])
	return out


func unit_at(zone: int, index: int) -> OwnedUnit:
	if zone == NightState.Zone.BOARD:
		return board.get(index, null)
	if index >= 0 and index < bench.size():
		return bench[index]
	return null


func _remove_at(zone: int, index: int) -> void:
	if zone == NightState.Zone.BOARD:
		board.erase(index)
	else:
		bench[index] = null


## Three copies at one star become one at the next star (kept where the first copy stands). Repeats.
func combine_all() -> bool:
	var any: bool = false
	var again: bool = true
	while again:
		again = false
		var seen: Dictionary = {}
		var owned: Array[OwnedUnit] = all_units()
		for o: OwnedUnit in owned:
			var key: String = "%s:%d" % [o.data.id, o.star]
			if seen.has(key) or o.star >= 3:
				continue
			seen[key] = true
			var c: Array[Array] = _copies(o.data, o.star)
			if c.size() >= 3:
				var keep: OwnedUnit = unit_at(c[0][0], c[0][1])
				for i: int in [1, 2]:
					var other: OwnedUnit = unit_at(c[i][0], c[i][1])
					keep.paid += other.paid
					_remove_at(c[i][0], c[i][1])
				keep.star += 1
				any = true
				again = true
				break
	return any


func all_units() -> Array[OwnedUnit]:
	var out: Array[OwnedUnit] = []
	var hexes: Array = board.keys()
	hexes.sort()
	for h: int in hexes:
		out.append(board[h])
	for o: OwnedUnit in bench:
		if o != null:
			out.append(o)
	return out
