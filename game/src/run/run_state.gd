## One run: night 0 (3 fights against wild animals), then 10 nights of 5 fights with a day before each
## (GDD sections 4 and 6).
## Headless: the screens read it and call its functions; nothing here touches Nodes.
class_name RunState
extends RefCounted

signal changed

const NIGHTS: int = 10
const FIGHTS_PER_NIGHT: int = 5
## Night 0, the first night: 3 fights against wild animals, team size 3, no day before it.
const FIRST_NIGHT_FIGHTS: int = 3
const FIRST_NIGHT_TEAM: int = 3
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
## Difficulty (GDD section 6): -1 = Story, 0 = Normal, 1..5 = difficulty levels.
const STORY: int = -1
const NORMAL: int = 0
const MAX_DIFFICULTY: int = 5
## Story: enemies 20% weaker and +20 castle health.
const STORY_ENEMY_HEALTH_PM: int = -200
const STORY_CASTLE_BONUS: int = 20
## Levels 1 and 4: enemies +5% stronger each. Level 3: rerolls cost 3. Level 5: castle health 10 lower.
const LEVEL_ENEMY_HEALTH_PM: int = 50
const LEVEL_REROLL_PRICE: int = 3
const LEVEL5_CASTLE_LOSS: int = 10
## +15% Renown per difficulty level.
const LEVEL_RENOWN_PCT: int = 15

var content: ContentSet
var rc: RunContent
var run_seed: int = 0
var advisor: StringName = &""
## -1 = Story, 0 = Normal, 1..5 = difficulty levels. Picked at the start and kept for the run.
var difficulty: int = NORMAL
## 0..10, the night you are on (or about to start). 0 = the first night, before the first day.
var night: int = 0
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
## Boons you have (ids, BoonSet), for the rest of the run.
var boons: Array[StringName] = []
## True after beating the night 5 boss until you pick a boon.
var boon_pending: bool = false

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


func _init(p_content: ContentSet, p_run_seed: int, p_advisor: StringName, p_difficulty: int = NORMAL) -> void:
	content = p_content
	rc = RunContent.default()
	run_seed = p_run_seed
	advisor = p_advisor
	difficulty = clampi(p_difficulty, STORY, MAX_DIFFICULTY)
	pool = ShopPool.new(content)
	bench.resize(BENCH_SLOTS)
	if story_mode():
		castle_max += STORY_CASTLE_BONUS
	if difficulty >= 5:
		castle_max -= LEVEL5_CASTLE_LOSS
	castle_health = castle_max
	gold = START_GOLD
	ledger = {"castle_income": 0, "interest": 0, "combat": 0, "spent": 0}
	_roll_nights()


## Night 0 is the first thing a run plays (start_night() opens it). For tools and screen previews that
## want a run that is already on the day before night 1: plays no fights, just moves on to that dawn.
func skip_first_night() -> void:
	if night != 0 or night_state != null:
		return
	night = 1
	_dawn()


# ---------------------------------------------------------------- the run map

## Story: enemies 20% weaker and +20 castle health.
func story_mode() -> bool:
	return difficulty == STORY


## Extra enemy health per mille for this run's difficulty (Story -20%, levels 1 and 4 +5% each).
func enemy_health_pm() -> int:
	if story_mode():
		return STORY_ENEMY_HEALTH_PM
	var pm: int = 0
	if difficulty >= 1:
		pm += LEVEL_ENEMY_HEALTH_PM
	if difficulty >= 4:
		pm += LEVEL_ENEMY_HEALTH_PM
	return pm


## Level 2: night buys rest 1 night longer.
func night_buy_extra_wait() -> int:
	return 1 if difficulty >= 2 else 0


## Level 5: no Final stand against Malgrave.
func has_final_stand() -> bool:
	return difficulty < 5


## Night 0 is the first night: wild animals, 3 fights, before the first day.
static func is_first_night(n: int) -> bool:
	return n == 0


