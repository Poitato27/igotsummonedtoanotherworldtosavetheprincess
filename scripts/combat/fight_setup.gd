## Everything CombatSim needs to play one fight. Nothing else goes in: same setup + same seed = same fight.
class_name FightSetup
extends RefCounted

var config: EconomyConfig
var night: int = 1
var fight: int = 1
var is_boss: bool = false
var rng_seed: int = 0
var enemy_type: EnemyTypeData
var player: Array[UnitPlacement] = []
var enemies: Array[UnitPlacement] = []
## Keep the event log (needed for the board view and replay hashes; off for bulk sims).
var record_events: bool = false
