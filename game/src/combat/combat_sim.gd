## The fight, headless and deterministic (GDD section 5 "How a fight works", section 11). Plain TFT-style:
## your team against the enemy team on one hex board, and the last team standing wins.
## - 20 ticks per second, whole numbers only, our own PCG32. No floats, no Settings, no Nodes.
## - Each tick: every unit picks its action from the start-of-tick state; then moves, damage and
##   healing all land together; then dead units are removed; then the end of the fight is checked.
## - Ids: your units by hex index, then enemies by hex index.
## - Units block hexes. Moving toward a target is a BFS over free hexes (fixed neighbor order).
## The board view (scenes/night) only reads this; it never changes it.
class_name CombatSim
extends RefCounted

## GEAR: a unit's piece of gear worked (a = the wearer); only in fights with gear.
enum Ev { MOVE = 1, ATTACK, DAMAGE, HEAL, CAST, DEATH, JUMP, SHIELD, STUN, TICK, GEAR }

const NO_UNIT: int = -1

var cfg: FightConfig
var setup: FightSetup
var rng: Pcg32
var tick: int = 0
var units: Array[CombatUnit] = []
var result: FightResult = FightResult.new()
## Flat event log: [tick, type, a, b, value] per event. Only filled with setup.record_events.
var events: PackedInt32Array = PackedInt32Array()
var trait_counts: Dictionary[StringName, int] = {}
var trait_tiers: Dictionary[StringName, int] = {}

var _occ: PackedInt32Array = PackedInt32Array()      # hex -> unit id or -1
var _blocked: PackedByteArray = PackedByteArray()    # hex -> 1 if a unit stands there (start of tick)
var _bfs: HexPathing = HexPathing.new()
var _claimed: PackedInt32Array = PackedInt32Array()
var _record: bool = false
var _max_ticks: int = 700

# Actions picked this tick (phase 1), applied in phase 2.
var _move_unit: PackedInt32Array = PackedInt32Array()
var _move_to: PackedInt32Array = PackedInt32Array()
var _hit_src: PackedInt32Array = PackedInt32Array()
var _hit_tgt: PackedInt32Array = PackedInt32Array()
var _hit_amt: PackedInt32Array = PackedInt32Array()
var _hit_true: PackedByteArray = PackedByteArray()
var _hit_ability: PackedByteArray = PackedByteArray()
# Burns from attacks (Order of the Flame), applied with the casts: [target, per second, until tick].
var _burn_tgt: PackedInt32Array = PackedInt32Array()
var _burn_ps: PackedInt32Array = PackedInt32Array()
var _burn_until: PackedInt32Array = PackedInt32Array()
var _casts: Array[Array] = []
var _revived: bool = false   # the Second Wind boon was used this fight
var _malgrave_called: bool = false   # [caster id, target ids (PackedInt32Array), EffectData]
var _gear_on: bool = false   # someone in this fight wears gear (the gear steps run only then)
# Maul knockbacks this tick (applied with the casts): attacker id, target id.
var _push_src: PackedInt32Array = PackedInt32Array()
var _push_tgt: PackedInt32Array = PackedInt32Array()


func _init(p_setup: FightSetup) -> void:
	setup = p_setup
	cfg = p_setup.config
	_record = p_setup.record_events
	_max_ticks = cfg.max_ticks_boss if p_setup.is_boss else cfg.max_ticks
	rng = Pcg32.new(p_setup.rng_seed, RngStreams.Stream.COMBAT)
	_occ.resize(Hex.COUNT)
	_occ.fill(NO_UNIT)
	_blocked.resize(Hex.COUNT)
	_claimed.resize(Hex.COUNT)
	_claimed.fill(NO_UNIT)
	_build_units()
	_team_shields()
	_buy_shields()
	if _gear_on:
		_gear_horns()
	_ambush_jumps()
	_rogue_jumps()
	if _gear_on:
		_gear_jumps()
		_gear_taunts()
	if p_setup.boss_rule == &"brannoc":
		_brannoc_charge()


# ---------------------------------------------------------------- setup

func _build_units() -> void:
	var mine: Array[UnitPlacement] = setup.player.duplicate()
	mine.sort_custom(func(a: UnitPlacement, b: UnitPlacement) -> bool: return a.hex < b.hex)
	var foes: Array[UnitPlacement] = setup.enemies.duplicate()
	foes.sort_custom(func(a: UnitPlacement, b: UnitPlacement) -> bool: return a.hex < b.hex)
	_count_traits(mine)
	for p: UnitPlacement in mine:
		_add(_make_unit(p, CombatUnit.Team.PLAYER))
	for p: UnitPlacement in foes:
		_add(_make_unit(p, CombatUnit.Team.ENEMY))


func _add(u: CombatUnit) -> void:
	u.id = units.size()
	units.append(u)
	assert(_occ[u.hex] == NO_UNIT, "two units on hex %d" % u.hex)
	_occ[u.hex] = u.id


func _count_traits(mine: Array[UnitPlacement]) -> void:
	var seen: Dictionary[StringName, bool] = {}
	var trait_by_id: Dictionary[StringName, TraitData] = {}
	for p: UnitPlacement in mine:
		if seen.has(p.data.id):
			continue   # copies don't stack
		seen[p.data.id] = true
		for t: TraitData in p.data.traits:
			trait_counts[t.id] = trait_counts.get(t.id, 0) + 1
			trait_by_id[t.id] = t
	for tid: StringName in setup.trait_bonus:
		if trait_counts.has(tid):
			trait_counts[tid] += setup.trait_bonus[tid]
	for tid: StringName in trait_counts:
		var tier: int = trait_by_id[tid].tier_for(trait_counts[tid])
		if tier >= 0:
			trait_tiers[tid] = tier


