## One run: night 0 (3 fights against wild animals), then 10 nights of 5 fights with a day before each
## (GDD sections 4 and 6).
## Headless: the screens read it and call its functions; nothing here touches Nodes.
class_name RunState
extends RefCounted

signal changed

const NIGHTS: int = 10
const FIGHTS_PER_NIGHT: int = 5
## Night 0, the first night: 3 fights against wild animals, no day before it.
const FIRST_NIGHT_FIGHTS: int = 3
const BENCH_SLOTS: int = 9
## Castle level 2 gives the bench a 10th slot (GDD section 6).
const BENCH_SLOTS_BIG: int = 10
const BENCH_BIG_CASTLE_LEVEL: int = 2
## Bond the advisor gives at the dawn after her heroine night.
const HEROINE_NIGHT_BOND: int = 2
const KINDS: Array[StringName] = [&"calm", &"normal", &"hard", &"normal", &"boss", &"normal", &"normal", &"hard", &"normal", &"final"]
## Difficulty (GDD section 6): -1 = Story, 0 = Normal, 1..5 = difficulty levels.
const STORY: int = -1
const NORMAL: int = 0
const MAX_DIFFICULTY: int = 5
## The gold, health and Renown numbers live in data/config/economy.tres (EconomyConfig). These names are
## kept for the screens and tests that read them.
static var START_GOLD: int = EconomyConfig.main().start_gold
static var CASTLE_HEALTH: int = EconomyConfig.main().castle_health
static var REPAIR_HEALTH: int = EconomyConfig.main().repair_health
static var WALLS_HEALTH: int = EconomyConfig.main().walls_health
static var LEVEL_REROLL_PRICE: int = EconomyConfig.main().level_reroll_price
## Drill at Training Field level 1 (data/buildings/training_field.tres).
static var DRILL_ATTACK_PM: int = _drill_level1()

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
## True after beating the night 5 boss, or after nights 2 and 7 (a small boon), until you pick a boon.
var boon_pending: bool = false
## Gear (CastleGear): the chest's spare pieces (up to 3), the piece waiting for "Who gets it?", the piece
## the trader brings at the dawn after a lost carrier fight, and whether gear is on (CastleGear.AUTO: with
## the Armory). A piece is {"id": StringName, "night": int}.
var gear_chest: Array[Dictionary] = []
var gear_pending: Dictionary = {}
var gear_buyback: Dictionary = {}
var gear_mode: int = CastleGear.AUTO
## Balance tests only (not saved): every carrier elite wears this piece.
var gear_test_piece: StringName = &""
## The night the pick waiting in boon_pending comes from: 5 (the boss) or 2 or 7 (a small boon).
var boon_from_night: int = 5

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
## Barracks level 3: the 3 guards you pick from in the day (CastleBuys.guard_offer()), for this night.
var guard_offer: Array[UnitData] = []
var guard_offer_night: int = 0
## Bond earned by castle buys that the profile hasn't been given yet: unit id -> amount. The Champion's +1
## for every night she fights and the Great Hall's Dinner. RunState doesn't hold the profile, so Game pays
## it (Bond.add) and clears this. champion_fought_night: the last night the Champion was on the board.
var bond_due: Dictionary = {}
## The normal night the advisor's heroine night is on (GDD section 15), -1 = none. Rolled from the seed.
var heroine_night: int = -1
var _heroine_bond_night: int = -1
var champion_fought_night: int = -1

## The play log (GDD section 10): one entry a night, oldest first. See log_entry_for().
## {"night": int, "kind": String, "enemy": String, "modifiers": Array[String], "buys": Array[String],
##  "wins": int, "losses": int, "castle_start": int, "castle_end": int, "castle_max": int, "boon": String}
var night_log: Array[Dictionary] = []
## Day buys since the last night started, for the next log entry.
var _day_buys: Array[String] = []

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
		castle_max += econ().story_castle_bonus
	if difficulty >= 5:
		castle_max -= econ().level5_castle_loss
	castle_health = castle_max
	gold = START_GOLD
	ledger = {"castle_income": 0, "interest": 0, "combat": 0, "spent": 0}
	_roll_nights()


