## One fighter inside CombatSim (yours or an enemy). Plain data, whole numbers only.
class_name CombatUnit
extends RefCounted

enum Team { PLAYER, ENEMY }

var id: int = 0
var side: Team = Team.PLAYER
var data: UnitData
var star: int = 1
var hex: int = Hex.INVALID
## Where the unit stood at fight start.
var start_hex: int = Hex.INVALID
var alive: bool = true

var hp: int = 0
var max_hp: int = 0
var attack: int = 0
var attack_speed: int = 0       # attacks per second x1000
var armor: int = 0
var attack_range: int = 1
var mana: int = 0
var max_mana: int = 0
var ability_pm: int = 1000
var threat: int = 0
var is_ranged: bool = false
var move_ticks: int = 10
var target_rule: EnemyTypeData.TargetRule = EnemyTypeData.TargetRule.NONE

# Timers and state
var attack_progress: int = 0
var move_cd: int = 0
var stun_ticks: int = 0
var shield: int = 0
var shield_until: int = 0
## Holy water: shield at fight start, per mille of max health.
var start_shield_pm: int = 0
var taunt_by: int = -1
var taunt_until: int = 0
var burn_per_second: int = 0
var burn_until: int = 0
var last_mana_hit_tick: int = -1000
var target_id: int = -1
## Who hit it last, and the damage it took and dealt (tally; not in the hash).
var last_hit_by: int = -1
var damage_taken: int = 0
var damage_dealt: int = 0
## Health this unit's spells gave back to its side (tally; not in the hash or the event log).
var healing_done: int = 0

# Trait extras
var stack_pm: int = 0
var max_stacks: int = 0
var stacks: int = 0
## Heals and shields this unit casts (per mille).
var heal_pm: int = 1000
## Order of the Flame: attacks burn the target (per mille of attack, per second) for burn_ticks.
var burn_on_hit_pm: int = 0
var burn_ticks: int = 0
## Enemy type rules: damage taken from abilities, and extra attack damage early in the fight.
var ability_taken_pm: int = 1000
## Elven dodge and Rogue crit chances, per mille (0 = none, then no random roll is made).
var dodge_pm: int = 0
var crit_pm: int = 0
var early_attack_pm: int = 1000
var early_until: int = 0
## Gear: which piece (for the board, the sheet and the tally), its effect (GearData.Effect) and numbers,
## the start taunt, the one stun on the first hit (0 once used), the hit count for the maul, the tick
## until which enemies can't pick her (the cloak), and how often the piece worked (the tally).
var gear: StringName = &""
var gear_effect: int = 0
var gear_value: int = 0
var gear_ticks: int = 0
var taunt_count: int = 0
var taunt_ticks: int = 0
var snare_ticks: int = 0
var gear_hits: int = 0
var hidden_until: int = 0
var gear_fired: int = 0

# Timed buffs and debuffs: parallel arrays
var mod_stat: PackedInt32Array = PackedInt32Array()
var mod_pm: PackedInt32Array = PackedInt32Array()
var mod_until: PackedInt32Array = PackedInt32Array()


func mod_total(stat: int, now: int) -> int:
	var total: int = 0
	for i: int in mod_stat.size():
		if mod_stat[i] == stat and mod_until[i] > now:
			total += mod_pm[i]
	return total


func current_attack(now: int) -> int:
	var a: int = attack
	if now <= early_until and early_attack_pm != 1000:
		a = FixedMath.apply_pm(a, early_attack_pm)
	if mod_stat.is_empty():
		return a
	return FixedMath.apply_pm(a, maxi(0, 1000 + mod_total(Stat.Kind.ATTACK, now)))


func current_attack_speed(now: int) -> int:
	var pm: int = 1000 + stacks * stack_pm
	if not mod_stat.is_empty():
		pm += mod_total(Stat.Kind.ATTACK_SPEED, now)
	if pm == 1000:
		return attack_speed
	return FixedMath.apply_pm(attack_speed, maxi(100, pm))


func current_armor(now: int) -> int:
	if mod_stat.is_empty():
		return armor
	return maxi(0, FixedMath.apply_pm(armor, maxi(0, 1000 + mod_total(Stat.Kind.ARMOR, now))))
