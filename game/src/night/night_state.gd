## One night: 5 fights (night 0: 3), each with a prep (shop, buy, sell, move) before it (GDD section 5).
## Made by RunState.start_night(). Headless: the screens read it and call its functions.
class_name NightState
extends RefCounted

signal changed

enum Zone { BENCH, BOARD }

const SHOP_SLOTS: int = 5
## The gold numbers live in data/config/economy.tres (EconomyConfig); this name is kept for tests and screens.
static var REROLL_PRICE: int = EconomyConfig.main().reroll_price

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
## True from start_fight() until finish_fight(): a fight is being played. It is saved, so quitting in a
## fight and pressing Continue plays the same fight (same board, same seed, same result) instead of
## giving a free retry (GDD section 10). Game.continue_run() resolves it with resolve_started_fight().
var fight_started: bool = false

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
	return RunState.econ().level_reroll_price if run.difficulty >= 3 else RunState.econ().reroll_price


func _new_shop() -> void:
	for d: UnitData in shop:
		if d != null:
			run.pool.give(d)
	if run is TutorialRun and (run as TutorialRun).fill_shop(shop, fight, _rolls):   # r3tut: the tutorial's set shops
		_rolls += 1   # r3tut
		return   # r3tut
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
		CastleGear.merge(run, keep, other)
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
	CastleGear.take_off(run, o)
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


# ---------------------------------------------------------------- gear (CastleGear)

## Gear can be put on, moved and taken off in prep only.
func can_change_gear() -> bool:
	return not is_over() and not fight_started


## Puts the chest's piece `chest_index` on a unit. A piece she wore goes into the chest in its place.
func equip_gear(chest_index: int, zone: Zone, index: int) -> bool:
	var o: OwnedUnit = run.unit_at(zone, index)
	if not can_change_gear() or o == null or chest_index < 0 or chest_index >= run.gear_chest.size():
		return false
	var p: Dictionary = run.gear_chest[chest_index]
	run.gear_chest.remove_at(chest_index)
	var old: Dictionary = CastleGear.put_on(o, p)
	if not old.is_empty():
		run.gear_chest.insert(chest_index, old)
	_gear_changed()
	return true


## Moves a unit's piece onto another unit. If that unit wears one too, the two swap.
func move_gear(from_zone: Zone, from_index: int, to_zone: Zone, to_index: int) -> bool:
	var a: OwnedUnit = run.unit_at(from_zone, from_index)
	var b: OwnedUnit = run.unit_at(to_zone, to_index)
	if not can_change_gear() or a == null or b == null or a == b or a.gear == &"":
		return false
	var pa: Dictionary = CastleGear.strip(a)
	var pb: Dictionary = CastleGear.put_on(b, pa)
	if not pb.is_empty():
		CastleGear.put_on(a, pb)
	_gear_changed()
	return true


## Takes a unit's piece off, into the chest (not when the chest is full).
func unequip_gear(zone: Zone, index: int) -> bool:
	var o: OwnedUnit = run.unit_at(zone, index)
	if not can_change_gear() or o == null or o.gear == &"" or CastleGear.chest_full(run):
		return false
	run.gear_chest.append(CastleGear.strip(o))
	_gear_changed()
	return true


## Melts a spare piece from the chest for 3 gold.
func melt_gear(chest_index: int) -> bool:
	if not can_change_gear() or chest_index < 0 or chest_index >= run.gear_chest.size():
		return false
	run.gear_chest.remove_at(chest_index)
	CastleGear.melt(run)
	_gear_changed()
	return true


func _gear_changed() -> void:
	changed.emit()
	run.changed.emit()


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
	# The Armory's Banners count one more unit for a trait, as in the fight (CombatSim trait_bonus). A
	# Banner only adds to a trait you have on the board.
	for t: TraitData in counts.keys():
		counts[t] = int(counts[t]) + int(run.banners.get(t.id, 0))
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
		if run.night > 0 and run.tonight.has(&"archers_shot") and not final_stand and fight <= CastleBuys.archers_shot_waves(run):
			CastleBuys.archers_shot(run, _wave, fight)
		_wave_fight = fight
	return _wave


## Any fight's wave tonight (1..fights()), as the game will build it: the whole night is known ahead,
## so the banner can show each fight. Doesn't change the night (no Archers' shot here).
func wave_for(f: int) -> Array[UnitPlacement]:
	if run is TutorialRun:   # r3tut
		return (run as TutorialRun).wave(f)   # r3tut
	if run.night == 0:
		return WaveBuilder.build_night0(run.rc, f)
	var extra: int = run.modifier_effect(run.night, NightModifierData.Effect.EXTRA_ENEMIES)
	var boss: UnitData = run.boss_for(run.night) if f == 5 else null
	var elite_gear: GearData = CastleGear.elite_piece(run, run.night) if f == fights() and boss == null else null
	return WaveBuilder.build(run.rc, run.run_seed, run.night, f, kind(), run.team_size_for(run.night),
			run.enemy_type_for(run.night), extra, boss, elite_gear, CastleGear.on(run))


