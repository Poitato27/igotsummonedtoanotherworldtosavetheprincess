## Makes the enemy board for a fight from a seed (GDD §3 "Enemy strength", §8 WaveGenerator).
## Same inputs = same wave, so the preview, Scout and the real fight always match.
## Budget order: table number (with elite/boss x) -> + partner -> x Bounty and difficulty.
## Gold value: 1-star = cost, 2-star = 3 x cost, 3-star = 9 x cost. Max enemies = planned level + 2.
class_name WaveGenerator
extends RefCounted

enum FightKind { NORMAL, ELITE, BOSS }

## Inputs that change the budget but are not built in M1 yet (partner, Bounty, difficulty).
class BudgetInputs:
	extends RefCounted
	var partner_star: int = 0          # 0 = no partner on the board
	var bounty: bool = false
	var difficulty_pm: int = 1000
	var elite_rule_x: int = 2         # elites carry tonight's enemy-type rule this many times


static func table_budget(cfg: EconomyConfig, night: int, fight: int, kind: FightKind) -> int:
	var raw: int = cfg.budget_raw(night, fight)
	match kind:
		FightKind.ELITE:
			return FixedMath.apply_pm_round(raw, cfg.elite_budget_pm)
		FightKind.BOSS:
			return FixedMath.apply_pm_round(raw, cfg.boss_budget_pm)
	return raw


static func final_budget(cfg: EconomyConfig, night: int, fight: int, kind: FightKind, inputs: BudgetInputs) -> int:
	var b: int = table_budget(cfg, night, fight, kind)
	# Night tune of the table number (EconomyConfig.budget_pm_by_night), before the add-ons.
	var tune: int = cfg.budget_pm_by_night[clampi(night, 1, 4) - 1]
	if tune != 1000:
		b = maxi(1, FixedMath.apply_pm_round(b, tune))
	if inputs.partner_star == 1:
		b += 3
	elif inputs.partner_star >= 2:
		b += 9
	if inputs.bounty:
		b = FixedMath.apply_pm_round(b, cfg.bounty_budget_pm)
	if inputs.difficulty_pm != 1000:
		b = FixedMath.apply_pm_round(b, inputs.difficulty_pm)
	return b


