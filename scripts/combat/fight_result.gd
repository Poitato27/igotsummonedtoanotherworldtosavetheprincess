## What a fight left behind.
class_name FightResult
extends RefCounted

enum Outcome { RUNNING, WIN, LOSS_WIPED, LOSS_TIME }

var outcome: Outcome = Outcome.RUNNING
var ticks: int = 0
## Threat of enemies still alive (normal 1, elite 2, boss 4).
var threat_alive: int = 0
var enemies_alive: int = 0
var units_alive: int = 0
## Your partner was still standing at the end (her ask, GDD §7). Not in the event hash.
var partner_alive: bool = false
var event_hash: int = 0
## Damage done by each team (after armor), for sim reports.
var player_damage: int = 0
var enemy_damage: int = 0


func won() -> bool:
	return outcome == Outcome.WIN


## Fight length in seconds, for screens and logs only (the sim itself never uses floats).
func seconds(ticks_per_second: int = 20) -> float:  # lint:float
	return float(ticks) / float(ticks_per_second)  # lint:float