func _make_unit(p: UnitPlacement, team: CombatUnit.Team) -> CombatUnit:
	var u := CombatUnit.new()
	var d: UnitData = p.data
	var c: int = clampi(d.cost, 1, 5) - 1
	var s: int = clampi(p.star, 1, 3) - 1
	u.side = team
	u.data = d
	u.star = p.star
	u.hex = p.hex
	u.start_hex = p.hex
	var health: int = cfg.base_health[c]
	var atk: int = cfg.base_attack[c]
	var arm: int = cfg.base_armor[c]
	u.attack_range = cfg.melee_range
	match d.role:
		UnitData.Role.KNIGHT:
			health = FixedMath.apply_pm(health, cfg.knight_health_pm)
			atk = FixedMath.apply_pm(atk, cfg.knight_attack_pm)
			arm += cfg.knight_armor_flat
		UnitData.Role.ARCHER, UnitData.Role.MAGE:
			health = FixedMath.apply_pm(health, cfg.ranged_health_pm)
			u.attack_range = cfg.ranged_range
			u.is_ranged = true
		UnitData.Role.CLERIC:
			health = FixedMath.apply_pm(health, cfg.cleric_health_pm)
			u.attack_range = cfg.cleric_range
			u.is_ranged = true
		UnitData.Role.ROGUE:
			health = FixedMath.apply_pm(health, cfg.rogue_health_pm)
			atk = FixedMath.apply_pm(atk, cfg.rogue_attack_pm)
	# Stars first, then all % bonuses in one multiply per stat.
	health = FixedMath.apply_pm(health, cfg.star_health_pm[s])
	atk = FixedMath.apply_pm(atk, cfg.star_attack_pm[s])
	var health_bonus: int = p.bonus(Stat.Kind.HEALTH) + d.health_pm - 1000
	var as_bonus: int = p.bonus(Stat.Kind.ATTACK_SPEED)
	var atk_bonus: int = p.bonus(Stat.Kind.ATTACK)
	var armor_pm: int = p.bonus(Stat.Kind.ARMOR)
	var ap_bonus: int = p.bonus(Stat.Kind.ABILITY_POWER)
	var heal_bonus: int = p.bonus(Stat.Kind.HEALING)
	var burn_bonus: int = p.bonus(Stat.Kind.BURN)
	if team == CombatUnit.Team.PLAYER:
		for t: TraitData in d.traits:
			if not trait_tiers.has(t.id):
				continue
			var tier: int = trait_tiers[t.id]
			if tier < t.bonus_values.size():
				match t.bonus_stat:
					Stat.Kind.ARMOR:
						arm += t.bonus_values[tier]
					Stat.Kind.HEALTH:
						health_bonus += t.bonus_values[tier]
					Stat.Kind.ATTACK_SPEED:
						as_bonus += t.bonus_values[tier]
					Stat.Kind.ABILITY_POWER:
						ap_bonus += t.bonus_values[tier]
					Stat.Kind.HEALING:
						heal_bonus += t.bonus_values[tier]
			if tier < t.special_values.size():
				match t.special:
					TraitData.Special.ATTACK_SPEED_STACKS:
						u.stack_pm = t.special_values[tier]
						u.max_stacks = t.max_stacks
					TraitData.Special.BURN_ON_HIT:
						u.burn_on_hit_pm = t.special_values[tier]
						u.burn_ticks = t.effect_ticks
					TraitData.Special.DODGE_CHANCE:
						u.dodge_pm = t.special_values[tier]
					TraitData.Special.CRIT_CHANCE:
						u.crit_pm = t.special_values[tier]
	else:
		var et: EnemyTypeData = setup.enemy_type
		health_bonus += setup.enemy_health_pm
		if et != null:
			# Elites carry the enemy type rule x2: every part of it counts twice.
			var x: int = maxi(1, p.rule_x)
			health_bonus += (et.health_pm - 1000) * x
			arm += et.armor_bonus * x
			as_bonus += (et.attack_speed_pm - 1000) * x
			u.target_rule = et.target_rule
			u.ability_taken_pm = maxi(0, 1000 - (1000 - et.ability_taken_pm) * x)
			u.early_attack_pm = 1000 + (et.early_attack_pm - 1000) * x
			u.early_until = et.early_ticks
			ap_bonus += (et.ability_power_pm - 1000) * x
			u.mana += et.start_mana * x
			# Ambushers x2: the elite's first second after its jump hits twice as hard.
			if x >= 2 and et.target_rule == EnemyTypeData.TargetRule.BACKLINE_FIRST:
				u.early_attack_pm = 2000
				u.early_until = cfg.ticks_per_second
	u.max_hp = FixedMath.apply_pm(health, 1000 + health_bonus)
	u.hp = u.max_hp
	u.attack = FixedMath.apply_pm(atk, 1000 + atk_bonus)
	u.armor = maxi(0, FixedMath.apply_pm(arm + p.armor_flat, 1000 + armor_pm))
	u.start_shield_pm = p.shield_pm
	u.attack_speed = FixedMath.apply_pm(cfg.base_attack_speed[c], maxi(100, 1000 + as_bonus))
	u.mana += cfg.base_mana_start[c] + p.start_mana
	u.max_mana = cfg.base_mana_max[c] if d.ability != null and not d.ability.effects.is_empty() else 0
	if u.max_mana > 0 and setup.mana_cost_delta != 0:
		u.max_mana = maxi(10, u.max_mana + setup.mana_cost_delta)
	if u.is_ranged and setup.ranged_range_delta != 0:
		u.attack_range = maxi(1, u.attack_range + setup.ranged_range_delta)
	if team == CombatUnit.Team.PLAYER and setup.archer_range_delta != 0 and (d.role == UnitData.Role.ARCHER or d.has_trait(&"archer")):
		u.attack_range = maxi(1, u.attack_range + setup.archer_range_delta)
	if p.gear_effect != GearData.Effect.NONE:
		_gear_unit(u, p)
	u.ability_pm = FixedMath.apply_pm(cfg.star_ability_pm[s], maxi(0, 1000 + ap_bonus))
	u.heal_pm = maxi(0, 1000 + heal_bonus)
	if u.burn_on_hit_pm > 0:
		u.burn_on_hit_pm = FixedMath.apply_pm(u.burn_on_hit_pm, maxi(0, 1000 + burn_bonus))
	# Buys and boons add chance points to dodge and crit (only if the trait gave some).
	if u.dodge_pm > 0:
		u.dodge_pm = clampi(u.dodge_pm + p.bonus(Stat.Kind.DODGE), 0, cfg.max_chance_pm)
	if u.crit_pm > 0:
		u.crit_pm = clampi(u.crit_pm + p.bonus(Stat.Kind.CRIT), 0, cfg.max_chance_pm)
	u.threat = d.threat if team == CombatUnit.Team.ENEMY else 0
	u.move_ticks = d.move_ticks if d.move_ticks > 0 else cfg.move_ticks
	if team == CombatUnit.Team.ENEMY and setup.enemy_type != null and setup.enemy_type.move_ticks > 0:
		u.move_ticks = setup.enemy_type.move_ticks
	if setup.move_ticks_pm != 1000:
		u.move_ticks = maxi(1, FixedMath.apply_pm_round(u.move_ticks, setup.move_ticks_pm))
	return u


