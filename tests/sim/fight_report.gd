## Quick fight report for balance checks (GDD §8b sanity checks: median fight 15-30 s, timeouts under 5%).
## Uses SimBoards (random legal boards, a stand-in for the M2b bots), so read it as a rough first look.
##
## Run:
##   godot --headless --path . --script res://tests/sim/fight_report.gd -- [fights=500] [seed=1]
extends SceneTree


func _init() -> void:
	var fights: int = 500
	var seed_base: int = 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("fights="):
			fights = int(a.trim_prefix("fights="))
		elif a.begins_with("seed="):
			seed_base = int(a.trim_prefix("seed="))
	var content: ContentSet = load("res://data/m1_content.tres")
	var by_type: Dictionary[StringName, Array] = {}
	var all_ticks: Array[int] = []
	var wins: int = 0
	var timeouts: int = 0
	for s: FightSetup in SimBoards.make_setups(content, fights, seed_base):
		var r: FightResult = CombatSim.new(s).run()
		all_ticks.append(r.ticks)
		if r.won():
			wins += 1
		if r.outcome == FightResult.Outcome.LOSS_TIME:
			timeouts += 1
		var key: StringName = s.enemy_type.id if s.enemy_type != null else &"none"
		if not by_type.has(key):
			by_type[key] = [0, 0, 0]
		by_type[key][0] += 1
		by_type[key][1] += 1 if r.won() else 0
		by_type[key][2] += 1 if r.outcome == FightResult.Outcome.LOSS_TIME else 0
	all_ticks.sort()
	var tps: float = float(content.config.ticks_per_second)
	print("fights=%d  median=%.1fs  p90=%.1fs  your wins=%.0f%%  timeouts=%.1f%% (want under 5%%)" % [
		fights, float(all_ticks[all_ticks.size() >> 1]) / tps, float(all_ticks[(all_ticks.size() * 9) / 10]) / tps,
		100.0 * float(wins) / float(fights), 100.0 * float(timeouts) / float(fights)])
	for k: StringName in by_type:
		var v: Array = by_type[k]
		print("  %-11s fights=%d  your wins=%.0f%%  timeouts=%.0f%%" % [k, v[0], 100.0 * float(v[1]) / float(v[0]), 100.0 * float(v[2]) / float(v[0])])
	quit()