## The run's gold, health and Renown numbers (data/config/economy.tres).
static func econ() -> EconomyConfig:
	return EconomyConfig.main()


static func _drill_level1() -> int:
	var tf: BuildingData = load("res://data/buildings/training_field.tres") as BuildingData
	var bd: BuyData = tf.buy_by_id(&"drill") if tf != null else null
	return bd.value_at(1) if bd != null else 0


## Night 0 is the first thing a run plays (start_night() opens it). For tools and screen previews that
## want a run that is already on the day before night 1: plays no fights, just moves on to that dawn.
func skip_first_night() -> void:
	if night != 0 or night_state != null:
		return
	night = 1
	_dawn()


# ---------------------------------------------------------------- the run map

## Story: enemies have 20% less health, and +20 castle health.
func story_mode() -> bool:
	return difficulty == STORY


## Extra enemy health per mille for this run's difficulty (Story -20%, levels 1 and 4 +5% each).
func enemy_health_pm() -> int:
	if story_mode():
		return econ().story_enemy_health_pm
	var pm: int = 0
	if difficulty >= 1:
		pm += econ().level_enemy_health_pm
	if difficulty >= 4:
		pm += econ().level_enemy_health_pm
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


## Units that can fight on your board tonight (+1 with the War Room's Battle plan, +2 at War Room level 3).
func team_size() -> int:
	return team_size_for(night) + CastleBuys.battle_plan_units(self)


func team_size_for(n: int) -> int:
	if n == 0:
		return econ().first_night_team
	return econ().team_size[clampi(n, 1, NIGHTS) - 1]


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


## A night modifier's number (NightModifierData.value) when it is on that night, else 0.
func modifier_value(n: int, id: StringName) -> int:
	for m: NightModifierData in modifiers_for(n):
		if m.id == id and m.heroine == &"":
			return m.value
	return 0


## The sum of tonight's modifier values with this effect (0 when none has it). A heroine night is left
## out: it only works if she fights (NightState applies it).
func modifier_effect(n: int, e: NightModifierData.Effect) -> int:
	var v: int = 0
	for m: NightModifierData in modifiers_for(n):
		if m.effect == e and m.heroine == &"":
			v += m.value
	return v


func has_modifier_effect(n: int, e: NightModifierData.Effect) -> bool:
	for m: NightModifierData in modifiers_for(n):
		if m.effect == e and m.heroine == &"":
			return true
	return false


## Night n's heroine night (the advisor's), or null.
func heroine_mod(n: int) -> NightModifierData:
	for m: NightModifierData in modifiers_for(n):
		if m.heroine != &"":
			return m
	return null


## The dawn after the advisor's night: she gave +HEROINE_NIGHT_BOND bond (the day screen says so).
func is_dawn_after_heroine_night() -> bool:
	return heroine_night > 0 and night == heroine_night + 1


## The hard nights of this run (3 and 8): the run map marks them from the start (GDD rule 4).
func hard_nights() -> Array[int]:
	var out: Array[int] = []
	for n: int in range(1, NIGHTS + 1):
		if night_kind(n) == &"hard":
			out.append(n)
	return out


## What the run map can always show about a night, scouted or not (GDD section 4):
## {"night", "kind" (&"calm", &"normal", &"hard", &"boss", &"final"), "modifier_count", "boss" (UnitData or null)}.
## A boss night's count is 0: it has a boss rule instead.
func night_summary(n: int) -> Dictionary:
	return {"night": n, "kind": night_kind(n), "modifier_count": modifiers_for(n).size(), "boss": boss_for(n)}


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
		_mods.append([] as Array[NightModifierData])
	_roll_modifiers()


