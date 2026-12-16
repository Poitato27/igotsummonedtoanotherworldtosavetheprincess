## Stat names shared by traits, effects and night effects.
class_name Stat
extends RefCounted

enum Kind { NONE, HEALTH, ATTACK, ATTACK_SPEED, ARMOR, ABILITY_POWER, HEALING, CRIT, DODGE, BURN }


## Plain words for a stat (UI text).
static func name_of(k: Kind) -> String:
	return ["", "health", "attack", "attack speed", "armor", "ability power", "healing", "crit", "dodge", "burn"][clampi(int(k), 0, 9)]
