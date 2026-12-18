## Plays the GDD section 13 balance tests with many runs and reports each number against its pass band.
## Run: tools/balance/balance.sh [runs]   (default 2000 runs per test; takes a long time)
## Exits 0 even when a band fails: balance isn't tuned yet, so this reports numbers (GDD section 13).
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var runs: int = 2000
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = int(a.substr(5))
		elif a.begins_with("only="):
			only = a.substr(5)
	# Loaded here, not named in the code: the game's scripts need the Game autoload, which a -s script's
	# own compile runs before.
	var bal: Script = load("res://src/run/balance.gd")
	print("Balance tests (GDD section 13), %d runs each" % runs)
	var failed: int = 0
	for id: StringName in bal.get("TESTS"):
		if only != "" and String(id) != only:
			continue
		var t0: int = Time.get_ticks_msec()
		var row: Dictionary = bal.call("run_test", id, runs)
		if not bool(row["pass"]):
			failed += 1
		print("%-4s %-28s %s  [band %s to %s] (%.0f s)" % ["ok" if row["pass"] else "OUT", row["name"], row["text"],
				str(row["lo"]), str(row["hi"]), (Time.get_ticks_msec() - t0) / 1000.0])
	print("%d test(s) outside their band" % failed)
	quit(0)
