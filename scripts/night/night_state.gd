## One night of the autobattler, played by hand (GDD §3, §4; M2a). Pure logic, no Nodes, no Settings:
## the screen (scenes/night) and the tests drive it with actions, and every action that changes
## something is written to the input log, so the same options + the same log = the same night.
##
## Order of a night: start gold -> Night Effect and enemy type -> tonight's units -> waves for every
## fight -> partner on the bench (auto-placed) -> (prep -> fight -> result [-> Midnight Bonus]) x F
## -> night end (night survived +5, bench sold).
class_name NightState
extends RefCounted

enum Zone { BENCH, BOARD }
enum Phase { PREP, FIGHT, OVER }

## The temporary 10th bench slot for a free unit when the bench is full (GDD §4 Midnight Bonus).
const EXTRA_SLOT: int = 9

var content: ContentSet
var cfg: EconomyConfig
var opts: NightOptions
## The options as they were when the night started (saved with the log).
var start_options: Dictionary = {}
var night: int = 1
var fights: int = 6
var fight: int = 1
var phase: Phase = Phase.PREP

var castle: CastleState
var gold: int = 0
## Every gold change: [source, amount] (GDD §3 gold log).
var gold_log: Array[Array] = []
var bonus_levels: int = 0
## Level Ups bought in this prep (max cfg.level_ups_per_prep(run), GDD §3) and in the whole night.
var level_ups_this_prep: int = 0
var level_ups: int = 0

var partner: UnitData
var night_effect: NightEffectData
var enemy_type: EnemyTypeData
var buffs: NightBuffs
var tonight: Array[UnitData] = []
var tonight_counts: PackedInt32Array = PackedInt32Array()
## Units per cost in your company (tonight's list + the partner): the short-tier odds rule compares to this.
var company_counts: PackedInt32Array = PackedInt32Array()
var copies_left: Dictionary[StringName, int] = {}
var shop: Array[UnitData] = []
## Shop slots holding one of last night's units ("Back" tag; first shop of nights 2-4).
var shop_back: Array[bool] = []
var shop_locked: bool = false
var free_rerolls: int = 0
## Market: a free reroll waiting before this fight (after Midnight). Not kept for later fights.
var market_reroll: bool = false

## Bench slots 0-8, plus the temporary slot 9.
var bench: Array[OwnedUnit] = []
var board: Dictionary[int, OwnedUnit] = {}
var last_hex: Dictionary[StringName, int] = {}
var waves: Array = []            # Array[UnitPlacement] per fight
var wave_kinds: PackedInt32Array = PackedInt32Array()
## Tonight's boss (nights 2 and 4, M4), or null.
var boss: UnitData
## Final-boss retries so far (each one gets a new seed: retry_index in every stream).
var retry: int = 0
## Bounty is on for this night's big fight.
var bounty: bool = false
## Results for the run: the boss was beaten / the Bounty fight was won.
var boss_beaten: bool = false
var bounty_won: bool = false
## Castle damage from the last lost Bounty fight (shown with the result).
var last_bounty_damage: int = 0
## The free Old Comrades unit tonight (for the dawn card / prep message), or null.
var comrade: UnitData

var midnight: MidnightBonusData
var midnight_text: String = ""
var last_result: FightResult
var last_castle_damage: int = 0
var last_gold_gain: int = 0
var results: Array[FightResult] = []
var bench_sold: int = 0
var last_message: String = ""
var extra_slot_warned: bool = false
## Rerolls this night (the tutorial watches it).
var rerolls: int = 0
## Next fixed shop to use (tutorial).
var _forced_shop: int = 0
## Set by a load: the game closed during this fight, so it plays again from its seed (board locked).
var pending_fight: bool = false

## Input log: one Dictionary per action ({"t": ms, "a": name, ...}). The screen sets clock_ms.
var input_log: Array[Dictionary] = []
var clock_ms: int = 0
var _replaying: bool = false

var _shop_rng: Pcg32
var _next_uid: int = 1
var _fight_board: Array[OwnedUnit] = []
## Unit ids on the board at the start of each fight (bond: +1 per win, GDD §7). The partner is marked "*id".
var fight_boards: Array[PackedStringArray] = []
## The field at the last fight start, as "hex:group:cost" (formation memory for the next night).
var last_formation: PackedStringArray = PackedStringArray()
## The partner's row at each fight start (-1 = not on the field), for her ask.
var fight_partner_rows: PackedInt32Array = PackedInt32Array()
## Her ask is done tonight, and the fight that did it (-1 = not yet).
var ask_done_fight: int = -1


func _init(p_content: ContentSet, p_opts: NightOptions) -> void:
	content = p_content
	cfg = content.config
	opts = p_opts
	start_options = opts.to_dict()
	night = opts.night
	fights = cfg.fights_in_night(night)
	castle = CastleState.new(cfg)
	castle.castle_health = opts.castle_health
	castle.damage_less = opts.relic_less_castle_damage
	buffs = NightBuffs.new(cfg)
	bench.resize(cfg.bench_size + 1)
	partner = content.unit_by_id(opts.partner) if opts.partner != NightOptions.NONE else null
	_shop_rng = RngStreams.make(opts.run_seed, RngStreams.Stream.SHOP, night, 0)
	_gold("start gold", opts.start_gold)
	if opts.night_pay > 0:
		_gold("night pay", opts.night_pay)
	free_rerolls = opts.free_rerolls
	_pick_night_effect()
	_apply_relics()
	_pick_enemy_type()
	_pick_tonight()
	_make_waves()
	_place_partner()
	_place_hired()
	_place_comrade()
	_new_shop()
	_bring_back()


# ================================================================ queries

func level() -> int:
	return mini(opts.start_level + ((fight - 1) >> 1) + bonus_levels, cfg.max_level)


func board_limit() -> int:
	return level()


## The fight after which the Midnight Bonus comes.
func midnight_after() -> int:
	return (fights + 1) >> 1


func is_big_fight() -> bool:
	return fight == fights


func is_over() -> bool:
	return phase == Phase.OVER


## Gold the next fight pays (GDD §4 purse): [lose, win]. The partner perk counts when she is on the field.
func next_fight_income() -> Vector2i:
	var lose: int = cfg.gold_per_fight
	var win: int = lose + cfg.gold_per_win
	if opts.perk_gold_per_win > 0 and board.values().any(func(u: OwnedUnit) -> bool: return u.is_partner):
		win += opts.perk_gold_per_win
	if is_boss_fight():
		win += cfg.gold_boss
	if bounty and is_big_fight():
		win += cfg.gold_bounty_win
	return Vector2i(lose, win)


func can_level_up() -> bool:
	return level_ups_this_prep < level_ups_allowed() and level() < cfg.max_level and gold >= level_up_price() and phase == Phase.PREP


