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
