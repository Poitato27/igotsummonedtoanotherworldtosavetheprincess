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
## Her signature ask's checks (GDD §7), counted for every fight. Not in the event hash.
var partner_casts: int = 0
var partner_kills: int = 0
## She dealt the killing blow to the last enemy that fell.
var partner_last_kill: bool = false
var partner_took_damage: bool = false
## Her health at the end, per mille of max (0 if she fell or there is no partner).
var partner_hp_pm: int = 0
## Your units that fell.
var units_lost: int = 0
## A unit that started in your back row took damage.
var back_row_hit: bool = false
## For the why line (GDD §4). Not in the event hash.
var first_fall_unit: StringName = &""
var first_fall_tick: int = -1
## The first of your units to fall started in your back line (rows 6-7).
var first_fall_back: bool = false
var top_player_unit: StringName = &""
var top_player_pm: int = 0
var top_enemy_name: String = ""
var top_enemy_pm: int = 0
var event_hash: int = 0
## Damage done by each team (after armor), for sim reports.
var player_damage: int = 0
var enemy_damage: int = 0


func won() -> bool:
	return outcome == Outcome.WIN


## Fight length in seconds, for screens and logs only (the sim itself never uses floats).
func seconds(ticks_per_second: int = 20) -> float:  # lint:float
	return float(ticks) / float(ticks_per_second)  # lint:float