## Level Ups per prep: 0 on run 1, 1 on runs 2-3, 2 from run 4 (GDD §3).
func level_ups_allowed() -> int:
	return cfg.level_ups_per_prep(opts.run_number)


## 2 x current level (Tactician: half, rounded down).
func level_up_price() -> int:
	var p: int = cfg.level_up_price_per_level * level()
	return p >> 1 if opts.level_up_half else p


## The night the partner turns 2★: her own partner_2star_night (default 3), or the run's override
## (Sworn Shield: one night earlier).
func partner_2star_night() -> int:
	if opts.partner_2star_night > 0:
		return opts.partner_2star_night
	return partner.partner_2star_night if partner != null else 3


## The partner's stars tonight: 1★ before her 2★ night, 2★ from it.
func partner_star() -> int:
	return 2 if night >= partner_2star_night() else 1


func reroll_price() -> int:
	if free_rerolls > 0 or market_reroll:
		return 0
	return opts.reroll_price if opts.reroll_price > 0 else cfg.reroll_price


func wave() -> Array[UnitPlacement]:
	var w: Array[UnitPlacement] = []
	w.assign(waves[clampi(fight, 1, fights) - 1])
	return w


## "Lose = -X castle health" if every enemy lives (shown in prep).
func stake() -> int:
	var threat: int = 0
	for p: UnitPlacement in wave():
		threat += p.data.threat
	var extra: int = cfg.bounty_loss_damage if bounty and is_big_fight() else 0
	return maxi(1, CastleState.loss_damage(night, threat, is_big_fight(), cfg) - castle.damage_less) + extra


## Is tonight's big fight a boss fight?
func is_boss_night() -> bool:
	return boss != null


## The current fight is a boss fight.
func is_boss_fight() -> bool:
	return is_big_fight() and boss != null


## Bounty can be switched now: run 4+, nights 1-3, in the big fight's prep (never on a retry).
func can_toggle_bounty() -> bool:
	return opts.bounty_allowed and night <= 3 and fight == fights and phase == Phase.PREP and retry == 0


func bench_free_slot() -> int:
	for i: int in cfg.bench_size:
		if bench[i] == null:
			return i
	return -1


func unit_at(zone: Zone, idx: int) -> OwnedUnit:
	if zone == Zone.BENCH:
		return bench[idx] if idx >= 0 and idx < bench.size() else null
	return board.get(idx, null)


func partner_on_board() -> bool:
	for h: int in board:
		if board[h].is_partner:
			return true
	return false


## Different units on the board per trait, with tonight's +1s (what the trait list shows).
func trait_counts() -> Dictionary[StringName, int]:
	var seen: Dictionary[StringName, bool] = {}
	var out: Dictionary[StringName, int] = {}
	for h: int in board:
		var d: UnitData = board[h].data
		if seen.has(d.id):
			continue
		seen[d.id] = true
		for t: TraitData in d.traits():
			out[t.id] = out.get(t.id, 0) + 1
	var extra: Dictionary[StringName, int] = buffs.fight_trait_bonus(partner_on_board())
	for tid: StringName in extra:
		if out.has(tid):
			out[tid] += extra[tid]
	return out


## Copies of a unit you own (bench and board), by star.
func owned_count(id: StringName, star: int) -> int:
	var n: int = 0
	for u: OwnedUnit in _all_owned():
		if u.data.id == id and u.star == star and not u.is_partner:
			n += 1
	return n


## "Good pick" glow (GDD §4): shares a trait with 2+ units on your board and has 2+ copies left.
func is_good_pick(slot: int) -> bool:
	if slot < 0 or slot >= shop.size() or shop[slot] == null:
		return false
	var d: UnitData = shop[slot]
	if copies_left.get(d.id, 0) < 2:
		return false
	for t: TraitData in d.traits():
		var n: int = 0
		var seen: Dictionary[StringName, bool] = {}
		for h: int in board:
			var b: UnitData = board[h].data
			if not seen.has(b.id) and b.id != d.id and b.has_trait(t.id):
				seen[b.id] = true
				n += 1
		if n >= 2:
			return true
	return false


## The odds for a level, after the short-tier rule (per 100,000 by cost).
func odds(for_level: int) -> PackedInt32Array:
	return ShopOdds.weights(cfg, for_level, tonight_counts, company_counts)


## Gold check (GDD §3): start gold + gold in - gold spent = gold now.
func gold_log_total() -> int:
	var t: int = 0
	for e: Array in gold_log:
		t += int(e[1])
	return t


# ================================================================ actions (logged)

## Buy the unit in a shop slot. The copy that finishes a combine can always be bought, even with a full bench.
func buy(slot: int) -> bool:
	if phase != Phase.PREP:
		return _fail("Not now")
	if slot < 0 or slot >= shop.size() or shop[slot] == null:
		return _fail("Empty slot")
	var d: UnitData = shop[slot]
	var price: int = price_of(d)
	if gold < price:
		return _fail("Not enough gold")
	var combines: bool = owned_count(d.id, 1) >= 2
	var target: Array = []
	if not combines:
		target = _auto_spot(d) if opts.auto_place else []
		if target.is_empty():
			var s: int = bench_free_slot()
			if s < 0:
				return _fail("Bench is full")
			target = [Zone.BENCH, s]
	shop[slot] = null
	_gold("buy", -price)
	var u: OwnedUnit = _new_unit(d, 1)
	u.paid = price
	_log({"a": "buy", "s": slot})
	if combines:
		_combine_with(u)
	else:
		_put(u, target[0], target[1])
		_combine_all(d.id)
	return true


## Sell the unit at a spot: you get back exactly what you paid. The partner can't be sold.
func sell(zone: Zone, idx: int) -> bool:
	if phase != Phase.PREP:
		return _fail("Not now")
	var u: OwnedUnit = unit_at(zone, idx)
	if u == null:
		return _fail("Nothing to sell here")
	if u.is_partner:
		return _fail("Your partner stays with you")
	_remove(zone, idx)
	_return_copies(u)
	if u.paid > 0:
		_gold("sell", u.paid)
	_log({"a": "sell", "z": zone, "i": idx})
	return true


## Move (or swap) a unit between two spots. The board holds max `level` units.
func move(from_zone: Zone, from_idx: int, to_zone: Zone, to_idx: int) -> bool:
	if phase != Phase.PREP:
		return _fail("Not now")
	var u: OwnedUnit = unit_at(from_zone, from_idx)
	if u == null:
		return _fail("Empty")
	if from_zone == to_zone and from_idx == to_idx:
		return true
	if to_zone == Zone.BOARD and not Hex.is_player_side(to_idx):
		return _fail("Only on your side")
	if to_zone == Zone.BENCH and (to_idx < 0 or to_idx >= cfg.bench_size):
		return _fail("No room there")
	var other: OwnedUnit = unit_at(to_zone, to_idx)
	if other == null and to_zone == Zone.BOARD and from_zone == Zone.BENCH and board.size() >= board_limit():
		return _fail("Board full (%d/%d)" % [board.size(), board_limit()])
	_remove(from_zone, from_idx)
	if other != null:
		_remove(to_zone, to_idx)
		_put(other, from_zone, from_idx)
	_put(u, to_zone, to_idx)
	_log({"a": "move", "fz": from_zone, "fi": from_idx, "tz": to_zone, "ti": to_idx})
	return true


