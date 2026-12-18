## DEV FAKE of the LOGIC agent's NightState (contract API), just enough to drive the screens.
class_name NightState
extends RefCounted

signal changed

enum Zone { BENCH, BOARD }

var run: RunState
var fight: int = 1
var shop: Array[UnitData] = []
var locked: bool = false
var _gold_at_start: int = 0


func _init(p_run: RunState) -> void:
	run = p_run
	_gold_at_start = run.gold
	shop.resize(5)
	_roll()


func _roll() -> void:
	var pool: Array[UnitData] = []
	for u: UnitData in run.content.units:
		if u.cost <= mini(5, 1 + run.night / 2):
			pool.append(u)
	for i: int in 5:
		shop[i] = pool[run.rng.randi() % pool.size()]


func buy(slot: int) -> bool:
	var d: UnitData = shop[slot]
	if d == null or run.gold < d.cost:
		return false
	var free: int = run.bench.find(null)
	if free < 0:
		return false
	run.gold -= d.cost
	run.ledger["spent"] = int(run.ledger["spent"]) + d.cost
	run.bench[free] = OwnedUnit.new(d, 1, d.cost)
	shop[slot] = null
	changed.emit()
	return true


func sell(zone: Zone, index: int) -> bool:
	var u: OwnedUnit = null
	if zone == Zone.BENCH:
		u = run.bench[index]
		run.bench[index] = null
	else:
		u = run.board.get(index)
		run.board.erase(index)
	if u == null:
		return false
	run.gold += u.paid
	changed.emit()
	return true


func move(from_zone: Zone, from_index: int, to_zone: Zone, to_index: int) -> bool:
	var a: OwnedUnit = _slot_get(from_zone, from_index)
	var b: OwnedUnit = _slot_get(to_zone, to_index)
	if a == null:
		return false
	if to_zone == Zone.BOARD and from_zone == Zone.BENCH and b == null and on_board_count() >= run.team_size():
		return false
	_slot_set(from_zone, from_index, b)
	_slot_set(to_zone, to_index, a)
	changed.emit()
	return true


func _slot_get(z: Zone, i: int) -> OwnedUnit:
	return run.bench[i] if z == Zone.BENCH else run.board.get(i)


func _slot_set(z: Zone, i: int, u: OwnedUnit) -> void:
	if z == Zone.BENCH:
		run.bench[i] = u
	elif u == null:
		run.board.erase(i)
	else:
		run.board[i] = u


func reroll() -> bool:
	if run.gold < reroll_price():
		return false
	run.gold -= reroll_price()
	run.ledger["spent"] = int(run.ledger["spent"]) + reroll_price()
	_roll()
	changed.emit()
	return true


func toggle_lock() -> void:
	locked = not locked
	changed.emit()


func reroll_price() -> int:
	return 2


func on_board_count() -> int:
	return run.board.size()


func active_traits() -> Array[Dictionary]:
	var counts: Dictionary = {}
	var seen: Dictionary = {}
	for h: int in run.board:
		var u: OwnedUnit = run.board[h]
		if seen.has(u.data.id):
			continue
		seen[u.data.id] = true
		for t: TraitData in u.data.traits:
			counts[t] = int(counts.get(t, 0)) + 1
	var out: Array[Dictionary] = []
	for t: TraitData in counts:
		out.append({"trait": t, "count": counts[t], "tier": t.tier_for(counts[t])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["tier"] != b["tier"]:
			return a["tier"] > b["tier"]
		return a["count"] > b["count"])
	return out


func ghost_wave() -> Array[UnitPlacement]:
	var out: Array[UnitPlacement] = []
	var n: int = 2 + fight + run.night / 2
	for i: int in n:
		var d: UnitData = run.content.units[(i * 7 + fight * 3 + run.night) % run.content.units.size()]
		out.append(UnitPlacement.new(d, 1, Hex.index(Vector2i((i * 2 + fight) % Hex.COLS, (i / Hex.COLS) + (i % 2)))))
	return out


func at_stake() -> int:
	return 3 + fight


func start_fight() -> FightSetup:
	var s := FightSetup.new()
	s.config = run.content.config
	s.rng_seed = run.night * 100 + fight
	s.record_events = true
	s.enemy_type = run.enemy_type_for(run.night)
	for h: int in run.board:
		var u: OwnedUnit = run.board[h]
		s.player.append(UnitPlacement.new(u.data, u.star, h))
	s.enemies = ghost_wave()
	return s


func finish_fight(r: FightResult) -> Dictionary:
	var won: bool = r.won()
	var g: int = 6 if won else 3
	var dmg: int = 0 if won else at_stake()
	run.gold += g
	run.ledger["combat"] = int(run.ledger["combat"]) + g
	run.castle_health = maxi(0, run.castle_health - dmg)
	fight += 1
	if not locked:
		_roll()
	changed.emit()
	var why: String = "Your front line held." if won else "They broke through your front line."
	return {"won": won, "gold": g, "castle_damage": dmg, "why": why}


func is_over() -> bool:
	return fight > 5 or run.castle_health <= 0
