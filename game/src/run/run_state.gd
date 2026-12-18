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
const WALLS_HEALTH: int = 5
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

# The castle this run uses (CastleBuys holds the rules). Set by use_castle() before night 1.
## Building id -> level (0 = not built).
var buildings: Dictionary = {&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1}
var castle_level: int = 1
## Buy id -> times bought this run.
var bought: Dictionary = {}
## Night buy id -> the first night it can be bought again.
var ready_night: Dictionary = {}
## Night buys on for tonight: id -> true.
var tonight: Dictionary = {}
## Buys bought once today (Hire, Train recruit): id -> true.
var bought_today: Dictionary = {}
## Power buys bought today (for the surcharge).
var power_today: int = 0
var savings: int = 0
var loan_due: int = 0
## Banner: trait id -> extra count.
var banners: Dictionary = {}
## Champion: a heroine's unit id.
var champion: StringName = &""
var hire_offer: Array[UnitData] = []
var hire_offer_night: int = 0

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


## Units that can fight on your board tonight (+1 with the War Room's Battle plan).
func team_size() -> int:
	return team_size_for(night) + (1 if tonight.has(&"battle_plan") else 0)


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
	power_today = 0
	bought_today.clear()
	if loan_due > 0:
		var back: int = mini(gold, loan_due)
		gold -= back
		ledger["spent"] = int(ledger.get("spent", 0)) + back
		loan_due = 0
	# Walls: the builders fix 1 / 2 / 3 health every dawn.
	castle_health = mini(castle_max, castle_health + building_level(&"walls"))
	changed.emit()


## The castle for this run: building levels and castle level from the Profile (Castle.levels()).
## Call it before night 1. The Walls add 5 max health per level.
func use_castle(levels: Dictionary, p_castle_level: int) -> void:
	var full: bool = castle_health >= castle_max
	castle_max -= WALLS_HEALTH * building_level(&"walls")
	buildings = levels.duplicate()
	castle_level = p_castle_level
	castle_max += WALLS_HEALTH * building_level(&"walls")
	if full:
		castle_health = castle_max
	castle_health = mini(castle_health, castle_max)
	changed.emit()


func building_level(id: StringName) -> int:
	return int(buildings.get(id, 0))


## A Camp order (Feast, Drill, Shield wall) is on for tonight.
func camp_ordered_tonight() -> bool:
	return drill_tonight or tonight.has(&"feast") or tonight.has(&"shield_wall")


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


## Building buys you can use today (GDD section 6), from the buildings this run's castle has.
## Lines you can't buy right now still show, with can_buy false. Rules: CastleBuys.
func ready_to_buy() -> Array[DayBuy]:
	return CastleBuys.list(self)


## Buys one. `pick` is for buys where you pick something (CastleBuys.options()).
func buy_day(id: StringName, pick: Variant = null) -> bool:
	return CastleBuys.buy(self, id, pick)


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
	if savings > 0:
		gold += CastleBuys.SAVINGS_GOLD * savings
		ns.interest_gold += CastleBuys.SAVINGS_GOLD * savings
		ledger["interest"] = int(ledger.get("interest", 0)) + CastleBuys.SAVINGS_GOLD * savings
	if tonight.has(&"trader"):
		ns.free_rerolls = 3
	_barracks_guard()
	ns.begin()
	changed.emit()
	return ns


## Barracks level 1: a random 1-cost unit joins your bench. Full bench, or from night 5 on: 2 gold.
## Level 2 and up: a copy of a 1- or 2-cost unit you own, every night.
func _barracks_guard() -> void:
	last_guard = null
	last_guard_gold = 0
	var lvl: int = building_level(&"barracks")
	if lvl <= 0:
		return
	var slot: int = bench.find(null)
	if (night >= 5 and lvl == 1) or slot < 0:
		last_guard_gold = 2
		gold += 2
		return
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.SHOP, night, 0, 999)
	var ones: Array[UnitData] = []
	var total: int = 0
	if lvl >= 2:
		for o: OwnedUnit in all_units():
			if o.data.cost <= 2 and pool.count(o.data) > 0 and not ones.has(o.data):
				ones.append(o.data)
				total += pool.count(o.data)
	if ones.is_empty():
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
	tonight.clear()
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