## Builds a wave. Enemies take the enemy rows (0-3): melee in front (row 3, then 2), ranged at the back.
## `elites` elite enemies (threat 2) are picked first; an ELITE fight always has at least 1.
## A BOSS fight puts `boss` in the middle of the front (ranged bosses: the back) with boss_share_pm of
## the final budget; the rest of the budget buys the other enemies. `retry` (final-boss retry) gives a
## new seed for the same fight.
static func generate(content: ContentSet, night: int, fight: int, run_seed: int, inputs: BudgetInputs = null, kind: FightKind = FightKind.NORMAL, elites: int = 0, boss: UnitData = null, retry: int = 0) -> Array[UnitPlacement]:
	var cfg: EconomyConfig = content.config
	if inputs == null:
		inputs = BudgetInputs.new()
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.WAVES, night, fight, retry)
	var budget: int = final_budget(cfg, night, fight, kind, inputs)
	if kind == FightKind.ELITE:
		elites = maxi(elites, 1)
	var max_count: int = cfg.max_enemies(night, fight)
	var boss_place: UnitPlacement = null
	if kind == FightKind.BOSS and boss != null:
		var share: int = FixedMath.apply_pm_round(budget, cfg.boss_share_pm)
		boss_place = boss_placement(boss, share, cfg.boss_power_pm)
		budget -= share
		max_count -= 1
	# Highest cost allowed tonight: 2 on night 1, then one more per night (cap 5).
	var cost_cap: int = mini(1 + night, 5)
	var pool: Array[UnitData] = []
	for t: UnitData in content.enemy_templates:
		if t.threat <= 1 and t.cost <= cost_cap:
			pool.append(t)
	assert(not pool.is_empty(), "no enemy templates")

	var picked: Array[UnitData] = []
	var stars: Array[int] = []
	var left: int = budget
	var elite_pool: Array[UnitData] = content.elite_templates.duplicate()
	if elite_pool.is_empty():
		for t: UnitData in content.enemy_templates:
			if t.threat > 1:
				elite_pool.append(t)
	var n_elite: int = 0
	for e: int in elites:
		if elite_pool.is_empty():
			break
		var et: UnitData = elite_pool[rng.bounded(elite_pool.size())]
		n_elite += 1
		picked.append(et)
		stars.append(1)
		left -= et.cost
	# 1. Fill the count with 1-star enemies the budget can pay for.
	while picked.size() < max_count:
		var can: Array[UnitData] = []
		for t: UnitData in pool:
			if t.cost <= left:
				can.append(t)
		if can.is_empty():
			break
		var t2: UnitData = can[rng.bounded(can.size())]
		picked.append(t2)
		stars.append(1)
		left -= t2.cost
	# 2. Left-over budget makes enemies stronger (more stars). 1->2 costs 2 x cost, 2->3 costs 6 x cost.
	var tries: int = 0
	while left > 0 and tries < 64 and not picked.is_empty():
		tries += 1
		var i: int = rng.bounded(picked.size())
		var step_cost: int = picked[i].cost * (2 if stars[i] == 1 else 6)
		if stars[i] < 3 and step_cost <= left:
			stars[i] += 1
			left -= step_cost
		else:
			# Try the cheapest upgrade left; stop if none fits.
			var best: int = -1
			var best_cost: int = 1 << 30
			for j: int in picked.size():
				if stars[j] >= 3:
					continue
				var c: int = picked[j].cost * (2 if stars[j] == 1 else 6)
				if c < best_cost:
					best_cost = c
					best = j
			if best < 0 or best_cost > left:
				break
			stars[best] += 1
			left -= best_cost

	# 3. Place them (the boss first, in the middle of its row).
	var front: Array[int] = _row_hexes(3) + _row_hexes(2)
	var back: Array[int] = _row_hexes(0) + _row_hexes(1)
	var out: Array[UnitPlacement] = []
	if boss_place != null:
		var mid: int = Hex.index(Vector2i(Hex.COLS >> 1, 0 if boss.is_ranged() else 3))
		boss_place.hex = mid
		(back if boss.is_ranged() else front).erase(mid)
		out.append(boss_place)
	for i: int in picked.size():
		var list: Array[int] = back if picked[i].is_ranged() else front
		if list.is_empty():
			list = front if not front.is_empty() else back
		var k: int = rng.bounded(list.size())
		var hex: int = list[k]
		list.remove_at(k)
		var up := UnitPlacement.new(picked[i], stars[i], hex)
		if i < n_elite:
			up.rule_x = inputs.elite_rule_x
		out.append(up)
	return out


## A boss worth `value` gold: 5-cost stats at 1★, with health, attack and ability power each times
## sqrt(value / 5) x boss_power_pm, so its power (health x damage) grows in line with its value, like stars do.
static func boss_placement(boss: UnitData, value: int, power_pm: int = 1000) -> UnitPlacement:
	var p := UnitPlacement.new(boss, 1)
	p.stat_cost = 5
	var m: int = FixedMath.apply_pm(FixedMath.isqrt(FixedMath.floor_div(value * 1000000, 5)), power_pm)
	m = maxi(1000, m)   # per mille
	p.bonus_pm.resize(Stat.Kind.size())
	p.bonus_pm[Stat.Kind.HEALTH] = m - 1000
	p.bonus_pm[Stat.Kind.ATTACK] = m - 1000
	p.bonus_pm[Stat.Kind.ABILITY_POWER] = m - 1000
	return p


## Gold value of a wave (for tests): 1-star = cost, 2-star = 3 x cost, 3-star = 9 x cost.
static func wave_value(wave: Array[UnitPlacement]) -> int:
	var v: int = 0
	for p: UnitPlacement in wave:
		v += p.data.cost * (1 if p.star == 1 else (3 if p.star == 2 else 9))
	return v


static func _row_hexes(row: int) -> Array[int]:
	var out: Array[int] = []
	for c: int in Hex.COLS:
		out.append(row * Hex.COLS + c)
	return out
