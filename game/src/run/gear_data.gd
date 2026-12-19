## One piece of castle gear (GDD section 5, "Castle gear"): won from an elite fight, worn by one unit.
## Every piece is built from the few shared hooks below. They only add to a UnitPlacement, so a fight
## without gear plays exactly as before.
class_name GearData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## One plain line: what it does (the unit sheet and the gear pick).
@export var text: String = ""
## The picture on its badge (GearBadge).
@export var charge: StringName = &""
@export var color: Color = Color("8a5a2b")

@export_group("Stats")
## Per mille, added to UnitPlacement.bonus_pm.
@export var health_pm: int = 0
@export var attack_speed_pm: int = 0
@export var armor_flat: int = 0
@export var range_bonus: int = 0
@export var start_mana: int = 0

@export_group("Fight")
## Attacks burn the target: this much of the hit per second (per mille), for burn_ticks.
@export var burn_on_hit_pm: int = 0
@export var burn_ticks: int = 0
## At the start, this many nearest enemies go for the wearer for taunt_ticks.
@export var taunt_count: int = 0
@export var taunt_ticks: int = 0
## Once a fight: the first ally below half health heals this much of its max health (per mille).
@export var heal_once_pm: int = 0
## The first enemy the wearer attacks is stunned for this long.
@export var snare_ticks: int = 0


## Puts this piece on one of your units before a fight.
func apply(p: UnitPlacement) -> void:
	p.gear = id
	if health_pm != 0:
		p.add_bonus(Stat.Kind.HEALTH, health_pm)
	if attack_speed_pm != 0:
		p.add_bonus(Stat.Kind.ATTACK_SPEED, attack_speed_pm)
	p.armor_flat += armor_flat
	p.range_bonus += range_bonus
	p.start_mana += start_mana
	p.burn_hit_pm = maxi(p.burn_hit_pm, burn_on_hit_pm)
	p.burn_hit_ticks = maxi(p.burn_hit_ticks, burn_ticks)
	p.taunt_count = maxi(p.taunt_count, taunt_count)
	p.taunt_ticks = maxi(p.taunt_ticks, taunt_ticks)
	p.heal_once_pm = maxi(p.heal_once_pm, heal_once_pm)
	p.snare_ticks = maxi(p.snare_ticks, snare_ticks)
