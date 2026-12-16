## Sim speed gate (GDD §8c, M1): the sim must run 10 fights per second per CPU core,
## and the full Night Effect grid must finish in 12 h or less on 8 cores.
##
## Run (one core, headless):
##   godot --headless --path . --script res://tests/sim/speed_gate.gd -- [fights=400]
## Prints fights/s, the grid estimate, and SPEED_GATE=PASS or FAIL (exit code 0 or 1).
extends SceneTree

const GRID_CELLS: int = 216            # (8 Night Effects + none) x 8 forced traits x 3 start setups
const PAIRS_PER_CELL: int = 2000
const RUNS_PER_PAIR: int = 2           # paired seeds: with and without the change
const FIGHTS_PER_NIGHT: float = 7.33   # nights 2, 3, 4 have 7, 7, 8 fights
const CORES: int = 8
const NEED_FIGHTS_PER_SECOND: float = 10.0
const NEED_GRID_HOURS: float = 12.0


func _init() -> void:
	var fights: int = 400
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("fights="):
			fights = int(a.trim_prefix("fights="))
	var content: ContentSet = load("res://data/m1_content.tres")
	var setups: Array[FightSetup] = SimBoards.make_setups(content, fights, 777)
	var start_us: int = Time.get_ticks_usec()
	var total_ticks: int = 0
	var wins: int = 0
	for s: FightSetup in setups:
		var r: FightResult = CombatSim.new(s).run()
		total_ticks += r.ticks
		if r.won():
			wins += 1
	var secs: float = float(Time.get_ticks_usec() - start_us) / 1000000.0
	var fps: float = float(fights) / secs
	var grid_fights: float = float(GRID_CELLS * PAIRS_PER_CELL * RUNS_PER_PAIR) * FIGHTS_PER_NIGHT
	var grid_hours: float = grid_fights / (fps * CORES) / 3600.0
	print("fights=%d time=%.2fs fights_per_second=%.1f avg_fight=%.1fs wins=%d" % [fights, secs, fps, float(total_ticks) / float(fights) / 20.0, wins])
	print("grid: %d fights on %d cores = %.1f h (need <= %.0f h)" % [int(grid_fights), CORES, grid_hours, NEED_GRID_HOURS])
	var ok: bool = fps >= NEED_FIGHTS_PER_SECOND and grid_hours <= NEED_GRID_HOURS
	print("SPEED_GATE=%s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
