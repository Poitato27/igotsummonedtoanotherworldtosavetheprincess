## One piece of gear (GDD section 5, "Gear"): kit an elite wears and you take when you beat him. It gives
## its wearer one new thing to do in a fight (Effect). A piece only adds to a UnitPlacement, so a fight
## without gear plays exactly as before.
class_name GearData
extends Resource

## What the piece does in the fight (CombatSim reads it from the placement).
enum Effect {
	NONE,
	FIRST_HIT_STUN,     ## her first hit each fight stuns the target for `ticks`
	HORN_MANA,          ## at the start, she and the allies next to her get `value` per mille of their mana bar
	TAUNT_START,        ## at the start, the `value` enemies nearest her have to attack her for `ticks`
	KNOCKBACK,          ## every `value`-th hit knocks the target back one hex
	START_MANA,         ## she starts with `value` per mille of her mana bar more
	MOST_MANA_TARGET,   ## when she picks a target, she goes for the enemy with the most mana
	BACKLINE_JUMP,      ## at the start, she jumps next to the enemy back row
	UNTARGETABLE,       ## enemies can't pick her as a target for the first `ticks`
}

@export var id: StringName = &""
@export var display_name: String = ""
## The rule, in one plain sentence (the unit sheet).
@export var text: String = ""
## The enemy type that wears it (EnemyTypeData.id): elites of that type carry it.
@export var enemy_type: StringName = &""
@export var effect: Effect = Effect.NONE
@export var value: int = 0
@export var ticks: int = 0
## Roles it suits (UnitData.Role): the rings in "Who gets it?" and the bots' placement.
@export var suits: PackedInt32Array = PackedInt32Array()
## What changes on a unit that puts it on: "First hit: no stun → 1.5 s stun".
@export var change_text: String = ""
## The battle tally's gear line when it worked once, and with %d when it worked more often:
## "pulled 1 enemy for 4 s", "pulled %d enemies for 4 s".
@export var tally_one: String = ""
@export var tally_text: String = ""
## The picture on its badge (GearBadge).
@export var charge: StringName = &""
@export var color: Color = Color("8a5a2b")


## Puts this piece on a placement before a fight (yours or the elite's).
func apply(p: UnitPlacement) -> void:
	p.gear = id
	p.gear_effect = effect
	p.gear_value = value
	p.gear_ticks = ticks


func suits_role(r: UnitData.Role) -> bool:
	return suits.has(int(r))


## The tally line for a fight where it worked `n` times ("" when it never did).
func tally_line(n: int) -> String:
	if n <= 0:
		return ""
	var t: String = tally_one if n == 1 or tally_text == "" else tally_text.replace("%d", str(n))
	return "%s: %s" % [display_name, t] if t != "" else ""
