## Everything CombatSim needs to play one fight. Nothing else goes in: same setup + same seed = same fight.
class_name FightSetup
extends RefCounted

var config: FightConfig
var is_boss: bool = false
var rng_seed: int = 0
## Tonight's enemy type, or null.
var enemy_type: EnemyTypeData
var player: Array[UnitPlacement] = []
var enemies: Array[UnitPlacement] = []
## +trait count from things that are not units (the Armory's Banner).
var trait_bonus: Dictionary[StringName, int] = {}
## Extra enemy health per mille (difficulty levels, Story mode).
var enemy_health_pm: int = 0
## Keep the event log (needed for the board view and replay hashes; off for bulk sims).
var record_events: bool = false
## Night modifiers (all default to "no change", so fights without them play exactly as before).
## Range change for every ranged unit, both sides (Fog: -1). Never below 1.
var ranged_range_delta: int = 0
## Range change for your Archers (Clear sky: +1).
var archer_range_delta: int = 0
## Extra mana every ability costs (Frost: +10).
var mana_cost_delta: int = 0
## Burn damage per mille (Rain: 500).
var burn_pm: int = 1000
## Ticks per hex step per mille, every unit on both sides (Mud: 1400). 1000 = no change.
var move_ticks_pm: int = 1000
## How many ticks sooner the Final rush starts (Short night: 10 s = 200 ticks).
var final_rush_sooner_ticks: int = 0
## The "Second Wind" boon: your first unit to fall in this fight comes back with this much of its max health
## (per mille). 0 = off, and the fight plays exactly as before.
var revive_first_pm: int = 0
## Boss rule (GDD section 5, "Bosses"): &"brannoc", &"vex", &"malgrave", or empty for no boss rule.
var boss_rule: StringName = &""
## Malgrave's elite guards (called at half health).
var boss_guard: UnitData