func fights_in_night(n: int) -> int:
	return FIRST_NIGHT_FIGHTS if n == 0 else FIGHTS_PER_NIGHT


## &"first" for night 0, then &"calm", &"normal", &"hard", &"boss", &"final".
func night_kind(n: int) -> StringName:
	if n == 0:
		return &"first"
	return KINDS[clampi(n, 1, NIGHTS) - 1]


## A night's kind in plain words for banners and the run map: "the first night", "an easy night",
## "a hard night", "the boss night", "the last night". A plain night has no word (""), so it shows nothing.
func night_kind_text(n: int) -> String:
	match night_kind(n):
		&"first":
			return "the first night"
		&"calm":
			return "an easy night"
		&"hard":
			return "a hard night"
		&"boss":
			return "the boss night"
		&"final":
			return "the last night"
	return ""


## Units that can fight on your board tonight (+1 with the War Room's Battle plan).
func team_size() -> int:
	return team_size_for(night) + (1 if tonight.has(&"battle_plan") else 0)


func team_size_for(n: int) -> int:
	if n == 0:
		return FIRST_NIGHT_TEAM
	return TEAM_SIZE[clampi(n, 1, NIGHTS) - 1]


func enemy_type_for(n: int) -> EnemyTypeData:
	if n == 0:
		return rc.wild_animals
	return _types[clampi(n, 1, NIGHTS) - 1]


func modifiers_for(n: int) -> Array[NightModifierData]:
	var out: Array[NightModifierData] = []
	if n == 0:
		return out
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
			# Difficulty 4: a third one, from those left.
			if difficulty >= 4:
				var left: Array[NightModifierData] = []
				for m: NightModifierData in hurts:
					if not mods.has(m):
						left.append(m)
				if not left.is_empty():
					mods.append(left[mrng.bounded(left.size())])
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
	if p <= 0 or gold < p or not is_day():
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
	fit_board()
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
	# Night 0 has no day before it, so no Barracks guard (and no night buys).
	if night > 0:
		_barracks_guard()
	else:
		last_guard = null
		last_guard_gold = 0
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
	if night_state != null:
		night_state.return_shop()
	drill_tonight = false
	tonight.clear()
	if is_over():
		return
	night += 1
	_dawn()
	fit_board()
	night_state = null


## More units on the board than the team size (the night after a Battle plan): the extra ones go to the
## bench, the one on the highest hex first (the one a fight would leave out). With a full bench, a unit
## is sold for what it cost, as if you sold it.
func fit_board() -> void:
	var hexes: Array = board.keys()
	hexes.sort()
	while board.size() > team_size() and not hexes.is_empty():
		var h: int = hexes.pop_back()
		var o: OwnedUnit = board[h]
		board.erase(h)
		var slot: int = bench.find(null)
		if slot >= 0:
			bench[slot] = o
		else:
			gold += o.paid
			ledger["spent"] = int(ledger.get("spent", 0)) - o.paid
			pool.give(o.data, o.copies())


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


## Nights you got through (a won run counts all 10). Night 0 doesn't count.
func nights_survived() -> int:
	return NIGHTS if _won else maxi(0, night - 1)


## Renown this run earns (GDD section 4): 8 per night survived, 1 per fight won (night 0 fights don't
## count), 30 for a win, then +15% for each difficulty level.
func renown_earned() -> int:
	var r: int = 8 * nights_survived() + fights_won + (30 if _won else 0)
	if difficulty > 0:
		r = r * (100 + LEVEL_RENOWN_PCT * difficulty) / 100
	return r


## A day on the wall (none before night 0).
func is_day() -> bool:
	return night_state == null and not is_over() and night > 0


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


# ---------------------------------------------------------------- boons

const BOON_PICKS: int = 3


func boon_list() -> Array[BoonData]:
	var out: Array[BoonData] = []
	var all: BoonSet = BoonSet.default()
	for id: StringName in boons:
		var b: BoonData = all.by_id(id)
		if b != null:
			out.append(b)
	return out


