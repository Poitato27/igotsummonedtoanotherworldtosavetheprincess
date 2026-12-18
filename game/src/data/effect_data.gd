## One of the 12 shared effects (GDD section 5: every ability is built from these, and nothing else).
## An ability is a list of effects, run in order on a list of targets:
##   AREA      widens the targets to every unit on the target's side within `radius` of the first target.
##   PROJECTILE is a look only in the sim (the hit lands on the same tick).
##   DASH      moves the caster next to the first target, if a hex is free.
## `value` grows with stars (x1 / x1.5 / x2.25). Durations are in ticks (20 per second).
class_name EffectData
extends Resource

enum Kind { DAMAGE, HEAL, SHIELD, STUN, TAUNT, DASH, BUFF, DEBUFF, SUMMON, BURN, AREA, PROJECTILE }

@export var kind: Kind = Kind.DAMAGE
@export var value: int = 0
@export var duration_ticks: int = 0
@export var radius: int = 0
## For BUFF / DEBUFF: which stat, and value is per mille (150 = +15%).
@export var stat: Stat.Kind = Stat.Kind.NONE