func reroll() -> bool:
	if phase != Phase.PREP:
		return _fail("Not now")
	var price: int = reroll_price()
	if gold < price:
		return _fail("Not enough gold")
	if market_reroll:
		market_reroll = false
	elif free_rerolls > 0:
		free_rerolls -= 1
	else:
		_gold("reroll", -price)
	shop_locked = false
	rerolls += 1
	_roll_shop()
	_log({"a": "reroll"})
	return true


func toggle_lock() -> bool:
	if phase != Phase.PREP:
		return _fail("Not now")
	shop_locked = not shop_locked
	_log({"a": "lock"})
	return true


## Once per night: pay 6 gold for +1 level right now (GDD §3; off on run 1).
## Bounty on or off for the big fight (run 4+, nights 1-3). The big fight's wave is made again.
func toggle_bounty() -> bool:
	if not can_toggle_bounty():
		return _fail("No Bounty now")
	bounty = not bounty
	waves[fights - 1] = _make_wave(fights)
	_log({"a": "bounty"})
	return true


func level_up() -> bool:
	if level_ups_allowed() <= 0:
		return _fail("Level Up opens on run 2")
	if level_ups_this_prep >= level_ups_allowed():
		return _fail("Level Up: max %d a prep" % level_ups_allowed())
	if level() >= cfg.max_level:
		return _fail("Max level")
	if gold < level_up_price():
		return _fail("Not enough gold")
	_gold("Level Up", -level_up_price())
	bonus_levels += 1
	level_ups_this_prep += 1
	level_ups += 1
	_log({"a": "level_up"})
	return true


## Ready: builds the fight. Returns null (with a message) if the fight can't start yet.
## A free unit still in the 10th bench slot gets one warning, then leaves for 0 gold.
func ready_up() -> FightSetup:
	if phase != Phase.PREP:
		_fail("Not now")
		return null
	if board.is_empty():
		_fail("Place at least one unit first")
		return null
	if bench[EXTRA_SLOT] != null:
		if not extra_slot_warned:
			extra_slot_warned = true
			_fail("Your 10th bench unit leaves if you Ready now. Ready again to go on.")
			return null
		var gone: OwnedUnit = bench[EXTRA_SLOT]
		bench[EXTRA_SLOT] = null
		_return_copies(gone)
	_log({"a": "ready"})
	phase = Phase.FIGHT
	_fight_board.clear()
	var ids := PackedStringArray()
	var prow: int = -1
	for h: int in board:
		_fight_board.append(board[h])
		ids.append(("*" if board[h].is_partner else "") + String(board[h].data.id))
		if board[h].is_partner:
			prow = Hex.cell(h).y
	fight_boards.append(ids)
	fight_partner_rows.append(prow)
	last_formation = PackedStringArray()
	for h: int in board:
		last_formation.append("%d:%d:%d" % [h, role_group(board[h].data), board[h].data.cost])
	return make_setup(true)


## The fight for the current board (also used for previews and replays).
func make_setup(record_events: bool) -> FightSetup:
	var s := FightSetup.new()
	s.config = cfg
	s.night = night
	s.fight = fight
	s.rng_seed = RngStreams.stream_seed(opts.run_seed, RngStreams.Stream.COMBAT, night, fight, retry)
	s.is_boss = is_boss_fight()
	if s.is_boss:
		s.boss_rules = boss_rules()
	s.enemy_type = enemy_type
	s.player = placements()
	s.enemies = wave()
	s.trait_bonus = buffs.fight_trait_bonus(partner_on_board())
	s.enemy_health_pm = opts.enemy_health_pm
	s.record_events = record_events
	return s


func placements() -> Array[UnitPlacement]:
	var out: Array[UnitPlacement] = []
	var hexes: Array[int] = board.keys()
	hexes.sort()
	for h: int in hexes:
		var u: OwnedUnit = board[h]
		var p := UnitPlacement.new(u.data, u.star, h)
		p.base_health_pm = 1000 + opts.drill_yard_pm
		p.base_attack_pm = 1000 + opts.drill_yard_pm
		if u.is_partner:
			p.is_partner = true
			p.stat_cost = cfg.partner_stat_cost
			p.start_mana += opts.partner_start_mana
			# Partner levers (GDD §7, D100): only her, only as partner.
			p.base_health_pm += u.data.partner_health_pm - 1000
			p.base_attack_pm += u.data.partner_attack_pm - 1000
		p.start_mana += opts.relic_start_mana
		p.bonus_pm = buffs.unit_bonus(u.data, u.uid)
		if u.is_partner:
			_apply_perk(p, u)
		elif opts.perk_ally_pm > 0 and opts.perk_ally_stat > 0 and u.data.has_trait(opts.perk_ally_trait) and partner_on_board():
			_add_limited(p, u, opts.perk_ally_stat as Stat.Kind, opts.perk_ally_pm)
		if opts.relic_front_cut_pm > 0 and Hex.cell(h).y == Hex.PLAYER_FIRST_ROW:
			p.taken_pm = 1000 - opts.relic_front_cut_pm
		if opts.relic_heal_x > 1 and u.data.has_trait(&"cleric"):
			p.first_heal_x = opts.relic_heal_x
		out.append(p)
	_apply_field_relics(out, hexes)
	return out


## Relics that look at the whole field (GDD §4), inside the +30% limit:
## Battle Standard's extra health for your highest-cost unit (ties: first hex), Rank and File's health
## per different 1-cost unit.
func _apply_field_relics(out: Array[UnitPlacement], hexes: Array[int]) -> void:
	if opts.relic_top_pm > 0 and not out.is_empty():
		var top: int = 0
		for i: int in out.size():
			if out[i].data.cost > out[top].data.cost:
				top = i
		_add_limited(out[top], board[hexes[top]], Stat.Kind.HEALTH, opts.relic_top_pm)
	if opts.relic_rank_pm > 0:
		var ones: Dictionary[StringName, bool] = {}
		for p: UnitPlacement in out:
			if p.data.cost == 1:
				ones[p.data.id] = true
		var pm: int = mini(opts.relic_rank_max, opts.relic_rank_pm * ones.size())
		if pm > 0:
			for i: int in out.size():
				_add_limited(out[i], board[hexes[i]], Stat.Kind.HEALTH, pm)