## Cleric: at fight start every unit on your team gets a shield (the best active one counts).
func _team_shields() -> void:
	var best: int = 0
	var ticks: int = 0
	for u: CombatUnit in units:
		if u.side != CombatUnit.Team.PLAYER:
			continue
		for t: TraitData in u.data.traits:
			if t.special == TraitData.Special.TEAM_SHIELD_AT_START and trait_tiers.has(t.id):
				var tier: int = trait_tiers[t.id]
				if tier < t.special_values.size() and t.special_values[tier] > best:
					best = t.special_values[tier]
					ticks = t.effect_ticks
	if best <= 0:
		return
	for u: CombatUnit in units:
		if u.side == CombatUnit.Team.PLAYER:
			u.shield = best
			u.shield_until = ticks


## Holy water: a shield worth part of max health, for the whole fight (kept if a trait shield is bigger).
func _buy_shields() -> void:
	for u: CombatUnit in units:
		if u.start_shield_pm <= 0:
			continue
		var s: int = FixedMath.apply_pm(u.max_hp, u.start_shield_pm)
		if s > u.shield:
			u.shield = s
		u.shield_until = _max_ticks


## Ambushers: at fight start, in id order, each jumps next to your lowest-id ranged unit (range 3+)
## that still has a free hex next to it, onto the free hex with the lowest index.
func _ambush_jumps() -> void:
	for u: CombatUnit in units:
		if u.side != CombatUnit.Team.ENEMY or u.target_rule != EnemyTypeData.TargetRule.BACKLINE_FIRST:
			continue
		for v: CombatUnit in units:
			if v.side != CombatUnit.Team.PLAYER or v.attack_range < 3:
				continue
			var best: int = Hex.INVALID
			for n: int in Hex.neighbors(v.hex):
				if _occ[n] == NO_UNIT and (best == Hex.INVALID or n < best):
					best = n
			if best != Hex.INVALID:
				if _record:
					_log(Ev.JUMP, u.id, u.hex, best)
				_occ[u.hex] = NO_UNIT
				u.hex = best
				_occ[best] = u.id
				break


## Rogues (yours): at fight start, in id order, each jumps next to the enemy farthest back (lowest
## row, then lowest id) that still has a free hex next to it, onto the free hex with the lowest index.
func _rogue_jumps() -> void:
	for u: CombatUnit in units:
		if u.side != CombatUnit.Team.PLAYER or u.data.role != UnitData.Role.ROGUE:
			continue
		var foes: Array[CombatUnit] = []
		for v: CombatUnit in units:
			if v.side == CombatUnit.Team.ENEMY:
				foes.append(v)
		foes.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool:
			var ra: int = FixedMath.floor_div(a.hex, Hex.COLS)
			var rb: int = FixedMath.floor_div(b.hex, Hex.COLS)
			return ra < rb or (ra == rb and a.id < b.id))
		for v: CombatUnit in foes:
			var best: int = Hex.INVALID
			for n: int in Hex.neighbors(v.hex):
				if _occ[n] == NO_UNIT and (best == Hex.INVALID or n < best):
					best = n
			if best != Hex.INVALID:
				if _record:
					_log(Ev.JUMP, u.id, u.hex, best)
				_occ[u.hex] = NO_UNIT
				u.hex = best
				_occ[best] = u.id
				break