## "If you lose: up to N"
func at_stake() -> int:
	var t: int = 0
	for p: UnitPlacement in ghost_wave():
		t += p.data.threat
	return castle_damage_for(t)


func castle_damage_for(threat_alive: int) -> int:
	return maxi(1, threat_alive + (1 if run.night >= 6 else 0))


func gold_if_win() -> int:
	var e: EconomyConfig = RunState.econ()
	var g: int = e.gold_per_fight + e.gold_win
	if is_elite_fight() and not CastleGear.carrier_fight(self):   # a carrier elite pays in gear instead
		g += e.gold_elite_win
	if is_boss_fight():
		g += e.gold_boss_win
	g += run.modifier_effect(run.night, NightModifierData.Effect.GOLD_PER_WIN)
	var hn: NightModifierData = run.heroine_mod(run.night)
	if hn != null and hn.effect == NightModifierData.Effect.GOLD_PER_WIN and heroine_fights():
		g += hn.value
	for b: BoonData in run.boon_list():
		g += b.gold_per_win
	return g


func gold_if_lose() -> int:
	var g: int = RunState.econ().gold_per_fight
	for b: BoonData in run.boon_list():
		g += b.gold_per_loss
	return g


func start_fight() -> FightSetup:
	fight_started = true
	var s := FightSetup.new()
	s.config = run.content.config
	s.is_boss = is_boss_fight()
	s.rng_seed = RngStreams.stream_seed(run.run_seed, RngStreams.Stream.COMBAT, run.night, fight, 1 if final_stand else 0)
	s.enemy_type = run.enemy_type_for(run.night)
	s.record_events = true
	s.enemy_health_pm = run.enemy_health_pm()
	var boons: Array[BoonData] = run.boon_list()
	var healing_pm: int = run.modifier_effect(run.night, NightModifierData.Effect.CLERIC_HEALING_PM)
	var enemy_speed_pm: int = run.modifier_effect(run.night, NightModifierData.Effect.ENEMY_ATTACK_SPEED_PM)
	var hexes: Array = run.board.keys()
	hexes.sort()
	var count: int = 0
	for h: int in hexes:
		if count >= run.team_size():
			break
		var o: OwnedUnit = run.board[h]
		var p := UnitPlacement.new(o.data, o.star, h)
		if healing_pm != 0 and (o.data.role == UnitData.Role.CLERIC or o.data.has_trait(&"cleric")):
			p.add_bonus(Stat.Kind.HEALING, healing_pm)
		for b: BoonData in boons:
			b.apply(p)
		CastleGear.apply(p, o)
		s.player.append(p)
		count += 1
	for b: BoonData in boons:
		s.revive_first_pm = maxi(s.revive_first_pm, b.revive_first_pm)
	for g: UnitPlacement in ghost_wave():
		var e := UnitPlacement.new(g.data, g.star, g.hex)
		e.rule_x = g.rule_x
		e.bonus_pm = g.bonus_pm.duplicate()
		g.copy_gear_to(e)
		if enemy_speed_pm != 0:
			e.add_bonus(Stat.Kind.ATTACK_SPEED, enemy_speed_pm)
		s.enemies.append(e)
	if is_boss_fight():
		var boss: UnitData = run.boss_for(run.night)
		s.boss_rule = boss.id
		if boss == run.rc.malgrave:
			s.boss_guard = run.rc.body(run.enemy_type_for(run.night), false, 4, true)
	CastleBuys.apply_to_fight(run, s)
	# Night modifiers, by their shared effect (data/run/modifiers/).
	s.ranged_range_delta = -run.modifier_effect(run.night, NightModifierData.Effect.RANGED_RANGE_LESS)
	s.archer_range_delta = run.modifier_effect(run.night, NightModifierData.Effect.ARCHER_RANGE_MORE)
	s.mana_cost_delta = run.modifier_effect(run.night, NightModifierData.Effect.MANA_COST_MORE)
	if run.has_modifier_effect(run.night, NightModifierData.Effect.BURN_PM):
		s.burn_pm = run.modifier_effect(run.night, NightModifierData.Effect.BURN_PM)
	s.move_ticks_pm = 1000 + run.modifier_effect(run.night, NightModifierData.Effect.MOVE_SLOWER_PM)
	s.final_rush_sooner_ticks = run.modifier_effect(run.night, NightModifierData.Effect.FINAL_RUSH_SOONER) * s.config.ticks_per_second
	_apply_heroine_night(s)
	if run.champion != &"":
		for p: UnitPlacement in s.player:
			if p.data.id == run.champion:
				run.champion_fought_night = run.night
	# Saved before the fight plays (Game saves at the end of this frame).
	run.changed.emit()
	return s