## Night modifiers for the whole run (GDD section 5, "Night modifiers"), all from the seed at the start.
## Hard nights are rolled first, so they get their Hurt and Twist; then the normal nights take one each
## from what is left (the advisor's heroine night stands in for one of them). No modifier comes twice in
## a run. If a list runs dry, the night takes the nearest kind that is left (and only when every one is
## used up, one that came before).
func _roll_modifiers() -> void:
	var used: Array[NightModifierData] = []
	var rngs: Dictionary[int, Pcg32] = {}
	for n: int in range(1, NIGHTS + 1):
		rngs[n] = RngStreams.make(run_seed, RngStreams.Stream.NIGHT_MODIFIER, n, 0)
	var hurt: Array = [NightModifierData.Kind.HURT]
	var twist: Array = [NightModifierData.Kind.TWIST]
	# Hard nights, one slot at a time over both nights, so each gets its Hurt before any gets a third.
	for n: int in hard_nights():
		# A heavy Hurt; a mild one once the heavy ones are used.
		_take(n, used, rngs[n], [_pool(used, n, hurt, true), _pool(used, n, hurt, false), _pool(used, n, twist, false)])
	for n: int in hard_nights():
		_take(n, used, rngs[n], [_pool(used, n, twist, false), _pool(used, n, hurt, false)])
	if difficulty >= 4:
		# Difficulty 4: a third one, a Hurt if one is left, else a Twist.
		for n: int in hard_nights():
			_take(n, used, rngs[n], [_pool(used, n, hurt, false), _pool(used, n, twist, false)])
	# The advisor's heroine night takes one normal night, picked from the seed (GDD section 15).
	heroine_night = -1
	var hn: NightModifierData = rc.heroine_night(advisor)
	if hn != null:
		var normal: Array[int] = []
		for n: int in range(1, NIGHTS + 1):
			if night_kind(n) == &"normal":
				normal.append(n)
		heroine_night = normal[RngStreams.make(run_seed, RngStreams.Stream.NIGHT_MODIFIER, 0, 1).bounded(normal.size())]
		_mods[heroine_night - 1].append(hn)
	var any: Array = [NightModifierData.Kind.HELP, NightModifierData.Kind.TWIST, NightModifierData.Kind.HURT]
	var none: Array[NightModifierData] = []
	for n: int in range(1, NIGHTS + 1):
		if night_kind(n) == &"normal" and n != heroine_night:
			_take(n, used, rngs[n], [_pool(used, n, any, false, true), _pool(none, n, any, false, true)])


## The modifiers of these kinds not yet used. heavy_only: heavy Hurts only. no_heavy: never a heavy
## Hurt (they only come on hard nights). Never one with the same effect as a modifier already on the night.
func _pool(used: Array[NightModifierData], n: int, kinds: Array, heavy_only: bool,
		no_heavy: bool = false) -> Array[NightModifierData]:
	var tonight: Array = _mods[n - 1]
	var out: Array[NightModifierData] = []
	for m: NightModifierData in rc.modifiers:
		if used.has(m) or not kinds.has(m.kind) or (heavy_only and not m.heavy) or (no_heavy and m.heavy):
			continue
		var clash: bool = false
		for t: NightModifierData in tonight:
			clash = clash or t.effect == m.effect
		if not clash:
			out.append(m)
	return out


## Picks one from the first list that isn't empty and adds it to night n.
func _take(n: int, used: Array[NightModifierData], mrng: Pcg32, pools: Array) -> void:
	for p: Array[NightModifierData] in pools:
		if not p.is_empty():
			var m: NightModifierData = p[mrng.bounded(p.size())]
			_mods[n - 1].append(m)
			used.append(m)
			return


# ---------------------------------------------------------------- day

func _dawn() -> void:
	ledger = {"castle_income": 0, "interest": 0, "combat": 0, "spent": 0}
	if night_state != null:
		ledger["combat"] = night_state.combat_gold
		ledger["interest"] = night_state.interest_gold
		ledger["spent"] = night_state.spent_gold
	var income: int = econ().income_base + night
	gold += income
	ledger["castle_income"] = income
	power_today = 0
	bought_today.clear()
	_pay_loan()
	# Walls: the builders fix 1 / 2 / 3 health every dawn.
	castle_health = mini(castle_max, castle_health + building_level(&"walls"))
	changed.emit()