## Gear (GearData.Effect) on one unit, from its placement. Only called for a unit that wears a piece.
func _gear_unit(u: CombatUnit, p: UnitPlacement) -> void:
	_gear_on = true
	u.gear = p.gear
	u.gear_effect = p.gear_effect
	u.gear_value = p.gear_value
	u.gear_ticks = p.gear_ticks
	match p.gear_effect:
		GearData.Effect.FIRST_HIT_STUN:
			u.snare_ticks = p.gear_ticks
		GearData.Effect.TAUNT_START:
			u.taunt_count = p.gear_value
			u.taunt_ticks = p.gear_ticks
		GearData.Effect.START_MANA:
			if u.max_mana > 0:
				u.mana = mini(u.max_mana, u.mana + FixedMath.apply_pm(u.max_mana, p.gear_value))
				u.gear_fired = 1
		GearData.Effect.UNTARGETABLE:
			u.hidden_until = p.gear_ticks
			u.gear_fired = 1


func _gear_fired(u: CombatUnit) -> void:
	u.gear_fired += 1
	if _record:
		_log(Ev.GEAR, u.id, u.gear_fired, 0)


## War horn: at the start, the wearer and every ally next to her get a share of their mana bar. Worked
## out once, from where everyone stands before the jumps.
func _gear_horns() -> void:
	for u: CombatUnit in units:
		if u.gear_effect != GearData.Effect.HORN_MANA:
			continue
		var got: int = 0
		for v: CombatUnit in units:
			if v.side != u.side or v.max_mana <= 0 or (v != u and Hex.distance(u.hex, v.hex) != 1):
				continue
			v.mana = mini(v.max_mana, v.mana + FixedMath.apply_pm(v.max_mana, u.gear_value))
			got += 1
		if got > 0:
			u.gear_fired = got - 1
			_gear_fired(u)


## Grapple: at the start, the wearer jumps next to the foe farthest back (for your units the lowest row,
## for enemies the highest), lowest id first, onto that foe's free hex with the lowest index. An
## Ambusher elite already jumped (_ambush_jumps), so the grapple does nothing more for him.
func _gear_jumps() -> void:
	for u: CombatUnit in units:
		if u.gear_effect != GearData.Effect.BACKLINE_JUMP:
			continue
		if u.side == CombatUnit.Team.ENEMY and u.target_rule == EnemyTypeData.TargetRule.BACKLINE_FIRST:
			continue
		var mine: bool = u.side == CombatUnit.Team.PLAYER
		var foes: Array[CombatUnit] = []
		for v: CombatUnit in units:
			if v.side != u.side:
				foes.append(v)
		foes.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool:
			var ra: int = FixedMath.floor_div(a.hex, Hex.COLS)
			var rb: int = FixedMath.floor_div(b.hex, Hex.COLS)
			if ra != rb:
				return ra < rb if mine else ra > rb
			return a.id < b.id)
		for v: CombatUnit in foes:
			var best: int = Hex.INVALID
			for n: int in Hex.neighbors(v.hex):
				if _occ[n] == NO_UNIT and (best == Hex.INVALID or n < best):
					best = n
			if best != Hex.INVALID:
				if _record:
					_log(Ev.JUMP, u.id, u.hex, best)
				_occ[u.hex] = NO_UNIT
				u.hex = best
				_occ[best] = u.id
				_gear_fired(u)
				break


## Brute's chain: at the start, the wearer's nearest foes (fewest hexes, then lowest id) have to go for her.
func _gear_taunts() -> void:
	for u: CombatUnit in units:
		if u.taunt_count <= 0:
			continue
		var foes: Array[CombatUnit] = []
		for v: CombatUnit in units:
			if v.side != u.side:
				foes.append(v)
		foes.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool:
			var da: int = Hex.distance(u.hex, a.hex)
			var db: int = Hex.distance(u.hex, b.hex)
			return da < db or (da == db and a.id < b.id))
		var n: int = mini(u.taunt_count, foes.size())
		for i: int in n:
			foes[i].taunt_by = u.id
			foes[i].taunt_until = u.taunt_ticks
		if n > 0:
			u.gear_fired = n - 1
			_gear_fired(u)


## Brute's maul: pushes the target one hex straight away from the attacker, onto the free hex with the
## lowest index that is one farther from the attacker. With no such hex it stays.
func _apply_pushes() -> void:
	for i: int in _push_tgt.size():
		var a: CombatUnit = units[_push_src[i]]
		var t: CombatUnit = units[_push_tgt[i]]
		if not t.alive:
			continue
		var d: int = Hex.distance(a.hex, t.hex)
		var best: int = Hex.INVALID
		for n: int in Hex.neighbors(t.hex):
			if _occ[n] == NO_UNIT and Hex.distance(a.hex, n) > d and (best == Hex.INVALID or n < best):
				best = n
		if best == Hex.INVALID:
			continue
		if _record:
			_log(Ev.MOVE, t.id, t.hex, best)
		_occ[t.hex] = NO_UNIT
		t.hex = best
		_occ[best] = t.id
		_gear_fired(a)


# ---------------------------------------------------------------- boss rules
# Only used when setup.boss_rule is set, so fights without a boss play exactly as before.

func _boss() -> CombatUnit:
	for u: CombatUnit in units:
		if u.side == CombatUnit.Team.ENEMY and u.data.id == setup.boss_rule:
			return u
	return null