## Tonight's heroine night is on and she is in the next fight (one of the units the fight takes from the
## board, in the order start_fight takes them).
func heroine_fights() -> bool:
	var hn: NightModifierData = run.heroine_mod(run.night)
	if hn == null:
		return false
	var hexes: Array = run.board.keys()
	hexes.sort()
	for i: int in mini(hexes.size(), run.team_size()):
		if (run.board[hexes[i]] as OwnedUnit).data.id == hn.heroine:
			return true
	return false


## The advisor's heroine night (GDD section 15): its rule only works if she fights.
func _apply_heroine_night(s: FightSetup) -> void:
	var hn: NightModifierData = run.heroine_mod(run.night)
	if hn == null:
		return
	var fights: bool = false
	for p: UnitPlacement in s.player:
		fights = fights or p.data.id == hn.heroine
	if not fights:
		return
	var who: Array[UnitPlacement] = []
	for p: UnitPlacement in s.player:
		var row: int = Hex.cell(p.hex).y
		match hn.target:
			NightModifierData.Target.HER:
				if p.data.id == hn.heroine:
					who.append(p)
			NightModifierData.Target.FRONT_ROW:
				if row == Hex.PLAYER_FIRST_ROW:
					who.append(p)
			NightModifierData.Target.BACK_ROW:
				if row == Hex.BACK_ROW:
					who.append(p)
			_:
				who.append(p)
	if hn.target == NightModifierData.Target.BOTH_SIDES:
		who.append_array(s.enemies)
	for p: UnitPlacement in who:
		match hn.effect:
			NightModifierData.Effect.STAT_PM:
				p.add_bonus(hn.stat, hn.value)
				if hn.stat_b != Stat.Kind.NONE:
					p.add_bonus(hn.stat_b, hn.value_b)
			NightModifierData.Effect.ARMOR_FLAT:
				p.armor_flat += hn.value
			NightModifierData.Effect.SHIELD_PM:
				p.shield_pm += hn.value
			NightModifierData.Effect.START_MANA:
				p.start_mana += hn.value


## Plays the fight that was started and not finished (you quit in it) to its end: the same setup and seed
## give the same result. Returns {"setup": FightSetup, "result": finish_fight()'s answer}, or {} when no
## fight was started.
func resolve_started_fight() -> Dictionary:
	if not fight_started or is_over():
		return {}
	var setup: FightSetup = start_fight()
	setup.record_events = false
	var r: FightResult = CombatSim.new(setup).run()
	return {"setup": setup, "result": finish_fight(r)}


## Gold, castle damage and the why line. Then the next prep (free new shop unless locked), or the end
## of the night. Returns {"won", "gold", "castle_damage", "why", "final_stand", "night_over", "run_over"}.
func finish_fight(r: FightResult) -> Dictionary:
	if is_over():
		return last_result
	fight_started = false
	var won: bool = r.won()
	var carrier: bool = CastleGear.carrier_fight(self)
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
	var gear_id: StringName = CastleGear.elite_fought(run, won) if carrier else &""
	run._log_fight(won)
	var res: Dictionary = {"won": won, "gold": g, "castle_damage": dmg, "why": WhyLine.make(self, r),
			"final_stand": false, "night_over": false, "run_over": false,
			"gear_won": gear_id if won else &"", "gear_lost": gear_id if not won else &""}
	var last_fight: bool = fight >= fights()
	if run.castle_health <= 0:
		run._finish(false)
	elif kind() == &"final" and last_fight:
		if won:
			run._finish(true)
		elif not final_stand_used and not final_stand and run.has_final_stand():
			final_stand = true
			final_stand_used = true
			run.gold += RunState.econ().gold_final_stand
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

## Prep state, and whether a fight was started (it is played to its end on load: fight_started).
func to_dict() -> Dictionary:
	var s: Array = []
	for d: UnitData in shop:
		s.append(String(d.id) if d != null else null)
	return {
		"fight": fight, "shop": s, "locked": locked, "final_stand": final_stand,
		"final_stand_used": final_stand_used, "combat_gold": combat_gold, "interest_gold": interest_gold,
		"spent_gold": spent_gold, "wins": wins, "over": _over, "rolls": _rolls, "free_rerolls": free_rerolls,
		"fight_started": fight_started,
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
	n.fight_started = bool(d.get("fight_started", false))
	return n