## The Bank's Loan is paid back at dawn, as much as your gold allows. What you can't pay stays owed and is
## paid at the next dawn (GDD section 6). The day ledger shows it as "loan" (and in "spent").
func _pay_loan() -> void:
	ledger["loan"] = 0
	if loan_due <= 0:
		return
	var back: int = mini(gold, loan_due)
	gold -= back
	loan_due -= back
	ledger["spent"] = int(ledger.get("spent", 0)) + back
	ledger["loan"] = back


## The castle for this run: building levels and castle level from the Profile (Castle.levels()).
## Call it before night 1. The Walls add 5 max health per level.
func use_castle(levels: Dictionary, p_castle_level: int) -> void:
	var full: bool = castle_health >= castle_max
	castle_max -= WALLS_HEALTH * building_level(&"walls")
	buildings = levels.duplicate()
	castle_level = p_castle_level
	_fit_bench()
	castle_max += WALLS_HEALTH * building_level(&"walls")
	if full:
		castle_health = castle_max
	castle_health = mini(castle_health, castle_max)
	changed.emit()


## Bench slots this run: 9, or 10 from castle level 2.
func bench_slots() -> int:
	return BENCH_SLOTS_BIG if castle_level >= BENCH_BIG_CASTLE_LEVEL else BENCH_SLOTS


## Grows the bench to bench_slots() (never shrinks it under a unit).
func _fit_bench() -> void:
	if bench.size() < bench_slots():
		bench.resize(bench_slots())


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
	return 0 if keep_tier >= 4 else econ().keep_prices[keep_tier - 1]


func upgrade_keep() -> bool:
	var p: int = keep_price()
	if p <= 0 or gold < p or not is_day():
		return false
	spend(p)
	keep_tier += 1
	note_buy("Upgrade Keep to tier %d" % keep_tier)
	changed.emit()
	return true


func repair_price() -> int:
	return econ().repair_price + econ().repair_step * repairs_bought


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
	gear_buyback = {}   # the trader waits only for the one dawn
	var ns := NightState.new(self)
	night_state = ns
	ledger = {"castle_income": 0, "interest": 0, "combat": 0, "spent": 0}
	if has_interest:
		var i: int = mini(econ().interest_max, gold / econ().interest_step)
		gold += i
		ns.interest_gold = i
		ledger["interest"] = i
	if savings > 0:
		var sv: int = econ().savings_gold * savings
		gold += sv
		ns.interest_gold += sv
		ledger["interest"] = int(ledger.get("interest", 0)) + sv
	if tonight.has(&"trader"):
		ns.free_rerolls = CastleBuys.trader_rerolls(self)
	# Night 0 has no day before it, so no Barracks guard (and no night buys).
	if night > 0:
		_barracks_guard()
	else:
		last_guard = null
		last_guard_gold = 0
	ns.begin()
	_log_night_start()
	changed.emit()
	return ns


## Barracks level 1: a random 1-cost unit joins your bench (from night 5 on: 2 gold instead).
## Level 2: a copy of a 1- or 2-cost unit you own, every night. Level 3: in the day you pick 1 of 3 copies
## of 1-, 2- or 3-cost units you own (CastleBuys "guard"); if you didn't, one of the 3 joins now.
## With a full bench, or nothing to copy left in the pool: 2 gold.
func _barracks_guard() -> void:
	last_guard = null
	last_guard_gold = 0
	var lvl: int = building_level(&"barracks")
	if lvl <= 0 or (lvl >= 3 and bought_today.has(&"guard")):
		return
	var slot: int = bench.find(null)
	var bg: int = econ().barracks_gold
	if (night >= econ().barracks_gold_night and lvl == 1) or slot < 0:
		last_guard_gold = bg
		gold += bg
		return
	if lvl >= 3:
		var offer: Array[UnitData] = CastleBuys.guard_offer(self)
		if offer.is_empty():
			last_guard_gold = bg
			gold += bg
			return
		var pick: UnitData = offer[RngStreams.make(run_seed, RngStreams.Stream.SHOP, night, 0, 997).bounded(offer.size())]
		pool.take(pick)
		last_guard = OwnedUnit.new(pick, 1, 0)
		bench[slot] = last_guard
		combine_all()
		return
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.SHOP, night, 0, 999)
	var ones: Array[UnitData] = []
	var total: int = 0
	if lvl >= 2:
		var top_cost: int = 3 if lvl >= 3 else 2
		for o: OwnedUnit in all_units():
			if o.data.cost <= top_cost and pool.count(o.data) > 0 and not ones.has(o.data):
				ones.append(o.data)
				total += pool.count(o.data)
	if ones.is_empty():
		for u: UnitData in content.units_of_cost(1):
			if pool.count(u) > 0:
				ones.append(u)
				total += pool.count(u)
	if total <= 0:
		last_guard_gold = bg
		gold += bg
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
	_log_night_end()
	if night_state != null:
		night_state.return_shop()
	drill_tonight = false
	tonight.clear()
	if is_over():
		return
	_offer_small_boon()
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
			CastleGear.take_off(self, o)
			gold += o.paid
			ledger["spent"] = int(ledger.get("spent", 0)) - o.paid
			pool.give(o.data, o.copies())