## Brannoc: at the start he pushes your front row back one hex and stuns it for 1 s.
func _brannoc_charge() -> void:
	var b: CombatUnit = _boss()
	if b == null:
		return
	for u: CombatUnit in units:
		if u.side != CombatUnit.Team.PLAYER:
			continue
		var c: Vector2i = Hex.cell(u.hex)
		if c.y != Hex.PLAYER_FIRST_ROW:
			continue
		var back: int = Hex.index(Vector2i(c.x, c.y + 1))
		if _occ[back] == NO_UNIT:
			if _record:
				_log(Ev.MOVE, u.id, u.hex, back)
			_occ[u.hex] = NO_UNIT
			u.hex = back
			_occ[back] = u.id
		u.stun_ticks = maxi(u.stun_ticks, cfg.ticks_per_second)
		if _record:
			_log(Ev.STUN, u.id, cfg.ticks_per_second, 0)


## Vex: every 6 s she vanishes and comes back behind your lowest-health back-row unit.
func _vex_vanish() -> void:
	var v: CombatUnit = _boss()
	if v == null or not v.alive:
		return
	var target: CombatUnit = null
	for u: CombatUnit in units:
		if u.alive and u.side == CombatUnit.Team.PLAYER and FixedMath.floor_div(u.start_hex, Hex.COLS) >= Hex.BACK_ROW - 1:
			if target == null or u.hp * target.max_hp < target.hp * u.max_hp:
				target = u
	if target == null:
		return
	var best: int = Hex.INVALID
	for n: int in Hex.neighbors(target.hex):
		if _occ[n] == NO_UNIT and (best == Hex.INVALID or n > best):
			best = n
	if best == Hex.INVALID:
		return
	if _record:
		_log(Ev.JUMP, v.id, v.hex, best)
	_occ[v.hex] = NO_UNIT
	v.hex = best
	_occ[best] = v.id
	v.target_id = target.id


## Malgrave: at half health he calls two elite guards and gets a shield of 20% of his max health.
func _malgrave_half() -> void:
	var m: CombatUnit = _boss()
	if m == null or not m.alive or m.hp * 2 > m.max_hp:
		return
	_malgrave_called = true
	m.shield += m.max_hp / 5
	m.shield_until = tick + 10 * cfg.ticks_per_second
	if _record:
		_log(Ev.SHIELD, m.id, m.max_hp / 5, 0)
	if setup.boss_guard == null:
		return
	var placed: int = 0
	for n: int in Hex.neighbors(m.hex):
		if placed >= 2:
			break
		if _occ[n] != NO_UNIT:
			continue
		var p := UnitPlacement.new(setup.boss_guard, 2, n)
		p.rule_x = 2
		var g: CombatUnit = _make_unit(p, CombatUnit.Team.ENEMY)
		_add(g)
		placed += 1
		if _record:
			_log(Ev.JUMP, g.id, n, n)


# ---------------------------------------------------------------- main loop

func is_over() -> bool:
	return result.outcome != FightResult.Outcome.RUNNING


## Plays the whole fight and returns the result.
func run() -> FightResult:
	while not is_over():
		step()
	return result


## Plays one tick.
func step() -> void:
	if is_over():
		return
	tick += 1
	if _record:
		_log(Ev.TICK, tick, 0, 0)
	for i: int in Hex.COUNT:
		_blocked[i] = 1 if _occ[i] != NO_UNIT else 0
	_move_unit.clear()
	_move_to.clear()
	_hit_src.clear()
	_hit_tgt.clear()
	_hit_amt.clear()
	_hit_true.clear()
	_hit_ability.clear()
	_burn_tgt.clear()
	_burn_ps.clear()
	_burn_until.clear()
	_casts.clear()
	if _gear_on:
		_push_src.clear()
		_push_tgt.clear()
	if setup.boss_rule == &"vex" and posmod(tick, 6 * cfg.ticks_per_second) == 0:
		_vex_vanish()
	for u: CombatUnit in units:
		if u.alive:
			_decide(u)
	_apply_moves()
	_apply_casts()
	_apply_burns()
	if _gear_on:
		_apply_pushes()
	_apply_hits()
	_remove_dead()
	if setup.boss_rule == &"malgrave" and not _malgrave_called:
		_malgrave_half()
	_check_end()


func _decide(u: CombatUnit) -> void:
	if u.move_cd > 0:
		u.move_cd -= 1
	if u.stun_ticks > 0:
		u.stun_ticks -= 1
		return
	if u.attack_progress < cfg.attack_progress_full:
		u.attack_progress = mini(u.attack_progress + u.current_attack_speed(tick), cfg.attack_progress_full)

	var target: CombatUnit = _pick_target(u)
	if target == null:
		return
	u.target_id = target.id
	if Hex.distance(u.hex, target.hex) <= u.attack_range:
		if u.max_mana > 0 and u.mana >= u.max_mana:
			_cast(u, target)
		elif u.attack_progress >= cfg.attack_progress_full:
			_do_attack(u, target)
		return
	if u.move_cd > 0:
		return
	var next: int = _step_toward(u, target)
	if next != Hex.INVALID:
		_move_unit.append(u.id)
		_move_to.append(next)


# ---------------------------------------------------------------- targeting

## Who a unit goes for: its taunter, else (Ambushers) the nearest ranged unit in range,
## else the nearest foe. Ties: lowest id (units are checked in id order).
func _pick_target(u: CombatUnit) -> CombatUnit:
	if u.taunt_by >= 0 and u.taunt_until > tick:
		var t: CombatUnit = units[u.taunt_by]
		if t.alive:
			return t
	if u.gear_effect == GearData.Effect.MOST_MANA_TARGET:
		var m: CombatUnit = _most_mana_foe(u)
		if m != null:
			return m
	if u.target_rule == EnemyTypeData.TargetRule.BACKLINE_FIRST:
		var r: CombatUnit = _nearest_foe(u, u.attack_range, true)
		if r != null:
			return r
	return _nearest_foe(u, 1 << 20, false)


