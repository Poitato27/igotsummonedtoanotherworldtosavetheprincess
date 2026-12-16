## Runs one night of the M1 prototype: fight 1..F with generated waves and castle health. No gold, shop odds or Midnight Bonus yet (M2a).
## Big fights (elite / boss) come in M4, so M1 plays the night's normal fights only.
class_name NightRunner
extends RefCounted

var content: ContentSet
var cfg: EconomyConfig
var run_seed: int = 1
var night: int = 1
var fight: int = 1
var enemy_type: EnemyTypeData
var castle: CastleState
var waves: Array = []   # Array of Array[UnitPlacement], index fight-1
var last_result: FightResult
var last_castle_damage: int = 0
var log_lines: PackedStringArray = PackedStringArray()


func _init(p_content: ContentSet, p_night: int, p_seed: int, p_enemy_type: EnemyTypeData) -> void:
	content = p_content
	cfg = content.config
	night = p_night
	run_seed = p_seed
	enemy_type = p_enemy_type
	castle = CastleState.new(cfg)
	# Waves are made at the start of the night, so the preview always matches the fight.
	for f: int in range(1, normal_fights() + 1):
		waves.append(WaveGenerator.generate(content, night, f, run_seed))


## Fights in M1: the night's fights minus the big fight (M4).
func normal_fights() -> int:
	return cfg.fights_in_night(night) - 1


func level() -> int:
	return cfg.planned_level(night, fight)


func wave() -> Array[UnitPlacement]:
	var w: Array[UnitPlacement] = []
	w.assign(waves[fight - 1])
	return w


func is_last_fight() -> bool:
	return fight >= normal_fights()


func is_night_over() -> bool:
	return fight > normal_fights() or castle.is_fallen()


## "Lose = -X castle health" if every enemy lives (shown in prep).
func stake() -> int:
	var threat: int = 0
	for p: UnitPlacement in wave():
		threat += p.data.threat
	return CastleState.loss_damage(night, threat, false)


func make_setup(player: Array[UnitPlacement], record_events: bool) -> FightSetup:
	var s := FightSetup.new()
	s.config = cfg
	s.night = night
	s.fight = fight
	s.rng_seed = RngStreams.stream_seed(run_seed, RngStreams.Stream.COMBAT, night, fight)
	s.enemy_type = enemy_type
	s.player = player
	s.enemies = wave()
	s.record_events = record_events
	return s


func finish_fight(r: FightResult) -> void:
	last_result = r
	last_castle_damage = castle.after_fight(r, night, false)
	log_lines.append("Fight %d: %s in %.1fs, castle -%d" % [fight, FightResult.Outcome.keys()[r.outcome], r.seconds(cfg.ticks_per_second), last_castle_damage])
	fight += 1