## The boons offered after the night 5 boss: 3 you don't have yet, same seed = same 3.
func boon_choices(count: int = BOON_PICKS, retry: int = 0) -> Array[BoonData]:
	var left: Array[BoonData] = []
	for b: BoonData in BoonSet.default().boons:
		if not boons.has(b.id):
			left.append(b)
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.BOONS, 5, 5, retry + boons.size() * 10)
	var out: Array[BoonData] = []
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(rng.bounded(left.size())))
	return out


## Takes a boon for the rest of the run. Gold and castle boons pay out right away.
func add_boon(id: StringName) -> bool:
	var b: BoonData = BoonSet.default().by_id(id)
	if b == null or boons.has(id):
		return false
	boons.append(id)
	boon_pending = false
	gold += b.gold_now
	castle_max += b.castle_max
	castle_health = mini(castle_max, castle_health + b.castle_max)
	changed.emit()
	return true


# ---------------------------------------------------------------- save / load (GDD section 10)

## Everything a loaded run needs to carry on exactly where it was. The night map (enemy types,
## modifiers, the night 5 boss) is rolled again from the seed, so it isn't saved.
func to_dict() -> Dictionary:
	var b: Dictionary = {}
	for h: int in board:
		b[str(h)] = _unit_out(board[h])
	var bn: Array = []
	for o: OwnedUnit in bench:
		bn.append(_unit_out(o))
	var left: Dictionary = {}
	for id: StringName in pool.left:
		left[String(id)] = pool.left[id]
	var bo: Array = []
	for id: StringName in boons:
		bo.append(String(id))
	return {
		"seed": str(run_seed), "advisor": String(advisor), "difficulty": difficulty,
		"night": night, "gold": gold, "castle_health": castle_health, "castle_max": castle_max,
		"keep_tier": keep_tier, "ledger": ledger.duplicate(), "board": b, "bench": bn, "pool": left,
		"fights_won": fights_won, "fights_played": fights_played, "won": _won, "lost": _lost,
		"has_interest": has_interest, "drill_tonight": drill_tonight, "camp_ready_night": camp_ready_night,
		"repairs_bought": repairs_bought, "last_guard": _unit_out(last_guard), "last_guard_gold": last_guard_gold,
		"boons": bo, "boon_pending": boon_pending,
		"castle": _castle_out(),
		"bond_run": _ids_out(bond_run), "hangout_day": _ids_out(hangout_day),
		"night_state": night_state.to_dict() if night_state != null else null,
	}


static func from_dict(p_content: ContentSet, d: Dictionary) -> RunState:
	var r := RunState.new(p_content, int(String(d.get("seed", "0"))), StringName(String(d.get("advisor", "isolde"))), _difficulty_in(d))
	r.night = int(d.get("night", 1))
	r.gold = int(d.get("gold", 0))
	r.castle_health = int(d.get("castle_health", r.castle_health))
	r.castle_max = int(d.get("castle_max", r.castle_max))
	r.keep_tier = int(d.get("keep_tier", 1))
	r.ledger = {}
	var lg: Dictionary = d.get("ledger", {})
	for k: Variant in lg:
		r.ledger[String(k)] = int(lg[k])
	r.board = {}
	var b: Dictionary = d.get("board", {})
	for k: Variant in b:
		var o: OwnedUnit = r._unit_in(b[k])
		if o != null:
			r.board[int(str(k))] = o
	var bn: Array = d.get("bench", [])
	for i: int in mini(bn.size(), r.bench.size()):
		r.bench[i] = r._unit_in(bn[i])
	var left: Dictionary = d.get("pool", {})
	for k: Variant in left:
		r.pool.left[StringName(str(k))] = int(left[k])
	r.fights_won = int(d.get("fights_won", 0))
	r.fights_played = int(d.get("fights_played", 0))
	r._won = bool(d.get("won", false))
	r._lost = bool(d.get("lost", false))
	r.has_interest = bool(d.get("has_interest", false))
	r.drill_tonight = bool(d.get("drill_tonight", false))
	r.camp_ready_night = int(d.get("camp_ready_night", 1))
	r.repairs_bought = int(d.get("repairs_bought", 0))
	r.last_guard = r._unit_in(d.get("last_guard", null))
	r.last_guard_gold = int(d.get("last_guard_gold", 0))
	r.boons = []
	for id: Variant in d.get("boons", []):
		r.boons.append(StringName(str(id)))
	r.boon_pending = bool(d.get("boon_pending", false))
	r._castle_in(d.get("castle", null))
	r.bond_run = _ids_in(d.get("bond_run", {}))
	r.hangout_day = _ids_in(d.get("hangout_day", {}))
	var ns: Variant = d.get("night_state", null)
	r.night_state = null
	if ns is Dictionary and not bool(ns.get("over", false)):
		r.night_state = NightState.from_dict(r, ns)
	return r