func _nearest_foe(u: CombatUnit, max_range: int, ranged_only: bool) -> CombatUnit:
	var best: CombatUnit = null
	var best_d: int = 1 << 30
	for v: CombatUnit in units:
		if not v.alive or v.side == u.side or (ranged_only and not v.is_ranged) or v.hidden_until > tick:
			continue
		var d: int = Hex.distance(u.hex, v.hex)
		if d <= max_range and d < best_d:
			best = v
			best_d = d
	return best


## Seeing stone: she keeps the target she picked while it stands; a new pick is the foe with the most
## mana (ties: nearest, then lowest id). Foes under a dark cloak can't be picked.
func _most_mana_foe(u: CombatUnit) -> CombatUnit:
	if u.target_id >= 0:
		var cur: CombatUnit = units[u.target_id]
		if cur.alive and cur.side != u.side and cur.hidden_until <= tick:
			return cur
	var best: CombatUnit = null
	var best_d: int = 0
	for v: CombatUnit in units:
		if not v.alive or v.side == u.side or v.hidden_until > tick:
			continue
		var d: int = Hex.distance(u.hex, v.hex)
		if best == null or v.mana > best.mana or (v.mana == best.mana and d < best_d):
			best = v
			best_d = d
	if best != null:
		_gear_fired(u)
	return best


# ---------------------------------------------------------------- moving

## The one move rule: BFS over free hexes to the closest free hex next to the target, take its first step.
## With no path: go for the nearest foe you can reach (fewest steps; ties lowest id). Otherwise wait.
func _step_toward(u: CombatUnit, target: CombatUnit) -> int:
	_bfs.search_from(u.hex, _blocked)
	var goal: int = _closest_free_next_to(u, target)
	if goal == Hex.INVALID:
		var best_d: int = 1 << 30
		for v: CombatUnit in units:
			if not v.alive or v.side == u.side or v == target:
				continue
			var g: int = _closest_free_next_to(u, v)
			if g != Hex.INVALID and _bfs.dist[g] < best_d:
				best_d = _bfs.dist[g]
				goal = g
	if goal == Hex.INVALID or goal == u.hex:
		return Hex.INVALID
	return _bfs.first_step_to(goal)


func _closest_free_next_to(u: CombatUnit, target: CombatUnit) -> int:
	var best: int = Hex.INVALID
	var best_d: int = 1 << 30
	for n: int in Hex.neighbors(target.hex):
		if n != u.hex and _blocked[n] != 0:
			continue
		var d: int = _bfs.dist[n]
		if d >= 0 and d < best_d:
			best = n
			best_d = d
	return best


func _apply_moves() -> void:
	# A hex can be entered only if it was free at the start of the tick; lower id wins a tie.
	for i: int in _move_unit.size():
		var to: int = _move_to[i]
		if _occ[to] == NO_UNIT and _claimed[to] == NO_UNIT:
			_claimed[to] = _move_unit[i]
	for i: int in _move_unit.size():
		var u: CombatUnit = units[_move_unit[i]]
		var to: int = _move_to[i]
		if _claimed[to] != u.id:
			continue
		_claimed[to] = NO_UNIT
		_occ[u.hex] = NO_UNIT
		if _record:
			_log(Ev.MOVE, u.id, u.hex, to)
		u.hex = to
		_occ[to] = u.id
		u.move_cd = u.move_ticks


# ---------------------------------------------------------------- attacks and abilities

func _damage_now(base: int) -> int:
	if tick >= cfg.overtime_tick - setup.final_rush_sooner_ticks:
		return FixedMath.apply_pm(base, cfg.overtime_damage_pm)
	return base


func _do_attack(u: CombatUnit, t: CombatUnit) -> void:
	u.attack_progress -= cfg.attack_progress_full
	if _record:
		_log(Ev.ATTACK, u.id, t.id, 0)
	var dmg: int = u.current_attack(tick)
	if u.crit_pm > 0 and rng.bounded(1000) < u.crit_pm:
		dmg = FixedMath.apply_pm(dmg, cfg.crit_damage_pm)
	_hit(u.id, t.id, _damage_now(dmg), false)
	if u.burn_on_hit_pm > 0:
		_burn_tgt.append(t.id)
		_burn_ps.append(FixedMath.apply_pm(dmg, u.burn_on_hit_pm))
		_burn_until.append(tick + u.burn_ticks)
	if u.gear_effect != GearData.Effect.NONE:
		_gear_hit(u, t)
	u.mana = mini(u.mana + cfg.mana_per_attack, maxi(u.max_mana, 0))
	if u.stacks < u.max_stacks:
		u.stacks += 1


## Gear on a plain attack: the hooked axe's first-hit stun (lands with the casts) and the maul's push
## on every third hit (lands after the moves and casts).
func _gear_hit(u: CombatUnit, t: CombatUnit) -> void:
	if u.snare_ticks > 0:
		var fx := EffectData.new()
		fx.kind = EffectData.Kind.STUN
		fx.duration_ticks = u.snare_ticks
		_casts.append([u.id, PackedInt32Array([t.id]), fx])
		u.snare_ticks = 0
		_gear_fired(u)
	elif u.gear_effect == GearData.Effect.KNOCKBACK and u.gear_value > 0:
		u.gear_hits += 1
		if u.gear_hits % u.gear_value == 0:
			_push_src.append(u.id)
			_push_tgt.append(t.id)


