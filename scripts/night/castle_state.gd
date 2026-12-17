## Castle health: your life total for the run (GDD §3). Losing a fight costs castle health, TFT-style:
## the more enemies still standing, the more it costs. The castle itself is not on the fight board.
class_name CastleState
extends RefCounted

var cfg: EconomyConfig
var castle_health: int = 40
## Old Bell: a lost fight costs this much less (min 1).
var damage_less: int = 0


## Castle states by % of max (GDD §3): Strong 75%+, Damaged, Breached 37% or less.
enum State { STRONG, DAMAGED, BREACHED }
const STATE_NAMES: Array[String] = ["Strong", "Damaged", "Breached"]


## % = health x 100 / max, rounded down, so Assist, Walls, Level 2 and Fortified all work.
static func state_of(health: int, max_health: int) -> State:
	var pct: int = FixedMath.floor_div(health * 100, maxi(1, max_health))
	if pct >= 75:
		return State.STRONG
	if pct <= 37:
		return State.BREACHED
	return State.DAMAGED


func _init(p_cfg: EconomyConfig) -> void:
	cfg = p_cfg
	castle_health = cfg.castle_health


## Castle damage for a lost fight: night base + threat of enemies still alive, min 1. Big fight: 2 x base +
## threat. Night base 1 / 2 / 3 / 4 (cfg.night_base, GDD §3, D106). Threat: normal enemy 1, elite 2, boss 4.
static func loss_damage(night: int, threat_alive: int, big_fight: bool, c: EconomyConfig = null) -> int:
	var base: int = c.night_base[clampi(night, 1, 4) - 1] if c != null else night
	return maxi(1, (2 * base if big_fight else base) + threat_alive)


## After a fight. Returns the castle damage taken.
func after_fight(r: FightResult, night: int, big_fight: bool) -> int:
	if r.won():
		return 0
	var dmg: int = maxi(1, loss_damage(night, r.threat_alive, big_fight, cfg) - damage_less)
	castle_health = maxi(0, castle_health - dmg)
	return dmg


func is_fallen() -> bool:
	return castle_health <= 0