func _finish(won_run: bool) -> void:
	if won_run:
		_won = true
	else:
		_lost = true
		castle_health = 0
	_log_night_end()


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
	var total: int = 0
	for row: Dictionary in renown_rows():
		total += int(row["value"])
	return total


## The Renown of this run as rows that add up to renown_earned(), for the run end screen:
## [{"id": StringName, "label": String, "value": int}]. Rows: nights, fights (and win when you won),
## then the difficulty bonus on levels 1 to 5 ("Difficulty level 2: +30%").
func renown_rows() -> Array[Dictionary]:
	var e: EconomyConfig = econ()
	var rows: Array[Dictionary] = []
	var nights: int = nights_survived()
	rows.append({"id": &"nights", "label": "%d night%s survived" % [nights, "" if nights == 1 else "s"],
			"value": e.renown_per_night * nights})
	rows.append({"id": &"fights", "label": "%d fight%s won" % [fights_won, "" if fights_won == 1 else "s"],
			"value": e.renown_per_win * fights_won})
	if _won:
		rows.append({"id": &"win", "label": "You won the run", "value": e.renown_run_win})
	if difficulty > 0:
		var base: int = 0
		for row: Dictionary in rows:
			base += int(row["value"])
		var pct: int = e.renown_level_pct * difficulty
		rows.append({"id": &"difficulty", "label": "Difficulty level %d: +%d%%" % [difficulty, pct],
				"value": base * (100 + pct) / 100 - base})
	return rows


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
					keep.short += other.short
					CastleGear.merge(self, keep, other)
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


# ---------------------------------------------------------------- play log (GDD section 10)

## Bond for a unit, paid into the profile by Game (bond_due).
func add_bond_due(id: StringName, amount: int) -> void:
	bond_due[id] = int(bond_due.get(id, 0)) + amount


## A day buy, for the next night's log entry (CastleBuys.buy, upgrade_keep).
func note_buy(what: String) -> void:
	_day_buys.append(what)


## The log entry of night n, or {} when that night hasn't started.
func log_entry_for(n: int) -> Dictionary:
	for e: Dictionary in night_log:
		if int(e["night"]) == n:
			return e
	return {}


func _log_night_start() -> void:
	if not log_entry_for(night).is_empty():
		return
	var mods: Array[String] = []
	for m: NightModifierData in modifiers_for(night):
		mods.append(m.display_name)
	var et: EnemyTypeData = enemy_type_for(night)
	night_log.append({"night": night, "kind": String(night_kind(night)), "enemy": et.display_name if et != null else "",
			"modifiers": mods, "buys": _day_buys.duplicate(), "wins": 0, "losses": 0, "castle_start": castle_health,
			"castle_end": castle_health, "castle_max": castle_max, "boon": ""})
	_day_buys.clear()


## A fight of tonight was won or lost (NightState.finish_fight).
func _log_fight(won_fight: bool) -> void:
	var e: Dictionary = log_entry_for(night)
	if e.is_empty():
		return
	e["wins" if won_fight else "losses"] = int(e["wins" if won_fight else "losses"]) + 1
	e["castle_end"] = castle_health


