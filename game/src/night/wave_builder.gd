## Makes the enemy waves from the run seed, never by hand (GDD section 5, "Waves").
## The ghost preview and the real fight both come from here, so they always match.
class_name WaveBuilder
extends RefCounted

## Columns from the middle out: the most expensive enemies stand in the middle.
const COLUMN_ORDER: Array[int] = [3, 2, 4, 1, 5, 0, 6]
const MELEE_ROWS: Array[int] = [3, 2]
const RANGED_ROWS: Array[int] = [1, 0]
## From this fight number on, enemies get GROW_PM per mille more health and attack per fight.
const GROW_FROM: int = 12
const GROW_PM: int = 7
## The late step with gear on (CastleGear.on). The design planned 10, but with 200 bot runs gear then took
## 2 points of run wins away, and with the horn and staff cut down 8 still left it under the 8-15 band. So it
## matches GROW_PM for now; it's the first knob if gear gets stronger.
const GROW_PM_GEAR: int = 7


## Fight number through the whole run, 1..50.
static func fight_number(night: int, fight: int) -> int:
	return (night - 1) * 5 + fight


## budget = 4 + 1.6 x fight number; elite x1.15 (x1.11 when he wears gear: `carrier`), boss x1.25,
## nights 1-2 x0.85. Rounded to whole gold.
static func budget(night: int, fight: int, kind: StringName, carrier: bool = false) -> int:
	var x: int = (40 + 16 * fight_number(night, fight)) * 1000
	if fight == 5:
		if kind == &"boss" or kind == &"final":
			x = x * 1250 / 1000
		elif carrier:
			x = x * CastleGear.CARRIER_BUDGET_PM / 1000
		else:
			x = x * 1150 / 1000
	if night <= 2:
		x = x * 850 / 1000
	return (x + 5000) / 10000


## Unit gold value of one enemy: cost x 1 / 3 / 9.
static func value(cost: int, star: int) -> int:
	return cost * [1, 3, 9][clampi(star, 1, 3) - 1]


static func max_cost_for(night: int, fight: int) -> int:
	return clampi(1 + (fight_number(night, fight) + 2) / 9, 1, 5)


## One wave. `boss` is the boss body for a boss fight, else null. `elite_gear`: the piece the elite
## wears (a carrier night's 5th fight), else null. `gear_on`: gear is on in this run (the late step).
static func build(rc: RunContent, run_seed: int, night: int, fight: int, kind: StringName, team_size: int,
		et: EnemyTypeData, extra_enemies: int, boss: UnitData, elite_gear: GearData = null,
		gear_on: bool = false) -> Array[UnitPlacement]:
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.WAVES, night, fight)
	var left: int = budget(night, fight, kind, elite_gear != null)
	var max_n: int = team_size + 2 + extra_enemies
	var out: Array[UnitPlacement] = []
	var boss_p: UnitPlacement = null
	if boss != null:
		boss_p = UnitPlacement.new(boss, 3)
		left -= left * 40 / 100
		max_n -= 1
	var max_cost: int = max_cost_for(night, fight)
	var min_cost: int = maxi(1, max_cost - 2)
	var more: int = mini(2, fight_number(night, fight) / 10 + rng.bounded(2))
	var n: int = clampi(team_size + more + extra_enemies, 1, max_n)
	n = clampi(n, 1, maxi(1, left / min_cost))
	var costs: Array[int] = []
	for i: int in n:
		var k: int = n - i
		var avg: int = left / k
		var c: int = clampi(avg - rng.bounded(2), min_cost, max_cost)
		c = mini(c, maxi(1, left - (k - 1) * min_cost))
		costs.append(c)
		left -= c
	costs.sort()
	costs.reverse()
	var stars: Array[int] = []
	stars.resize(n)
	stars.fill(1)
	for target: int in [2, 3]:
		for i: int in n:
			var step: int = value(costs[i], target) - value(costs[i], target - 1)
			if stars[i] == target - 1 and left >= step:
				stars[i] = target
				left -= step
	# Which ones are ranged: 40% (Ambushers 60%), picked by the seed.
	var ranged_pct: int = 60 if et != null and et.target_rule == EnemyTypeData.TargetRule.BACKLINE_FIRST else 40
	var ranged_n: int = (n * ranged_pct + 50) / 100
	var idx: Array[int] = []
	for i: int in n:
		idx.append(i)
	for i: int in range(n - 1, 0, -1):
		var j: int = rng.bounded(i + 1)
		var t: int = idx[i]
		idx[i] = idx[j]
		idx[j] = t
	var is_ranged: Array[bool] = []
	is_ranged.resize(n)
	is_ranged.fill(false)
	for i: int in ranged_n:
		is_ranged[idx[i]] = true
	# Elite: the strongest enemy of a normal night's 5th fight is one star higher and carries the rule x2.
	var elite_i: int = -1
	if fight == 5 and boss == null and n > 0:
		elite_i = 0
	var melee: Array[UnitPlacement] = []
	var ranged: Array[UnitPlacement] = []
	if boss_p != null:
		melee.append(boss_p)
	for i: int in n:
		var elite: bool = i == elite_i
		var p := UnitPlacement.new(rc.body(et, is_ranged[i], costs[i], elite), mini(3, stars[i] + (1 if elite else 0)))
		if elite:
			p.rule_x = 2
			if elite_gear != null:
				elite_gear.apply(p)
		(ranged if is_ranged[i] else melee).append(p)
	# Late nights: enemies grow tougher on top of the budget (tuned with the bot, see RunBot).
	var grow: int = maxi(0, fight_number(night, fight) - GROW_FROM) * (GROW_PM_GEAR if gear_on else GROW_PM)
	if grow > 0:
		for p: UnitPlacement in melee + ranged:
			p.add_bonus(Stat.Kind.HEALTH, grow)
			p.add_bonus(Stat.Kind.ATTACK, grow)
	_place(melee, MELEE_ROWS)
	_place(ranged, RANGED_ROWS)
	out.append_array(melee)
	out.append_array(ranged)
	return out


## Night 0 (GDD section 4): a fixed table of wild animals, no budget and no seed.
## Fight 1: 2 Wolves. Fight 2: 2 Wolves and a Boar. Fight 3: a Bear (elite, "!") and 2 Wolves.
static func build_night0(rc: RunContent, fight: int) -> Array[UnitPlacement]:
	var melee: Array[UnitPlacement] = []
	match fight:
		2:
			melee.append(UnitPlacement.new(rc.boar, 1))
		3:
			var bear := UnitPlacement.new(rc.elite_of(rc.bear), 1)
			bear.rule_x = 2
			melee.append(bear)
	melee.append(UnitPlacement.new(rc.wolf, 1))
	melee.append(UnitPlacement.new(rc.wolf, 1))
	_place(melee, MELEE_ROWS)
	return melee


## Hexes in order: first row first, middle columns first. Spills into the other rows if full.
static func _place(list: Array[UnitPlacement], rows: Array[int]) -> void:
	var hexes: Array[int] = []
	var all_rows: Array[int] = rows.duplicate()
	for r: int in [3, 2, 1, 0]:
		if not all_rows.has(r):
			all_rows.append(r)
	for r: int in all_rows:
		for c: int in COLUMN_ORDER:
			hexes.append(Hex.index(Vector2i(c, r)))
	for i: int in list.size():
		list[i].hex = hexes[i]