func _hit(src: int, tgt: int, amount: int, true_damage: bool, from_ability: bool = false) -> void:
	_hit_src.append(src)
	_hit_tgt.append(tgt)
	_hit_amt.append(amount)
	_hit_true.append(1 if true_damage else 0)
	_hit_ability.append(1 if from_ability else 0)


func _cast(u: CombatUnit, current: CombatUnit) -> void:
	u.mana = 0
	var ab: AbilityData = u.data.ability
	var first: CombatUnit = current
	match ab.target:
		AbilityData.Target.SELF:
			first = u
		AbilityData.Target.LOWEST_HEALTH_ALLY:
			first = _lowest_health_ally(u)
		AbilityData.Target.FARTHEST_ENEMY_IN_RANGE:
			first = _farthest_foe_in_range(u, current)
	if _record:
		_log(Ev.CAST, u.id, first.id, 0)
	var targets := PackedInt32Array([first.id])
	for e: EffectData in ab.effects:
		if e.kind == EffectData.Kind.AREA:
			targets = _area(u, first, e.radius, ab.target == AbilityData.Target.SELF)
			continue
		_casts.append([u.id, targets, e])


func _lowest_health_ally(u: CombatUnit) -> CombatUnit:
	var best: CombatUnit = u
	for v: CombatUnit in units:
		if v.alive and v.side == u.side:
			# Lowest health share; compare a/b < c/d as a*d < c*b (no division).
			if v.hp * best.max_hp < best.hp * v.max_hp:
				best = v
	return best


func _farthest_foe_in_range(u: CombatUnit, fallback: CombatUnit) -> CombatUnit:
	var best: CombatUnit = fallback
	var best_d: int = Hex.distance(u.hex, fallback.hex)
	for v: CombatUnit in units:
		if v.alive and v.side != u.side and v.hidden_until <= tick:
			var d: int = Hex.distance(u.hex, v.hex)
			if d <= u.attack_range and d > best_d:
				best = v
				best_d = d
	return best