## Saves from before difficulty levels had a story_mode switch.
static func _difficulty_in(d: Dictionary) -> int:
	if d.has("difficulty"):
		return int(d["difficulty"])
	return STORY if bool(d.get("story_mode", false)) else NORMAL


## The castle part of the save: buildings, buys and their waits (CastleBuys).
func _castle_out() -> Dictionary:
	var offer: Array = []
	for u: UnitData in hire_offer:
		offer.append(String(u.id))
	return {
		"buildings": _ids_out(buildings), "castle_level": castle_level, "bought": _ids_out(bought),
		"ready_night": _ids_out(ready_night), "tonight": _ids_out(tonight), "bought_today": _ids_out(bought_today),
		"power_today": power_today, "savings": savings, "loan_due": loan_due, "banners": _ids_out(banners),
		"champion": String(champion), "muster": _ids_out(pool.muster), "hire_offer": offer,
		"hire_offer_night": hire_offer_night,
	}


func _castle_in(v: Variant) -> void:
	if not (v is Dictionary):
		return
	var d: Dictionary = v
	buildings = _ids_in(d.get("buildings", {}))
	castle_level = int(d.get("castle_level", 1))
	bought = _ids_in(d.get("bought", {}))
	ready_night = _ids_in(d.get("ready_night", {}))
	tonight = _ids_in(d.get("tonight", {}))
	bought_today = _ids_in(d.get("bought_today", {}))
	power_today = int(d.get("power_today", 0))
	savings = int(d.get("savings", 0))
	loan_due = int(d.get("loan_due", 0))
	banners = _ids_in(d.get("banners", {}))
	champion = StringName(str(d.get("champion", "")))
	pool.muster = _ids_in(d.get("muster", {}))
	hire_offer.clear()
	for id: Variant in d.get("hire_offer", []):
		var u: UnitData = content.unit_by_id(StringName(str(id)))
		if u != null:
			hire_offer.append(u)
	hire_offer_night = int(d.get("hire_offer_night", 0))


## Id -> int (units, buildings, buys), for JSON and back.
static func _ids_out(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in src:
		out[String(k)] = int(src[k])
	return out


static func _ids_in(src: Variant) -> Dictionary:
	var out: Dictionary = {}
	if src is Dictionary:
		for k: Variant in src:
			out[StringName(str(k))] = int(src[k])
	return out


static func _unit_out(o: OwnedUnit) -> Variant:
	if o == null:
		return null
	return {"id": String(o.data.id), "star": o.star, "paid": o.paid}


func _unit_in(v: Variant) -> OwnedUnit:
	if not (v is Dictionary):
		return null
	var u: UnitData = content.unit_by_id(StringName(str(v.get("id", ""))))
	if u == null:
		return null
	return OwnedUnit.new(u, int(v.get("star", 1)), int(v.get("paid", 0)))