func _log_night_end() -> void:
	# The advisor's night: she gives bond at the dawn after it, won or lost, whether she fought or not.
	if night == heroine_night and _heroine_bond_night != night:
		_heroine_bond_night = night
		add_bond_due(advisor, HEROINE_NIGHT_BOND)
	# Champion: +1 bond for the night she fought (paid by Game, which holds the profile).
	if champion != &"" and champion_fought_night == night:
		add_bond_due(champion, 1)
		champion_fought_night = -1
	var e: Dictionary = log_entry_for(night)
	if not e.is_empty():
		e["castle_end"] = castle_health
		e["castle_max"] = castle_max


# ---------------------------------------------------------------- boons

const BOON_PICKS: int = 3
## A small boon pick comes after these nights (GDD section 6, "Boons").
const SMALL_BOON_NIGHTS: Array[int] = [2, 7]


func boon_list() -> Array[BoonData]:
	var out: Array[BoonData] = []
	var all: BoonSet = BoonSet.default()
	for id: StringName in boons:
		var b: BoonData = all.by_id(id)
		if b != null:
			out.append(b)
	return out


## The boons offered by the pick waiting now: after the night 5 boss (and for the Chapel's Blessing),
## 3 boons you don't have yet; after nights 2 and 7, small_boon_choices(). Same seed = same 3.
func boon_choices(count: int = BOON_PICKS, retry: int = 0) -> Array[BoonData]:
	if boon_pick_is_small():
		return small_boon_choices(count)
	var left: Array[BoonData] = []
	for b: BoonData in BoonSet.default().boons:
		if not b.small and not boons.has(b.id):
			left.append(b)
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.BOONS, 5, 5, retry + boons.size() * 10)
	var out: Array[BoonData] = []
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(rng.bounded(left.size())))
	return out


## True when the pick waiting now is a small boon (after night 2 or 7).
func boon_pick_is_small() -> bool:
	return boon_pending and SMALL_BOON_NIGHTS.has(boon_from_night)


## The small boons offered after night 2 or 7: 3 you don't have yet, and the first is tied to a trait one of
## your board units has (when there is one left for those traits), so the pick pushes a build.
func small_boon_choices(count: int = BOON_PICKS) -> Array[BoonData]:
	var on_board: Dictionary = {}
	for h: Variant in board:
		for t: TraitData in (board[h] as OwnedUnit).data.traits:
			on_board[t.id] = true
	var tied: Array[BoonData] = []
	var left: Array[BoonData] = []
	for b: BoonData in BoonSet.default().boons:
		if b.small and not boons.has(b.id):
			left.append(b)
			if b.who == BoonData.Who.TRAIT and on_board.has(b.trait_id):
				tied.append(b)
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.BOONS, boon_from_night, 2, boons.size())
	var out: Array[BoonData] = []
	if count > 0 and not tied.is_empty():
		var first: BoonData = tied[rng.bounded(tied.size())]
		out.append(first)
		left.erase(first)
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(rng.bounded(left.size())))
	return out


## After night 2 or 7 (RunState._end_night): a small boon pick waits before the day.
func _offer_small_boon() -> void:
	if not SMALL_BOON_NIGHTS.has(night) or boon_pending:
		return
	boon_pending = true
	boon_from_night = night


## Takes a boon for the rest of the run. Gold and castle boons pay out right away.
func add_boon(id: StringName) -> bool:
	var b: BoonData = BoonSet.default().by_id(id)
	if b == null or boons.has(id):
		return false
	boons.append(id)
	if boon_pending:
		# A picked boon goes on the log line of the night it came from; a Blessing is a day buy.
		var e: Dictionary = log_entry_for(boon_from_night)
		if not e.is_empty():
			e["boon"] = b.display_name
	boon_pending = false
	boon_from_night = 5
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
		"boons": bo, "boon_pending": boon_pending, "boon_from_night": boon_from_night,
		"castle": _castle_out(),
		"bond_run": _ids_out(bond_run), "hangout_day": _ids_out(hangout_day),
		"night_state": night_state.to_dict() if night_state != null else null,
		"log": night_log.duplicate(true), "day_buys": _day_buys.duplicate(),
		"bond_due": _ids_out(bond_due), "champion_fought_night": champion_fought_night,
		"gear": CastleGear.save_out(self),
	}


