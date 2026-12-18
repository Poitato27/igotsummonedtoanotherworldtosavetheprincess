## A trait (GDD section 5, "Traits"). Tier i turns on when the board has at least tiers[i] different
## units with this trait (copies don't count twice).
class_name TraitData
extends Resource

## Extra rules that are not a plain stat bonus.
enum Special {
	NONE,
	ATTACK_SPEED_STACKS,        ## Archer: each attack gives +special_values[tier] per mille attack speed, max `max_stacks`.
	BURN_ON_HIT,                ## Order of the Flame: attacks burn for special_values[tier] per mille of attack each second, for effect_ticks.
	TEAM_SHIELD_AT_START,       ## Cleric: at fight start every unit on your team gets a shield of special_values[tier], for effect_ticks.
	DODGE_CHANCE,               ## Elven: special_values[tier] per mille chance to dodge an attack. Abilities and burns can't be dodged.
	CRIT_CHANCE,                ## Rogue (1.0): special_values[tier] per mille chance that an attack crits.
}

@export var id: StringName = &""
@export var display_name: String = ""
## The line shown in the traits scroll, in plain words.
@export_multiline var text: String = ""
@export var tiers: PackedInt32Array = PackedInt32Array()
## Bonus for units with this trait, one value per tier. Armor is flat; every other stat is per mille.
@export var bonus_stat: Stat.Kind = Stat.Kind.NONE
@export var bonus_values: PackedInt32Array = PackedInt32Array()
@export var special: Special = Special.NONE
@export var special_values: PackedInt32Array = PackedInt32Array()
@export var max_stacks: int = 0
## BURN_ON_HIT: how long the burn lasts. TEAM_SHIELD_AT_START: how long the shield lasts.
@export var effect_ticks: int = 0
## The trait's one flat color (GDD section 9).
@export var color: Color = Color.WHITE


## Highest tier reached with `count` different units (-1 = not on).
func tier_for(count: int) -> int:
	var t: int = -1
	for i: int in tiers.size():
		if count >= tiers[i]:
			t = i
	return t
