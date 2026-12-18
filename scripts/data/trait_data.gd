## A trait (class or origin). GDD §4: 8 traits; M1 uses Knight, Archer and Royal Guard.
## Tier i turns on when the board has at least tiers[i] different units with this trait.
class_name TraitData
extends Resource

enum Type { CLASS, ORIGIN }
## Extra rules that are not a plain stat bonus.
enum Special {
	NONE,
	ATTACK_SPEED_STACKS,        ## Archer: each attack gives +special_values[tier] per mille attack speed, max `max_stacks`.
	NEXT_TO_ALLY_DAMAGE_CUT,    ## (M1 Royal Guard) next to another unit with this trait, take special_values[tier] per mille less damage.
	BURN_ON_HIT,                ## Order of the Flame: attacks burn the target for special_values[tier] per mille of attack each second, for burn_ticks.
	TEAM_SHIELD_AT_START,       ## Cleric: at fight start every unit on your team gets a shield of special_values[tier], for shield_ticks.
	DODGE_CHANCE,               ## Elven: special_values[tier] per mille chance to dodge an attack (no damage). Abilities can't be dodged.
	CRIT_CHANCE,                ## Rogue: special_values[tier] per mille chance that an attack crits (+50% damage).
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var type: Type = Type.CLASS
@export_multiline var text: String = ""
## Night Effects buff/nerf this (GDD §4 trait table).
@export var main_stat: Stat.Kind = Stat.Kind.NONE
@export var tiers: PackedInt32Array = PackedInt32Array()
## Bonus for units with this trait, one value per tier. Armor is flat; every other stat is per mille.
@export var bonus_stat: Stat.Kind = Stat.Kind.NONE
@export var bonus_values: PackedInt32Array = PackedInt32Array()
@export var special: Special = Special.NONE
@export var special_values: PackedInt32Array = PackedInt32Array()
@export var max_stacks: int = 0
## BURN_ON_HIT: how long the burn lasts. TEAM_SHIELD_AT_START: how long the shield lasts.
@export var effect_ticks: int = 0
## Placeholder look until the art pass.
@export var color: Color = Color.WHITE


## Highest tier reached with `count` different units (-1 = not active).
func tier_for(count: int) -> int:
	var t: int = -1
	for i: int in tiers.size():
		if count >= tiers[i]:
			t = i
	return t


## What each step does, in plain words (the trait panel, fix list R3-TRAIT-2): "2 · +20 armor".
## `tps` = fight ticks per second. Armor is flat; every other bonus is per mille (shown as %).
func step_lines(tps: int = 20) -> PackedStringArray:
	var out := PackedStringArray()
	var who: String = "%ss" % display_name if type == Type.CLASS else "%s units" % display_name
	for i: int in tiers.size():
		var parts := PackedStringArray()
		if bonus_stat != Stat.Kind.NONE and i < bonus_values.size():
			var v: int = bonus_values[i]
			var amount: String = "+%d" % v if bonus_stat == Stat.Kind.ARMOR else "+%d%%" % (v / 10)
			parts.append("%s %s for %s" % [amount, Stat.name_of(bonus_stat), who])
		var sv: int = special_values[i] if i < special_values.size() else 0
		var secs: int = effect_ticks / maxi(tps, 1)
		match special:
			Special.ATTACK_SPEED_STACKS:
				parts.append("each hit +%d%% attack speed (max %d hits)" % [sv / 10, max_stacks])
			Special.BURN_ON_HIT:
				parts.append("hits burn for %d%% of attack each second, %d s" % [sv / 10, secs])
			Special.TEAM_SHIELD_AT_START:
				parts.append("fight start: every unit gets a %d shield for %d s" % [sv, secs])
			Special.DODGE_CHANCE:
				parts.append("%d%% chance to dodge a hit" % (sv / 10))
			Special.CRIT_CHANCE:
				parts.append("%d%% chance to crit (+50%% damage)" % (sv / 10))
			Special.NEXT_TO_ALLY_DAMAGE_CUT:
				parts.append("%d%% less damage next to another %s" % [sv / 10, display_name])
		out.append("%d · %s" % [tiers[i], ", ".join(parts)])
	return out