## The partner perk on her placement (GDD §7). Front row: the +% counts toward the +30% limit.
func _apply_perk(p: UnitPlacement, u: OwnedUnit) -> void:
	if opts.perk_front_pm > 0 and opts.perk_front_stat > 0 and Hex.cell(p.hex).y == Hex.PLAYER_FIRST_ROW:
		_add_limited(p, u, opts.perk_front_stat as Stat.Kind, opts.perk_front_pm)
	if opts.perk_back_pm > 0 and opts.perk_back_stat > 0 and Hex.cell(p.hex).y == Hex.BACK_ROW:
		_add_limited(p, u, opts.perk_back_stat as Stat.Kind, opts.perk_back_pm)
	p.start_mana += opts.perk_start_mana
	if opts.perk_guard_below_pm > 0:
		p.guard_below_pm = opts.perk_guard_below_pm
		p.guard_cut_pm = opts.perk_guard_cut_pm
		p.guard_ticks = opts.perk_guard_ticks


## A limited % bonus from a perk: only what fits under the +30% limit (GDD §4 one stacking rule).
func _add_limited(p: UnitPlacement, u: OwnedUnit, st: Stat.Kind, pm: int) -> void:
	var room: int = maxi(0, cfg.max_stat_bonus_pm - buffs.limited_total(u.data, u.uid, st))
	var add: int = mini(pm, room)
	if add > 0:
		if p.bonus_pm.is_empty():
			p.bonus_pm.resize(Stat.Kind.size())
		p.bonus_pm[st] += add


## After the fight: castle damage, gold (+5, +2 for a win), then the Midnight Bonus or the night end.
func finish_fight(r: FightResult) -> void:
	assert(phase == Phase.FIGHT)
	last_result = r
	results.append(r)
	if opts.ask != 0 and ask_done_fight < 0 and AskRules.check(opts.ask, self, results.size() - 1):
		ask_done_fight = results.size() - 1
	if not _replaying:
		for i: int in range(input_log.size() - 1, -1, -1):
			if input_log[i]["a"] == "ready":
				input_log[i]["h"] = str(r.event_hash)   # a string: JSON numbers can't hold 64 bits
				break
	last_castle_damage = castle.after_fight(r, night, is_big_fight())
	last_bounty_damage = 0
	if bounty and is_big_fight() and not r.won():
		last_bounty_damage = mini(cfg.bounty_loss_damage, castle.castle_health)
		castle.castle_health -= last_bounty_damage
		last_castle_damage += last_bounty_damage
	var before: int = gold
	_gold("fight", cfg.gold_per_fight)
	if r.won():
		_gold("win", cfg.gold_per_win)
		if opts.perk_gold_per_win > 0 and _fight_board.any(func(u: OwnedUnit) -> bool: return u.is_partner):
			_gold("partner perk", opts.perk_gold_per_win)
		if is_boss_fight():
			boss_beaten = true
			_gold("boss", cfg.gold_boss)
		if bounty and is_big_fight():
			bounty_won = true
			_gold("Bounty", cfg.gold_bounty_win)
	elif is_boss_fight() and night == 4 and opts.final_retry and not castle.is_fallen():
		# The final boss can be retried: +10 gold, a new version of the fight after a new prep.
		retry += 1
		_gold("final-boss retry", cfg.gold_final_retry)
		last_gold_gain = gold - before
		midnight = null
		midnight_text = ""
		waves[fight - 1] = _make_wave(fight)
		phase = Phase.PREP
		level_ups_this_prep = 0
		last_message = "The castle still stands. Try the boss again!"
		if not shop_locked:
			_new_shop()
		return
	if fight == 1 and opts.gold_after_fight_1 > 0:
		_gold("event gold", opts.gold_after_fight_1)
	last_gold_gain = gold - before
	midnight = null
	midnight_text = ""
	var done: int = fight
	fight += 1
	if castle.is_fallen() or fight > fights:
		_end_night()
		return
	phase = Phase.PREP
	level_ups_this_prep = 0
	if done == (fights + 1) >> 1:
		_roll_midnight()
	market_reroll = opts.market_free_reroll and done >= midnight_after()
	if opts.no_shop_before_big_fight and fight == fights:
		last_message = "The traitor struck: no free shop before the big fight."
	elif not shop_locked:
		_new_shop()


## Replays logged actions (fights are played headless from their seed). Returns false if any action
## did something different from the first time (it must never happen).
func replay(entries: Array) -> bool:
	_replaying = true
	var ok: bool = true
	for e: Variant in entries:
		var d: Dictionary = e
		clock_ms = int(d.get("t", 0))
		match str(d.get("a", "")):
			"buy":
				ok = buy(int(d["s"])) and ok
			"sell":
				ok = sell(int(d["z"]) as Zone, int(d["i"])) and ok
			"move":
				ok = move(int(d["fz"]) as Zone, int(d["fi"]), int(d["tz"]) as Zone, int(d["ti"])) and ok
			"reroll":
				ok = reroll() and ok
			"lock":
				ok = toggle_lock() and ok
			"bounty":
				ok = toggle_bounty() and ok
			"level_up":
				ok = level_up() and ok
			"ready":
				var s: FightSetup = ready_up()
				if s == null:
					s = ready_up()   # the 10th-slot warning was answered by readying again
				if s == null:
					ok = false
				else:
					var r: FightResult = CombatSim.new(s).run()
					if d.has("h") and str(d["h"]) != str(r.event_hash):
						ok = false
					finish_fight(r)
			_:
				pass   # markers (prep_start, result_seen) are not actions
	_replaying = false
	input_log.assign(entries)
	return ok


## A marker in the log that is not an action (prep start, result seen): used for prep times.
func mark(what: String) -> void:
	if not _replaying:
		input_log.append({"t": clock_ms, "a": what})


## Prep seconds per fight from the log: from each "prep_start" to the next "ready".
func prep_seconds() -> PackedInt32Array:
	var out := PackedInt32Array()
	var start: int = -1
	for d: Dictionary in input_log:
		if d["a"] == "prep_start":
			start = int(d["t"])
		elif d["a"] == "ready" and start >= 0:
			out.append(FixedMath.floor_div(int(d["t"]) - start + 500, 1000))
			start = -1
	return out


# ================================================================ night start

func _pick_night_effect() -> void:
	night_effect = null
	var id: StringName = opts.night_effect
	if id == NightOptions.ROLL:
		night_effect = roll_night_effect(content, opts, partner, RngStreams.make(opts.run_seed, RngStreams.Stream.NIGHT_EFFECT, night, 0))
	elif id != NightOptions.NONE:
		night_effect = content.night_effect_by_id(id)
	if night_effect == null:
		return
	buffs.add_trait_count(night_effect.buff_trait, night_effect.display_name)


