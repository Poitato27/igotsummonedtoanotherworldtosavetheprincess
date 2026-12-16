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