## Everyone on the first target's team within `radius` of it. If the first target is the caster
## itself (a SELF ability), the area hits the caster's foes around the caster instead.
func _area(caster: CombatUnit, center: CombatUnit, radius: int, self_cast: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	var team: CombatUnit.Team = center.side
	if self_cast:
		team = CombatUnit.Team.ENEMY if caster.side == CombatUnit.Team.PLAYER else CombatUnit.Team.PLAYER
	for v: CombatUnit in units:
		if v.alive and v.side == team and Hex.distance(center.hex, v.hex) <= radius:
			out.append(v.id)
	return out


func _apply_casts() -> void:
	for i: int in _burn_tgt.size():
		var bt: CombatUnit = units[_burn_tgt[i]]
		if bt.alive:
			bt.burn_per_second = maxi(bt.burn_per_second, _burn_ps[i])
			bt.burn_until = maxi(bt.burn_until, _burn_until[i])
	for c: Array in _casts:
		var caster: CombatUnit = units[c[0]]
		var targets: PackedInt32Array = c[1]
		var e: EffectData = c[2]
		var value: int = FixedMath.apply_pm(e.value, caster.ability_pm)
		for tid: int in targets:
			var t: CombatUnit = units[tid]
			if not t.alive:
				continue
			match e.kind:
				EffectData.Kind.DAMAGE:
					_hit(caster.id, tid, _damage_now(value), false, true)
				EffectData.Kind.HEAL:
					var before: int = t.hp
					t.hp = mini(t.max_hp, t.hp + FixedMath.apply_pm(value, caster.heal_pm))
					caster.healing_done += t.hp - before
					if _record:
						_log(Ev.HEAL, tid, t.hp - before, 0)
				EffectData.Kind.SHIELD:
					value = FixedMath.apply_pm(value, caster.heal_pm)
					t.shield += value
					t.shield_until = tick + e.duration_ticks
					if _record:
						_log(Ev.SHIELD, tid, value, 0)
				EffectData.Kind.STUN:
					t.stun_ticks = maxi(t.stun_ticks, e.duration_ticks)
					if _record:
						_log(Ev.STUN, tid, e.duration_ticks, 0)
				EffectData.Kind.TAUNT:
					if t.side != caster.side:
						t.taunt_by = caster.id
						t.taunt_until = tick + e.duration_ticks
				EffectData.Kind.BUFF, EffectData.Kind.DEBUFF:
					var sgn: int = 1 if e.kind == EffectData.Kind.BUFF else -1
					t.mod_stat.append(e.stat)
					t.mod_pm.append(sgn * e.value)
					t.mod_until.append(tick + e.duration_ticks)
				EffectData.Kind.BURN:
					t.burn_per_second = maxi(t.burn_per_second, value)
					t.burn_until = maxi(t.burn_until, tick + e.duration_ticks)
				EffectData.Kind.DASH:
					_dash_next_to(caster, t)
				EffectData.Kind.PROJECTILE, EffectData.Kind.AREA:
					pass
				EffectData.Kind.SUMMON:
					push_error("SUMMON is not built yet (no unit may use it)")


func _dash_next_to(u: CombatUnit, t: CombatUnit) -> void:
	for n: int in Hex.neighbors(t.hex):
		if _occ[n] == NO_UNIT:
			_occ[u.hex] = NO_UNIT
			if _record:
				_log(Ev.MOVE, u.id, u.hex, n)
			u.hex = n
			_occ[n] = u.id
			return


func _apply_burns() -> void:
	if posmod(tick, cfg.ticks_per_second) != 0:
		return
	for u: CombatUnit in units:
		if u.alive and u.burn_until >= tick and u.burn_per_second > 0:
			var ps: int = u.burn_per_second if setup.burn_pm == 1000 else FixedMath.apply_pm(u.burn_per_second, setup.burn_pm)
			_hit(-1, u.id, _damage_now(ps), true)


func _apply_hits() -> void:
	for i: int in _hit_tgt.size():
		var t: CombatUnit = units[_hit_tgt[i]]
		if not t.alive:
			continue
		var dmg: int = _hit_amt[i]
		# Elven dodge: plain attacks only (not abilities, not burns).
		if t.dodge_pm > 0 and _hit_ability[i] == 0 and _hit_true[i] == 0 and _hit_src[i] >= 0 and rng.bounded(1000) < t.dodge_pm:
			continue
		if _hit_true[i] == 0:
			dmg = FixedMath.floor_div(dmg * 100, 100 + t.current_armor(tick))
		if _hit_ability[i] != 0 and t.ability_taken_pm != 1000:
			dmg = FixedMath.apply_pm(dmg, t.ability_taken_pm)
		if t.shield > 0:
			if t.shield_until < tick:
				t.shield = 0
			else:
				var soak: int = mini(t.shield, dmg)
				t.shield -= soak
				dmg -= soak
		t.hp -= dmg
		if dmg > 0:
			t.damage_taken += dmg
			t.last_hit_by = _hit_src[i]
		if _record:
			_log(Ev.DAMAGE, t.id, dmg, _hit_src[i])
		if _hit_src[i] >= 0:
			units[_hit_src[i]].damage_dealt += dmg
			if units[_hit_src[i]].side == CombatUnit.Team.PLAYER:
				result.player_damage += dmg
			else:
				result.enemy_damage += dmg
		if t.max_mana > 0 and tick - t.last_mana_hit_tick >= cfg.mana_when_hit_cooldown_ticks:
			t.mana = mini(t.mana + cfg.mana_when_hit, t.max_mana)
			t.last_mana_hit_tick = tick


func _remove_dead() -> void:
	for u: CombatUnit in units:
		if u.alive and u.hp <= 0 and setup.revive_first_pm > 0 and not _revived and u.side == CombatUnit.Team.PLAYER:
			_revived = true
			u.hp = maxi(1, FixedMath.apply_pm(u.max_hp, setup.revive_first_pm))
			if _record:
				_log(Ev.HEAL, u.id, u.hp, -1)
			continue
		if u.alive and u.hp <= 0:
			u.hp = 0
			u.alive = false
			_occ[u.hex] = NO_UNIT
			if u.side == CombatUnit.Team.PLAYER:
				result.units_lost += 1
				if result.first_fall_tick < 0:
					result.first_fall_tick = tick
					result.first_fall_unit = u.data.id
					result.first_fall_back = u.start_hex != Hex.INVALID and FixedMath.floor_div(u.start_hex, Hex.COLS) >= Hex.BACK_ROW - 1
			if _record:
				_log(Ev.DEATH, u.id, u.hex, 0)


# ---------------------------------------------------------------- end of fight

## Checked at the end of each tick, in this order: all enemies dead -> win (even if your
## team died on the same tick); none of your units left -> loss; out of time -> loss.
func _check_end() -> void:
	var enemies_left: int = 0
	var threat: int = 0
	var units_left: int = 0
	for u: CombatUnit in units:
		if not u.alive:
			continue
		if u.side == CombatUnit.Team.ENEMY:
			enemies_left += 1
			threat += u.threat
		else:
			units_left += 1
	var outcome: FightResult.Outcome = FightResult.Outcome.RUNNING
	if enemies_left == 0:
		outcome = FightResult.Outcome.WIN
	elif units_left == 0:
		outcome = FightResult.Outcome.LOSS_WIPED
	elif tick >= _max_ticks:
		outcome = FightResult.Outcome.LOSS_TIME
	if outcome == FightResult.Outcome.RUNNING:
		return
	result.outcome = outcome
	result.ticks = tick
	for u: CombatUnit in units:
		if u.side != CombatUnit.Team.PLAYER:
			continue
		if u.start_hex != Hex.INVALID and FixedMath.floor_div(u.start_hex, Hex.COLS) == Hex.BACK_ROW and u.damage_taken > 0:
			result.back_row_hit = true
	var best_p: CombatUnit = null
	var best_e: CombatUnit = null
	for u: CombatUnit in units:
		if u.side == CombatUnit.Team.PLAYER:
			if best_p == null or u.damage_dealt > best_p.damage_dealt:
				best_p = u
		elif best_e == null or u.damage_dealt > best_e.damage_dealt:
			best_e = u
	if best_p != null and result.player_damage > 0:
		result.top_player_unit = best_p.data.id
		result.top_player_pm = FixedMath.floor_div(best_p.damage_dealt * 1000, result.player_damage)
	if best_e != null and result.enemy_damage > 0:
		result.top_enemy_name = best_e.data.short_name
		result.top_enemy_pm = FixedMath.floor_div(best_e.damage_dealt * 1000, result.enemy_damage)
	result.enemies_alive = enemies_left
	result.units_alive = units_left
	result.threat_alive = threat
	result.event_hash = DetHash.hash_packed(events, DetHash.hash_ints([outcome, tick, threat, units_left]))


func _log(type: int, a: int, b: int, value: int) -> void:
	events.append(tick)
	events.append(type)
	events.append(a)
	events.append(b)
	events.append(value)
