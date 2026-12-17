## Everything CombatSim needs to play one fight. Nothing else goes in: same setup + same seed = same fight.
class_name FightSetup
extends RefCounted

var config: EconomyConfig
var night: int = 1
var fight: int = 1
var is_boss: bool = false
## Boss signature rules in play (UnitData.BossRule); Level 4 adds a second one to Lord Malgrave.
var boss_rules: PackedInt32Array = PackedInt32Array()
var rng_seed: int = 0
var enemy_type: EnemyTypeData
var player: Array[UnitPlacement] = []
var enemies: Array[UnitPlacement] = []
## +trait count from things that are not units (Night Effect, Midnight Bonus), already cut to the buff limit.
var trait_bonus: Dictionary[StringName, int] = {}
## Extra enemy health per mille (difficulty level 3: +100).
var enemy_health_pm: int = 0
## Keep the event log (needed for the board view and replay hashes; off for bulk sims).
var record_events: bool = false
