## Castle health: your life total for the run (GDD §3). Losing a fight costs castle health, TFT-style:
## the more enemies still standing, the more it costs. The castle itself is not on the fight board.
class_name CastleState
extends RefCounted

var cfg: EconomyConfig
var castle_health: int = 40
## Old Bell: a lost fight costs this much less (min 1).
var damage_less: int = 0


func _init(p_cfg: EconomyConfig) -> void:
	cfg = p_cfg
	castle_health = cfg.castle_health


## Castle damage for a lost fight: N + threat of enemies still alive, min 1. Big fight: 2N + threat.
## (Threat: normal enemy 1, elite 2, boss 4.)
static func loss_damage(night: int, threat_alive: int, big_fight: bool) -> int:
	return maxi(1, (2 * night if big_fight else night) + threat_alive)


## After a fight. Returns the castle damage taken.
func after_fight(r: FightResult, night: int, big_fight: bool) -> int:
	if r.won():
		return 0
	var dmg: int = maxi(1, loss_damage(night, r.threat_alive, big_fight) - damage_less)
	castle_health = maxi(0, castle_health - dmg)
	return dmg


func is_fallen() -> bool:
	return castle_health <= 0
