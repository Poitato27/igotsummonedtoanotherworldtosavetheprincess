## One night: 5 fights (night 0: 3), each with a prep (shop, buy, sell, move) before it (GDD section 5).
## Made by RunState.start_night(). Headless: the screens read it and call its functions.
class_name NightState
extends RefCounted

signal changed

enum Zone { BENCH, BOARD }

const SHOP_SLOTS: int = 5
const REROLL_PRICE: int = 2
const GOLD_PER_FIGHT: int = 5
const GOLD_WIN: int = 1
const GOLD_ELITE_WIN: int = 3
const GOLD_BOSS_WIN: int = 8
const GOLD_PAYDAY: int = 2
const GOLD_FINAL_STAND: int = 10

var run: RunState
## 1..5 (night 0: 1..3), the next fight.
var fight: int = 1
## 5 slots, null = bought.
var shop: Array[UnitData] = []
var locked: bool = false
## Final stand: you lost to Malgrave and face him one last time.
var final_stand: bool = false
var final_stand_used: bool = false
## Gold this night, for the dawn ledger.
var combat_gold: int = 0
var interest_gold: int = 0
var spent_gold: int = 0
## Free rerolls left tonight (the Gatehouse's Trader).
var free_rerolls: int = 0
var wins: int = 0
## The last finish_fight() answer.
var last_result: Dictionary = {}

var _over: bool = false
var _rolls: int = 0
var _wave: Array[UnitPlacement] = []
var _wave_fight: int = -1


func _init(p_run: RunState) -> void:
	run = p_run
	shop.resize(SHOP_SLOTS)


## First shop of the night (after the Barracks guard).
func begin() -> void:
	_new_shop()


func kind() -> StringName:
	return run.night_kind(run.night)


## Fights tonight: 5, or 3 on night 0.
func fights() -> int:
	return run.fights_in_night(run.night)


## The last fight of a normal night (and night 0's Bear) is the elite fight.
func is_elite_fight() -> bool:
	return fight == fights() and kind() != &"boss" and kind() != &"final"


func is_boss_fight() -> bool:
	return fight == 5 and (kind() == &"boss" or kind() == &"final")


func is_over() -> bool:
	return _over or run.is_over()


# ---------------------------------------------------------------- shop

func reroll_price() -> int:
	if free_rerolls > 0:
		return 0
	return RunState.LEVEL_REROLL_PRICE if run.difficulty >= 3 else REROLL_PRICE


func _new_shop() -> void:
	for d: UnitData in shop:
		if d != null:
			run.pool.give(d)
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.SHOP, run.night, fight, _rolls)
	_rolls += 1
	for i: int in SHOP_SLOTS:
		shop[i] = run.pool.roll(rng, run.keep_tier, CastleBuys.shop_odds(run))


func reroll() -> bool:
	if is_over() or run.gold < reroll_price():
		return false
	if free_rerolls > 0:
		free_rerolls -= 1
	else:
		run.spend(reroll_price())
	_new_shop()
	changed.emit()
	return true


func toggle_lock() -> void:
	locked = not locked
	changed.emit()


## Can this slot be bought now (gold and room)?
func can_buy(slot: int) -> bool:
	if is_over() or slot < 0 or slot >= SHOP_SLOTS or shop[slot] == null:
		return false
	var d: UnitData = shop[slot]
	if run.gold < d.cost:
		return false
	if on_board_count() < run.team_size() or run.bench.find(null) >= 0:
		return true
	# Full: you can always buy the copy that finishes a combine.
	return run._copies(d, 1).size() >= 2


func buy(slot: int) -> bool:
	if not can_buy(slot):
		return false
	var d: UnitData = shop[slot]
	shop[slot] = null
	run.spend(d.cost)
	var o := OwnedUnit.new(d, 1, d.cost)
	var h: int = run.free_board_hex(d) if on_board_count() < run.team_size() else Hex.INVALID
	var finishes: bool = run._copies(d, 1).size() >= 2
	if finishes:
		# Goes straight into the combine: put it where it can be merged without needing a slot.
		var c: Array[Array] = run._copies(d, 1)
		var keep: OwnedUnit = run.unit_at(c[0][0], c[0][1])
		var other: OwnedUnit = run.unit_at(c[1][0], c[1][1])
		keep.paid += other.paid + o.paid
		run._remove_at(c[1][0], c[1][1])
		keep.star = 2
		run.combine_all()
	elif h != Hex.INVALID:
		run.board[h] = o
	else:
		run.bench[run.bench.find(null)] = o
	changed.emit()
	run.changed.emit()
	return true


func sell(zone: Zone, index: int) -> bool:
	if is_over():
		return false
	var o: OwnedUnit = run.unit_at(zone, index)
	if o == null:
		return false
	run._remove_at(zone, index)
	run.gold += o.paid
	run.ledger["spent"] = int(run.ledger.get("spent", 0)) - o.paid
	spent_gold -= o.paid
	run.pool.give(o.data, o.copies())
	changed.emit()
	run.changed.emit()
	return true