static func from_dict(p_content: ContentSet, d: Dictionary) -> RunState:
	var r: RunState = RunState.new(p_content, int(String(d.get("seed", "0"))), StringName(String(d.get("advisor", "isolde"))), _difficulty_in(d)) if not bool(d.get("tutorial", false)) else TutorialRun.new(p_content, int(String(d.get("seed", "0"))))   # r3tut
	if r is TutorialRun:   # r3tut
		(r as TutorialRun).tutorial_over = bool(d.get("tutorial_over", false))   # r3tut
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
	if bn.size() > r.bench.size():
		r.bench.resize(mini(bn.size(), BENCH_SLOTS_BIG))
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
	r.boon_from_night = int(d.get("boon_from_night", 5))
	r._castle_in(d.get("castle", null))
	r._fit_bench()
	r.bond_run = _ids_in(d.get("bond_run", {}))
	r.hangout_day = _ids_in(d.get("hangout_day", {}))
	r.night_log = log_in(d.get("log", []))
	r._day_buys = _strings_in(d.get("day_buys", []))
	r.bond_due = _ids_in(d.get("bond_due", {}))
	r.champion_fought_night = int(d.get("champion_fought_night", -1))
	CastleGear.save_in(r, d.get("gear", null))
	var ns: Variant = d.get("night_state", null)
	r.night_state = null
	if ns is Dictionary and not bool(ns.get("over", false)):
		r.night_state = NightState.from_dict(r, ns)
	return r


## A play log from JSON (numbers come back as floats): the same shape as night_log.
static func log_in(v: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not (v is Array):
		return out
	for item: Variant in v:
		if not (item is Dictionary):
			continue
		var e: Dictionary = item
		out.append({"night": int(e.get("night", 0)), "kind": str(e.get("kind", "")), "enemy": str(e.get("enemy", "")),
				"modifiers": _strings_in(e.get("modifiers", [])), "buys": _strings_in(e.get("buys", [])),
				"wins": int(e.get("wins", 0)), "losses": int(e.get("losses", 0)),
				"castle_start": int(e.get("castle_start", 0)), "castle_end": int(e.get("castle_end", 0)),
				"castle_max": int(e.get("castle_max", 0)), "boon": str(e.get("boon", ""))})
	return out


static func _strings_in(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for x: Variant in v:
			out.append(str(x))
	return out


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
		"hire_offer_night": hire_offer_night, "guard_offer": _data_ids(guard_offer), "guard_offer_night": guard_offer_night,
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
	guard_offer.clear()
	for id: Variant in d.get("guard_offer", []):
		var g: UnitData = content.unit_by_id(StringName(str(id)))
		if g != null:
			guard_offer.append(g)
	guard_offer_night = int(d.get("guard_offer_night", 0))


static func _data_ids(list: Array[UnitData]) -> Array:
	var out: Array = []
	for u: UnitData in list:
		out.append(String(u.id))
	return out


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
	var out: Dictionary = {"id": String(o.data.id), "star": o.star, "paid": o.paid, "short": o.short}
	if o.gear != &"":
		out["gear"] = String(o.gear)
		out["gear_night"] = o.gear_night
	return out


func _unit_in(v: Variant) -> OwnedUnit:
	if not (v is Dictionary):
		return null
	var u: UnitData = content.unit_by_id(StringName(str(v.get("id", ""))))
	if u == null:
		return null
	var o := OwnedUnit.new(u, int(v.get("star", 1)), int(v.get("paid", 0)))
	o.short = int(v.get("short", 0))
	if CastleGear.data(StringName(str(v.get("gear", "")))) != null:
		o.gear = StringName(str(v.get("gear", "")))
		o.gear_night = int(v.get("gear_night", 0))
	return o