## A legal random Night Effect (GDD §4): every one is "+1 [trait] tonight", never twice in a run, and only
## for a trait with 4+ units in your company. Night 1 has none.
static func roll_night_effect(cs: ContentSet, o: NightOptions, p: UnitData, rng: Pcg32) -> NightEffectData:
	if o.night <= 1:
		return null
	var legal: Array[NightEffectData] = legal_night_effects(cs, o, p)
	if legal.is_empty():
		return null
	return legal[rng.bounded(legal.size())]


static func legal_night_effects(cs: ContentSet, o: NightOptions, _p: UnitData) -> Array[NightEffectData]:
	var counts: Dictionary[StringName, int] = TonightsUnits.trait_units(cs.pool(o.unlocked_units))
	var out: Array[NightEffectData] = []
	for e: NightEffectData in cs.night_effects:
		if o.used_night_effects.has(e.id) or counts.get(e.buff_trait, 0) < cs.config.night_effect_min_units or e.buff_trait == o.relic_crest_trait:
			continue
		out.append(e)
	return out


func _pick_enemy_type() -> void:
	var id: StringName = opts.enemy_type
	if id != NightOptions.ROLL:
		enemy_type = content.enemy_type_by_id(id)
	if enemy_type != null:
		return
	# Run 1, night 1 is always Shieldwall. Otherwise a type that doesn't counter tonight's buffed trait.
	if opts.run_number == 1 and night == 1:
		enemy_type = content.enemy_type_by_id(&"shieldwall")
		return
	var buffed: StringName = night_effect.buff_trait if night_effect != null else &""
	var legal: Array[EnemyTypeData] = []
	for e: EnemyTypeData in content.enemy_types:
		if buffed == &"" or not e.counter_tags.has(buffed):
			legal.append(e)
	var rng: Pcg32 = RngStreams.make(opts.run_seed, RngStreams.Stream.ENEMY_TYPE, night, 0)
	enemy_type = legal[rng.bounded(legal.size())]


func _pick_tonight() -> void:
	if not opts.forced_tonight.is_empty():
		tonight = []
		for id: String in opts.forced_tonight:
			var u: UnitData = content.unit_by_id(StringName(id))
			if u != null and u != partner:
				tonight.append(u)
	else:
		tonight = TonightsUnits.pick(content.pool(opts.unlocked_units), partner)
	tonight_counts = TonightsUnits.counts_by_cost(tonight)
	company_counts = PackedInt32Array(tonight_counts)
	if partner != null:
		company_counts[partner.cost - 1] += 1
	for u: UnitData in tonight:
		copies_left[u.id] = cfg.copies_by_cost[u.cost - 1]
	# Hang Out (GDD §5): +2 copies of that unit in the shop tonight.
	for id: String in opts.hang_out_units:
		if copies_left.has(StringName(id)):
			copies_left[StringName(id)] += opts.hang_out_copies


func _make_waves() -> void:
	boss = _pick_boss()
	for f: int in range(1, fights + 1):
		waves.append(_make_wave(f))
		wave_kinds.append(_wave_kind(f))


func _wave_kind(f: int) -> WaveGenerator.FightKind:
	if f != fights:
		return WaveGenerator.FightKind.NORMAL
	return WaveGenerator.FightKind.BOSS if boss != null else WaveGenerator.FightKind.ELITE


## One fight's wave (also used again for Bounty and the final-boss retry).
func _make_wave(f: int) -> Array[UnitPlacement]:
	var inputs := WaveGenerator.BudgetInputs.new()
	inputs.partner_star = partner_star() if partner != null else 0
	var elites: int = 0
	if f != fights and night >= 2 and f == ((fights + 1) >> 1) + 1:
		elites = 1
	inputs.bounty = bounty and f == fights
	inputs.elite_rule_x = 1 if opts.tutorial and night == 1 else cfg.elite_rule_x
	# Tutorial: the first fights are gentle so a new player can win them.
	inputs.difficulty_pm = ([600, 400, 350] as Array[int])[f - 1] if opts.tutorial and f <= 3 else opts.difficulty_pm
	return WaveGenerator.generate(content, night, f, opts.run_seed, inputs, _wave_kind(f), elites, boss if f == fights else null, retry if f == fights else 0)


## Bosses (GDD §3): night 2 picks 1 of the first two at random, night 4 is the last one (Lord Malgrave).
## Tonight's boss rules (GDD §4): the boss's own, and on Level 4 Malgrave also uses the rule of the
## night-2 boss you did not meet this run.
func boss_rules() -> PackedInt32Array:
	var out := PackedInt32Array()
	if boss == null:
		return out
	out.append(boss.boss_rule)
	if opts.boss_double_rule and night == 4:
		var met: UnitData = _boss_for_night(2)
		for b: UnitData in content.boss_templates.slice(0, mini(2, content.boss_templates.size() - 1)):
			if b != met and b.boss_rule != UnitData.BossRule.NONE and not out.has(b.boss_rule):
				out.append(b.boss_rule)
				break
	return out


## One line for the boss card (GDD §4).
static func boss_rule_text(r: int) -> String:
	match r:
		UnitData.BossRule.RAM_CHARGE:
			return "Ram Charge: at 10 s he hits your whole front row and stuns it."
		UnitData.BossRule.NIGHT_JUMP:
			return "Night Jump: at 3 s he jumps your highest-cost unit."
		UnitData.BossRule.DARK_SHIELD:
			return "Dark Shield: every 8 s his lowest-health unit gets a shield."
	return ""


func _pick_boss() -> UnitData:
	if opts.tutorial or (night != 2 and night != 4):
		return null
	return _boss_for_night(night)


func _boss_for_night(n: int) -> UnitData:
	var list: Array[UnitData] = content.boss_templates
	if list.is_empty():
		return null
	if n == 4 or list.size() == 1:
		return list[list.size() - 1]
	var rng: Pcg32 = RngStreams.make(opts.run_seed, RngStreams.Stream.WAVES, n, 0)
	return list[rng.bounded(mini(2, list.size() - 1))]


func _place_partner() -> void:
	if partner == null:
		return
	var u: OwnedUnit = _new_unit(partner, partner_star())
	u.is_partner = true
	u.copies = 0
	var spot: Array = _auto_spot(partner)
	if spot.is_empty():
		_put(u, Zone.BENCH, 0)
	else:
		_put(u, spot[0], spot[1])


## Relics with a stat (Battle Standard, Whetstones): +% for all your units, inside the buff limit.
## War Drums: +% of one trait's main stat (also inside the limit).
func _apply_relics() -> void:
	var keys: Array = opts.relic_stats.keys()
	keys.sort()
	for k: Variant in keys:
		buffs.add_stat(NightBuffs.Who.ALL, &"", int(k) as Stat.Kind, int(opts.relic_stats[k]), true, "Relic")
	var wd: TraitData = content.trait_by_id(opts.relic_war_drums_trait) if opts.relic_war_drums_trait != &"" else null
	if wd != null and opts.relic_war_drums_pm != 0:
		buffs.add_stat(NightBuffs.Who.TRAIT, wd.id, wd.main_stat, opts.relic_war_drums_pm, true, "War Drums")
	if opts.relic_crest_trait != &"":
		buffs.add_trait_count(opts.relic_crest_trait, "Crest")