## Moves a unit; swaps if the target is taken. A move onto the board fails if the team is full.
func move(from_zone: Zone, from_index: int, to_zone: Zone, to_index: int) -> bool:
	if is_over():
		return false
	var a: OwnedUnit = run.unit_at(from_zone, from_index)
	if a == null:
		return false
	if to_zone == Zone.BOARD and not RunState.is_board_hex(to_index):
		return false
	if to_zone == Zone.BENCH and (to_index < 0 or to_index >= run.bench.size()):
		return false
	if from_zone == to_zone and from_index == to_index:
		return false
	var b: OwnedUnit = run.unit_at(to_zone, to_index)
	if to_zone == Zone.BOARD and from_zone == Zone.BENCH and b == null and on_board_count() >= run.team_size():
		return false
	run._remove_at(from_zone, from_index)
	if b != null:
		run._remove_at(to_zone, to_index)
		_put(from_zone, from_index, b)
	_put(to_zone, to_index, a)
	changed.emit()
	run.changed.emit()
	return true


func _put(zone: Zone, index: int, o: OwnedUnit) -> void:
	if zone == Zone.BOARD:
		run.board[index] = o
	else:
		run.bench[index] = o


func on_board_count() -> int:
	return run.board.size()


## [{"trait": TraitData, "count": int, "tier": int}], on traits first (highest tier, then count), tier -1 = not on yet.
func active_traits() -> Array[Dictionary]:
	var counts: Dictionary = {}
	var seen: Dictionary = {}
	for h: int in run.board:
		var o: OwnedUnit = run.board[h]
		if seen.has(o.data.id):
			continue
		seen[o.data.id] = true
		for t: TraitData in o.data.traits:
			counts[t] = int(counts.get(t, 0)) + 1
	var out: Array[Dictionary] = []
	for t: TraitData in counts:
		out.append({"trait": t, "count": counts[t], "tier": t.tier_for(counts[t])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["tier"] != b["tier"]:
			return a["tier"] > b["tier"]
		if a["count"] != b["count"]:
			return a["count"] > b["count"]
		return String(a["trait"].id) < String(b["trait"].id))
	return out


# ---------------------------------------------------------------- the fight

## Tonight's next wave, enemy side (the ghosts in prep, and the real fight).
func ghost_wave() -> Array[UnitPlacement]:
	if _wave_fight != fight:
		_wave = wave_for(fight)
		if run.night > 0 and fight == 1 and run.tonight.has(&"archers_shot") and not final_stand:
			CastleBuys.archers_shot(run, _wave)
		_wave_fight = fight
	return _wave


## Any fight's wave tonight (1..fights()), as the game will build it: the whole night is known ahead,
## so the banner can show each fight. Doesn't change the night (no Archers' shot here).
func wave_for(f: int) -> Array[UnitPlacement]:
	if run.night == 0:
		return WaveBuilder.build_night0(run.rc, f)
	var extra: int = 1 if run.has_modifier(run.night, &"siege_ladders") else 0
	var boss: UnitData = run.boss_for(run.night) if f == 5 else null
	return WaveBuilder.build(run.rc, run.run_seed, run.night, f, kind(), run.team_size_for(run.night),
			run.enemy_type_for(run.night), extra, boss)


## "If you lose: up to N"
func at_stake() -> int:
	var t: int = 0
	for p: UnitPlacement in ghost_wave():
		t += p.data.threat
	return castle_damage_for(t)


func castle_damage_for(threat_alive: int) -> int:
	return maxi(1, threat_alive + (1 if run.night >= 6 else 0))


func gold_if_win() -> int:
	var g: int = GOLD_PER_FIGHT + GOLD_WIN
	if is_elite_fight():
		g += GOLD_ELITE_WIN
	if is_boss_fight():
		g += GOLD_BOSS_WIN
	if run.has_modifier(run.night, &"payday"):
		g += GOLD_PAYDAY
	for b: BoonData in run.boon_list():
		g += b.gold_per_win
	return g


func gold_if_lose() -> int:
	var g: int = GOLD_PER_FIGHT
	for b: BoonData in run.boon_list():
		g += b.gold_per_loss
	return g


func start_fight() -> FightSetup:
	var s := FightSetup.new()
	s.config = run.content.config
	s.is_boss = is_boss_fight()
	s.rng_seed = RngStreams.stream_seed(run.run_seed, RngStreams.Stream.COMBAT, run.night, fight, 1 if final_stand else 0)
	s.enemy_type = run.enemy_type_for(run.night)
	s.record_events = true
	s.enemy_health_pm = run.enemy_health_pm()
	var boons: Array[BoonData] = run.boon_list()
	var hexes: Array = run.board.keys()
	hexes.sort()
	var count: int = 0
	for h: int in hexes:
		if count >= run.team_size():
			break
		var o: OwnedUnit = run.board[h]
		var p := UnitPlacement.new(o.data, o.star, h)
		if run.has_modifier(run.night, &"holy_night") and (o.data.role == UnitData.Role.CLERIC or o.data.has_trait(&"cleric")):
			p.add_bonus(Stat.Kind.HEALING, 250)
		for b: BoonData in boons:
			b.apply(p)
		s.player.append(p)
		count += 1
	for g: UnitPlacement in ghost_wave():
		var e := UnitPlacement.new(g.data, g.star, g.hex)
		e.rule_x = g.rule_x
		e.bonus_pm = g.bonus_pm.duplicate()
		if run.has_modifier(run.night, &"full_moon"):
			e.add_bonus(Stat.Kind.ATTACK_SPEED, 100)
		s.enemies.append(e)
	if is_boss_fight():
		var boss: UnitData = run.boss_for(run.night)
		s.boss_rule = boss.id
		if boss == run.rc.malgrave:
			s.boss_guard = run.rc.body(run.enemy_type_for(run.night), false, 4, true)
	CastleBuys.apply_to_fight(run, s)
	if run.has_modifier(run.night, &"fog"):
		s.ranged_range_delta = -1
	if run.has_modifier(run.night, &"clear_sky"):
		s.archer_range_delta = 1
	if run.has_modifier(run.night, &"frost"):
		s.mana_cost_delta = 10
	if run.has_modifier(run.night, &"rain"):
		s.burn_pm = 500
	return s


## Gold, castle damage and the why line. Then the next prep (free new shop unless locked), or the end
## of the night. Returns {"won", "gold", "castle_damage", "why", "final_stand", "night_over", "run_over"}.
func finish_fight(r: FightResult) -> Dictionary:
	if is_over():
		return last_result
	var won: bool = r.won()
	var g: int = gold_if_win() if won else gold_if_lose()
	var dmg: int = 0 if won else castle_damage_for(r.threat_alive)
	run.gold += g
	combat_gold += g
	run.ledger["combat"] = int(run.ledger.get("combat", 0)) + g
	# Night 0 doesn't count toward the 50 fights or Renown.
	var counts: bool = run.night > 0
	if counts:
		run.fights_played += 1
	if won:
		wins += 1
		if counts:
			run.fights_won += 1
		if is_boss_fight() and run.night == 5:
			run.boon_pending = true
	else:
		run.castle_health = maxi(0, run.castle_health - dmg)
	var res: Dictionary = {"won": won, "gold": g, "castle_damage": dmg, "why": WhyLine.make(self, r),
			"final_stand": false, "night_over": false, "run_over": false}
	var last_fight: bool = fight >= fights()
	if run.castle_health <= 0:
		run._finish(false)
	elif kind() == &"final" and last_fight:
		if won:
			run._finish(true)
		elif not final_stand_used and not final_stand and run.has_final_stand():
			final_stand = true
			final_stand_used = true
			run.gold += GOLD_FINAL_STAND
			res["final_stand"] = true
		else:
			run._finish(false)
	if run.is_over():
		_over = true
		return_shop()
		res["night_over"] = true
		res["run_over"] = true
	elif res["final_stand"]:
		_next_prep()
	elif last_fight:
		_over = true
		res["night_over"] = true
		run._end_night()
	else:
		fight += 1
		_next_prep()
	last_result = res
	changed.emit()
	run.changed.emit()
	return res


## The shop's unbought cards go back to the shared pool (when the night or the run ends).
func return_shop() -> void:
	for i: int in shop.size():
		if shop[i] != null:
			run.pool.give(shop[i])
			shop[i] = null


func _next_prep() -> void:
	if locked:
		locked = false
	else:
		_rolls = 50 if final_stand else 0
		_new_shop()


# ---------------------------------------------------------------- save / load (GDD section 10)

## Prep state only: a fight in progress isn't saved, it starts again from this prep with the same seed.
func to_dict() -> Dictionary:
	var s: Array = []
	for d: UnitData in shop:
		s.append(String(d.id) if d != null else null)
	return {
		"fight": fight, "shop": s, "locked": locked, "final_stand": final_stand,
		"final_stand_used": final_stand_used, "combat_gold": combat_gold, "interest_gold": interest_gold,
		"spent_gold": spent_gold, "wins": wins, "over": _over, "rolls": _rolls, "free_rerolls": free_rerolls,
	}


static func from_dict(p_run: RunState, d: Dictionary) -> NightState:
	var n := NightState.new(p_run)
	n.fight = int(d.get("fight", 1))
	var s: Array = d.get("shop", [])
	for i: int in mini(s.size(), SHOP_SLOTS):
		n.shop[i] = p_run.content.unit_by_id(StringName(str(s[i]))) if s[i] != null else null
	n.locked = bool(d.get("locked", false))
	n.final_stand = bool(d.get("final_stand", false))
	n.final_stand_used = bool(d.get("final_stand_used", false))
	n.combat_gold = int(d.get("combat_gold", 0))
	n.interest_gold = int(d.get("interest_gold", 0))
	n.free_rerolls = int(d.get("free_rerolls", 0))
	n.spent_gold = int(d.get("spent_gold", 0))
	n.wins = int(d.get("wins", 0))
	n._over = bool(d.get("over", false))
	n._rolls = int(d.get("rolls", 0))
	return n