## What a unit costs in the shop (Fletchers' Guild: units of one trait cost less, min 1).
func price_of(d: UnitData) -> int:
	if opts.relic_discount > 0 and opts.relic_discount_trait != &"" and d.has_trait(opts.relic_discount_trait):
		return maxi(1, d.cost - opts.relic_discount)
	return d.cost


## Old Comrades: a free 1★ unit of last night's top trait, from tonight's units (2-cost, else 1-cost).
## It uses a shop copy and sells for 0, like a Hired unit.
func _place_comrade() -> void:
	if opts.relic_comrade_trait == &"":
		return
	var rng: Pcg32 = RngStreams.make(opts.run_seed, RngStreams.Stream.RELICS, night, 1)
	for c: int in [opts.relic_comrade_cost, 1]:
		var pool: Array[UnitData] = []
		for u: UnitData in tonight:
			if u.cost == c and u.has_trait(opts.relic_comrade_trait) and copies_left.get(u.id, 0) > 0:
				pool.append(u)
		if pool.is_empty():
			continue
		var d: UnitData = pool[rng.bounded(pool.size())]
		var s: int = bench_free_slot()
		if s < 0:
			return
		copies_left[d.id] -= 1
		var u: OwnedUnit = _new_unit(d, 1)
		u.paid = 0
		_put(u, Zone.BENCH, s)
		_combine_all(d.id)
		comrade = d
		return


## The trait with the most units on the board in the last fight (ties: lowest trait id), or empty.
## Old Comrades uses it for the next night.
func last_fight_top_trait() -> StringName:
	var n: Dictionary[StringName, int] = {}
	for u: OwnedUnit in _fight_board:
		for t: TraitData in u.data.traits():
			n[t.id] = n.get(t.id, 0) + 1
	var best: StringName = &""
	for tid: StringName in n:
		if best == &"" or n[tid] > n[best] or (n[tid] == n[best] and String(tid) < String(best)):
			best = tid
	return best


## Units Hired in the day (GDD §5): on the bench at 2★ (3 shop copies), they sell for 3 x cost like any 2★.
## Refugees: 1★, 1 shop copy, sell for 0. Both auto-place on the field if there is room, like the partner.
func _place_hired() -> void:
	for id: String in opts.hired:
		_place_day_unit(content.unit_by_id(StringName(id)), 2)
	for id: String in opts.refugees:
		_place_day_unit(content.unit_by_id(StringName(id)), 1)


func _place_day_unit(d: UnitData, star: int) -> void:
	var need: int = 3 if star == 2 else 1
	if d == null or copies_left.get(d.id, 0) < need:
		return
	var spot: Array = _auto_spot(d) if opts.auto_place else []
	if spot.is_empty():
		var s: int = bench_free_slot()
		if s < 0:
			return
		spot = [Zone.BENCH, s]
	copies_left[d.id] -= need
	var u: OwnedUnit = _new_unit(d, star)
	u.copies = need
	u.paid = need * d.cost if star == 2 else 0
	_put(u, spot[0], spot[1])
	_combine_all(d.id)


# ================================================================ shop

func _new_shop() -> void:
	_roll_shop()


func _roll_shop() -> void:
	# Units not bought go back first.
	for d: UnitData in shop:
		if d != null:
			copies_left[d.id] += 1
	shop.clear()
	shop_back.clear()
	shop_back.resize(cfg.shop_slots)
	var w: PackedInt32Array = odds(level())
	if _forced_shop < opts.forced_shops.size():
		# A fixed shop (tutorial): takes the named units from the pool, rolls any that are gone.
		var fixed: PackedStringArray = opts.forced_shops[_forced_shop]
		_forced_shop += 1
		for i: int in cfg.shop_slots:
			var id: StringName = StringName(fixed[i]) if i < fixed.size() else &""
			if copies_left.get(id, 0) > 0:
				copies_left[id] -= 1
				shop.append(content.unit_by_id(id))
			else:
				shop.append(_roll_one(w))
		return
	for i: int in cfg.shop_slots:
		shop.append(_roll_one(w))


## Last night's units (GDD §4): the first shop of nights 2-4 has 2 units from last night's final field in
## slots 4-5 (never the partner; only units with copies left whose cost has shop odds above 0 now). The shop
## stream rolled all 5 slots first, so slots 1-3 never move. Fewer than 2: the other slots keep their roll.
func _bring_back() -> void:
	if night < 2 or opts.back_units.is_empty() or _forced_shop > 0 or shop.size() < cfg.shop_slots:
		return
	var w: PackedInt32Array = odds(level())
	var pool: Array[UnitData] = []
	for id: String in opts.back_units:
		var d: UnitData = content.unit_by_id(StringName(id))
		if d == null or d.id == opts.partner or pool.has(d) or not tonight.has(d):
			continue
		if w[d.cost - 1] <= 0:
			continue
		pool.append(d)
	var rng: Pcg32 = RngStreams.make(opts.run_seed, RngStreams.Stream.LAST_NIGHT, night, 0)
	for slot: int in [cfg.shop_slots - 2, cfg.shop_slots - 1]:
		# Copies are checked per pick: the slot's own roll goes back first.
		var old: UnitData = shop[slot]
		if old != null:
			copies_left[old.id] += 1
		var can: Array[UnitData] = pool.filter(func(d: UnitData) -> bool: return copies_left.get(d.id, 0) > 0)
		if can.is_empty():
			if old != null:
				copies_left[old.id] -= 1
			continue
		var pick: UnitData = can[rng.bounded(can.size())]
		pool.erase(pick)
		copies_left[pick.id] -= 1
		shop[slot] = pick
		shop_back[slot] = true


## Unit ids on the field in the last fight, without the partner (for tomorrow's first shop).
func last_fight_units() -> PackedStringArray:
	var out := PackedStringArray()
	for u: OwnedUnit in _fight_board:
		if not u.is_partner and not out.has(String(u.data.id)):
			out.append(String(u.data.id))
	return out


func _roll_one(w: PackedInt32Array) -> UnitData:
	var tier_left := PackedInt32Array([0, 0, 0, 0, 0])
	for u: UnitData in tonight:
		tier_left[u.cost - 1] += copies_left[u.id]
	var total: int = 0
	for c: int in 5:
		if tier_left[c] > 0:
			total += w[c]
	if total <= 0:
		return null
	var r: int = _shop_rng.bounded(total)
	var tier: int = 0
	for c: int in 5:
		if tier_left[c] <= 0:
			continue
		if r < w[c]:
			tier = c
			break
		r -= w[c]
	var k: int = _shop_rng.bounded(tier_left[tier])
	for u: UnitData in tonight:
		if u.cost != tier + 1:
			continue
		var n: int = copies_left[u.id]
		if k < n:
			copies_left[u.id] = n - 1
			return u
		k -= n
	return null


func _return_copies(u: OwnedUnit) -> void:
	if u.copies > 0 and copies_left.has(u.data.id):
		copies_left[u.data.id] += u.copies


# ================================================================ placing and combining

func _new_unit(d: UnitData, star: int) -> OwnedUnit:
	var u := OwnedUnit.new(d, star)
	u.uid = _next_uid
	_next_uid += 1
	u.copies = [1, 3, 9][clampi(star, 1, 3) - 1]
	return u


func _put(u: OwnedUnit, zone: Zone, idx: int) -> void:
	if zone == Zone.BOARD:
		board[idx] = u
		last_hex[u.data.id] = idx
	else:
		bench[idx] = u


func _remove(zone: Zone, idx: int) -> void:
	if zone == Zone.BOARD:
		board.erase(idx)
	else:
		bench[idx] = null


func _all_owned() -> Array[OwnedUnit]:
	var out: Array[OwnedUnit] = []
	var hexes: Array[int] = board.keys()
	hexes.sort()
	for h: int in hexes:
		out.append(board[h])
	for b: OwnedUnit in bench:
		if b != null:
			out.append(b)
	return out


## Where a new unit goes (GDD §4 auto-place): its last hex this run if free, else by role, first match
## wins: Knights in the front row (middle first); Royal Guard in the front row; other melee in the
## second row; ranged in back-row hexes 1, 3, 5, 7, then the third row. Never pushes a unit off.
## Returns [Zone.BOARD, hex] or [] if it doesn't fit.
func _auto_spot(d: UnitData) -> Array:
	if board.size() >= board_limit():
		return []
	var fm: int = _formation_spot(d)
	if fm != Hex.INVALID:
		return [Zone.BOARD, fm]
	var lh: int = last_hex.get(d.id, Hex.INVALID)
	if lh != Hex.INVALID and not board.has(lh):
		return [Zone.BOARD, lh]
	var middle: Array[int] = [3, 2, 4, 1, 5, 0, 6]
	var rows: Array[Array] = []
	if d.has_trait(&"knight") and not d.is_ranged():
		rows.append([4, middle])
	elif d.has_trait(&"royal_guard") and not d.is_ranged():
		rows.append([4, middle])
	elif not d.is_ranged():
		rows.append([5, middle])
	else:
		rows.append([7, [0, 2, 4, 6]])
		rows.append([6, middle])
	for r: Array in rows:
		for col: int in r[1]:
			var h: int = Hex.index(Vector2i(col, r[0]))
			if not board.has(h):
				return [Zone.BOARD, h]
	return []


## Formation memory (GDD §4): role groups for "same kind of spot".
static func role_group(d: UnitData) -> int:
	if d.is_ranged():
		return 3
	if d.has_trait(&"knight"):
		return 0
	if d.has_trait(&"royal_guard"):
		return 1
	return 2


## In the first prep of a night: a free hex where last night's final field had a unit of the same role
## group, nearest cost first (ties: lowest hex). Hex.INVALID if none.
func _formation_spot(d: UnitData) -> int:
	if fight != 1 or opts.formation.is_empty():
		return Hex.INVALID
	var g: int = role_group(d)
	var best: int = Hex.INVALID
	var best_gap: int = 99
	for e: String in opts.formation:
		var p: PackedStringArray = e.split(":")
		if p.size() < 3 or int(p[1]) != g:
			continue
		var h: int = int(p[0])
		if board.has(h):
			continue
		var gap: int = absi(int(p[2]) - d.cost)
		if gap < best_gap or (gap == best_gap and h < best):
			best = h
			best_gap = gap
	return best


## The copy that finishes a combine: it never needs a slot.
func _combine_with(u: OwnedUnit) -> void:
	# The new copy joins the 2 you own at once; the result goes where the combine rule says.
	var parts: Array[OwnedUnit] = [u]
	parts.append_array(_copies_of(u.data.id, u.star, 2))
	var spot: Array = _first_spot_of(u.data.id, u.star)
	_merge(parts, spot[0], spot[1])
	_combine_all(u.data.id)


## 3 copies = 2 stars, 3 x 2 stars = 3 stars, on the bench and the board (not the partner).
func _combine_all(id: StringName) -> void:
	for star: int in [1, 2]:
		while owned_count(id, star) >= 3:
			var three: Array[OwnedUnit] = _copies_of(id, star, 3)
			var spot: Array = _first_spot_of(id, star)
			_merge(three, spot[0], spot[1])


## Copies in order: board (by hex) first, then bench (by slot).
func _copies_of(id: StringName, star: int, n: int) -> Array[OwnedUnit]:
	var out: Array[OwnedUnit] = []
	for u: OwnedUnit in _all_owned():
		if out.size() < n and u.data.id == id and u.star == star and not u.is_partner:
			out.append(u)
	return out


## Where the combined unit goes: the lowest board hex of a copy, else the lowest bench slot.
func _first_spot_of(id: StringName, star: int) -> Array:
	var hexes: Array[int] = board.keys()
	hexes.sort()
	for h: int in hexes:
		var u: OwnedUnit = board[h]
		if u.data.id == id and u.star == star and not u.is_partner:
			return [Zone.BOARD, h]
	for i: int in bench.size():
		var b: OwnedUnit = bench[i]
		if b != null and b.data.id == id and b.star == star:
			return [Zone.BENCH, i]
	return [Zone.BENCH, 0]


func _merge(parts: Array[OwnedUnit], zone: Zone, idx: int) -> void:
	var paid: int = 0
	var copies: int = 0
	for p: OwnedUnit in parts:
		paid += p.paid
		copies += p.copies
		_remove_unit(p)
	var u: OwnedUnit = _new_unit(parts[0].data, parts[0].star + 1)
	u.paid = paid
	u.copies = copies
	_put(u, zone, idx)


func _remove_unit(u: OwnedUnit) -> void:
	for h: int in board.keys():
		if board[h] == u:
			board.erase(h)
			return
	for i: int in bench.size():
		if bench[i] == u:
			bench[i] = null
			return


## A free unit (Midnight Bonus): combines if it can, else the bench, else the temporary 10th slot.
func _gain_free(d: UnitData, star: int, copies: int) -> void:
	var u: OwnedUnit = _new_unit(d, star)
	u.copies = copies
	u.paid = 0
	if owned_count(d.id, star) >= 2:
		_combine_with(u)
		return
	var s: int = bench_free_slot()
	if s < 0 and bench[EXTRA_SLOT] == null:
		s = EXTRA_SLOT
	if s < 0:
		_return_copies(u)
		return
	bench[s] = u
	_combine_all(d.id)


# ================================================================ Midnight Bonus

func _roll_midnight() -> void:
	var legal: Array[MidnightBonusData] = legal_midnight()
	if legal.is_empty():
		return
	var rng: Pcg32 = RngStreams.make(opts.run_seed, RngStreams.Stream.MIDNIGHT_BONUS, night, 0)
	midnight = legal[rng.bounded(legal.size())]
	_apply_midnight(midnight, rng)


## Bonuses that would do something right now and haven't been used this run (GDD §4).
func legal_midnight() -> Array[MidnightBonusData]:
	var out: Array[MidnightBonusData] = []
	for m: MidnightBonusData in content.midnight_bonuses:
		if m.enabled and not opts.used_midnight.has(m.id) and _midnight_does_something(m):
			out.append(m)
	return out


func _midnight_does_something(m: MidnightBonusData) -> bool:
	match m.kind:
		MidnightBonusData.Kind.GOLD, MidnightBonusData.Kind.FREE_REROLLS:
			return true
		MidnightBonusData.Kind.LEVEL:
			return level() < 7
		MidnightBonusData.Kind.WAR_BANNER:
			var t: StringName = _war_banner_class()
			return t != &"" and not buffs.has_trait_bonus(t)
		MidnightBonusData.Kind.FREE_2STAR:
			return not _two_costs_with(3).is_empty()
		MidnightBonusData.Kind.HEALTH_BOOST:
			var top: OwnedUnit = _highest_cost_on_board()
			return top != null and buffs.limited_total(top.data, top.uid, Stat.Kind.HEALTH) < cfg.max_stat_bonus_pm
		MidnightBonusData.Kind.REINFORCEMENTS:
			var r: OwnedUnit = _reinforcement_unit()
			return r != null
		MidnightBonusData.Kind.ARMORY:
			return buffs.limited_total(tonight[0], -1, Stat.Kind.ATTACK) < cfg.max_stat_bonus_pm
		MidnightBonusData.Kind.HEART3_RALLY:
			return partner != null and partner.heart3_trait != null and not buffs.has_trait_bonus(partner.heart3_trait.id)
	return false


func _apply_midnight(m: MidnightBonusData, rng: Pcg32) -> void:
	opts.used_midnight.append(m.id)
	var txt: String = m.card_text
	match m.kind:
		MidnightBonusData.Kind.GOLD:
			_gold("Midnight Bonus", m.value)
		MidnightBonusData.Kind.LEVEL:
			bonus_levels += 1
		MidnightBonusData.Kind.WAR_BANNER:
			buffs.add_trait_count(_war_banner_class(), "War Banner")
		MidnightBonusData.Kind.FREE_2STAR:
			var list: Array[UnitData] = _two_costs_with(3)
			var d: UnitData = list[rng.bounded(list.size())]
			copies_left[d.id] -= 3
			_gain_free(d, 2, 3)
			txt += " (%s)" % d.display_name
		MidnightBonusData.Kind.FREE_REROLLS:
			free_rerolls += m.value
		MidnightBonusData.Kind.HEALTH_BOOST:
			var top: OwnedUnit = _highest_cost_on_board()
			buffs.add_stat(NightBuffs.Who.UNIT, StringName(str(top.uid)), Stat.Kind.HEALTH, m.value, true, "Midnight Bonus")
			txt += " (%s)" % top.data.display_name
		MidnightBonusData.Kind.REINFORCEMENTS:
			var r: OwnedUnit = _reinforcement_unit()
			var take: int = mini(2, copies_left.get(r.data.id, 0))
			for i: int in take:
				copies_left[r.data.id] -= 1
				_gain_free(r.data, 1, 1)
			txt += " (%s)" % r.data.display_name
		MidnightBonusData.Kind.ARMORY:
			buffs.add_stat(NightBuffs.Who.ALL, &"", Stat.Kind.ATTACK, m.value, true, "Armory")
		MidnightBonusData.Kind.HEART3_RALLY:
			buffs.add_trait_count(partner.heart3_trait.id, "Midnight Bonus", true)
	midnight_text = txt.replace("{partner}", partner.display_name if partner != null else "your partner").replace("{trait}", partner.heart3_trait.display_name if partner != null and partner.heart3_trait != null else "")


## The class with the most different units on the board at the start of the fight just played
## (ties: lowest trait id).
func _war_banner_class() -> StringName:
	var n: Dictionary[StringName, int] = {}
	var seen: Dictionary[StringName, bool] = {}
	for u: OwnedUnit in _fight_board:
		if seen.has(u.data.id):
			continue
		seen[u.data.id] = true
		for t: TraitData in u.data.classes:
			n[t.id] = n.get(t.id, 0) + 1
	var best: StringName = &""
	for tid: StringName in n:
		if best == &"" or n[tid] > n[best] or (n[tid] == n[best] and String(tid) < String(best)):
			best = tid
	return best


func _two_costs_with(min_copies: int) -> Array[UnitData]:
	var out: Array[UnitData] = []
	for u: UnitData in tonight:
		if u.cost == 2 and copies_left.get(u.id, 0) >= min_copies:
			out.append(u)
	return out


func _highest_cost_on_board() -> OwnedUnit:
	var best: OwnedUnit = null
	var hexes: Array[int] = board.keys()
	hexes.sort()
	for h: int in hexes:
		var u: OwnedUnit = board[h]
		var c: int = cfg.partner_stat_cost if u.is_partner else u.data.cost
		var bc: int = 0 if best == null else (cfg.partner_stat_cost if best.is_partner else best.data.cost)
		if best == null or c > bc:
			best = u
	return best


func _reinforcement_unit() -> OwnedUnit:
	var best: OwnedUnit = null
	for u: OwnedUnit in _all_owned():
		if u.is_partner or u.star != 1 or u.data.cost > 3 or copies_left.get(u.data.id, 0) < 2:
			continue
		if best == null or u.data.cost > best.data.cost:
			best = u
	return best


# ================================================================ night end

## Night survived +5 gold; bench units sell for what you paid; board units leave for 0 (GDD §3).
func _end_night() -> void:
	phase = Phase.OVER
	if not castle.is_fallen():
		_gold("night survived", cfg.gold_night_survived)
	bench_sold = 0
	for i: int in bench.size():
		var u: OwnedUnit = bench[i]
		if u != null and not u.is_partner:
			bench_sold += u.paid
	if bench_sold > 0:
		_gold("bench sold", bench_sold)
	if night_effect != null:
		opts.used_night_effects.append(night_effect.id)


# ================================================================ helpers

func _gold(source: String, amount: int) -> void:
	gold += amount
	gold_log.append([source, amount])


func _log(d: Dictionary) -> void:
	if _replaying:
		return
	d["t"] = clock_ms
	input_log.append(d)


func _fail(msg: String) -> bool:
	last_message = msg
	return false
