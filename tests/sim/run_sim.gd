## Big test runs (GDD §8c, M2b). Writes one CSV row per run (or night) to out=<file>; the report
## script (tools/sim/report.py) turns the rows into rates with 95% ranges.
##
##   godot --headless --path . --script res://tests/sim/run_sim.gd -- mode=runs bot=B2 runs=2000 seed=1 part=0/4 out=/tmp/b2_0.csv
##   ... mode=d10 cost=3 night=2 level=4 gold=30 runs=2000
##   ... mode=d13 cost=1 night=1 level=3 gold=20 partner=gate_warden runs=2000
##   ... mode=full bot=B2 runs=2000 [plan=0-7] [bounty=1|2] [day.hire_extra=2] [bld.treasury.values=12,16] [level=1-5 | easy=1] [unlocks=0] [partner=<id>] [perk=<id>]
##       [works=1] [start_perk=<id>] [trait=<id>] [meta.<field>=..] [work.<id>.value=..]   (G1 profiles: run-1 = run_number=1;
##       run-3 = run_number=3 works=0; full meta = works=1 start_perk=<best>)
##   ... mode=smoke runs=200   (CI: B0/B1/B2 runs, every 5th one replayed from its saves; exit 1 on any failure)
## Try other numbers: cfg.<field>=<int or a,b,c,d>, cfg.odds<level>=a,b,c,d,e.
## Options: difficulty=<per mille>, run_number=<n>, trait=<id> (BT(x)). part=i/n plays every n-th seed from i.
extends SceneTree

var args: Dictionary = {}


func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var cs: ContentSet = load("res://data/run1_content.tres")
	# Try other numbers without changing data: cfg.<field>=<int> or cfg.<field>=a,b,c,d (a PackedInt32Array).
	for k: String in args:
		if k.begins_with("cfg."):
			var v: String = args[k]
			if k.begins_with("cfg.odds"):   # cfg.odds7=18,27,38,15,2: the shop odds row for level 7
				var row := PackedInt32Array(Array(v.split(",")).map(func(x: String) -> int: return int(x)))
				cs.config.shop_odds[int(k.trim_prefix("cfg.odds")) - 3] = row
			elif v.contains(","):
				cs.config.set(k.trim_prefix("cfg."), PackedInt32Array(Array(v.split(",")).map(func(x: String) -> int: return int(x))))
			else:
				cs.config.set(k.trim_prefix("cfg."), int(v))
	var mode: String = _s("mode", "runs")
	var runs: int = _i("runs", 100)
	var seed0: int = _i("seed", 1)
	var part: PackedStringArray = _s("part", "0/1").split("/")
	var pi: int = int(part[0])
	var pn: int = maxi(1, int(part[1]))
	var rows: PackedStringArray = PackedStringArray()
	var start_ms: int = Time.get_ticks_msec()
	var failures: int = 0
	match mode:
		"runs":
			rows.append("seed,bot,trait,difficulty,cfg,partner,won_run,castle,nights,fights_won,fights_lost,reroll_gold,level_ups,wins")
			var kind: Bot.Kind = _kind(_s("bot", "B2"))
			for i: int in range(pi, runs, pn):
				var r: Dictionary = RunSim.play_run(cs, kind, seed0 + i, _i("run_number", 3), false, StringName(_s("partner", "")), StringName(_s("trait", "")), _i("difficulty", 1000))
				rows.append(_run_row(r))
		"full":
			# M4 full runs: days (day plan: plan=<0-5>, default from the seed), relics, bosses, retries.
			rows.append("seed,bot,trait,difficulty,cfg,partner,won_run,castle,nights,fights_won,fights_lost,reroll_gold,level_ups,wins,plan,relics,bosses_beaten,bosses_fought,retries,gold_end,max_hit_pm,perk,close_wins,n24_wins,timeouts,coffers_max,castle_max,coffers,castle_after,few_alive,win_ticks,last_prep_gold")
			var dc: DayContent = load("res://data/day_content.tres")
			# Keep a reference: a loaded Resource with no reference left drops out of the cache, and
			# RunSim's own load() would then read the file again without these overrides.
			var meta: MetaContent = load("res://data/meta/meta_content.tres")
			# Day numbers too: day.<field>=<int|a,b> (DayConfig), bld.<id>.<field>=<int|a,b> (a building).
			for k: String in args:
				var v: String = args[k]
				var val: Variant = PackedInt32Array(Array(v.split(",")).map(func(x: String) -> int: return int(x))) if v.contains(",") else int(v)
				if k.begins_with("day."):
					dc.config.set(k.trim_prefix("day."), val)
				elif k.begins_with("meta."):
					meta.set(k.trim_prefix("meta."), val)
				elif k.begins_with("work."):
					var wp: PackedStringArray = k.split(".")
					meta.work(StringName(wp[1])).set(wp[2], val)
				elif k.begins_with("bld."):
					var parts: PackedStringArray = k.split(".")
					for b: BuildingData in dc.buildings:
						if String(b.id) == parts[1]:
							b.set(parts[2], val)
			for i: int in range(pi, runs, pn):
				var r: Dictionary = RunSim.play_full_run(cs, dc, _kind(_s("bot", "B2")), seed0 + i, _i("run_number", 3), _i("plan", -1), StringName(_s("partner", "")), _i("bounty", 0), _i("level", 0), _i("easy", 0) == 1, _i("unlocks", 1) == 1, StringName(_s("perk", "")), _i("works", 0) == 1, StringName(_s("start_perk", "")), StringName(_s("trait", "")), _ranks(_s("ranks", "")))
				r["reroll_gold"] = 0
				rows.append(_run_row(r) + ",%s,%s,%d,%d,%d,%d,%d,%s,%d,%d,%d,%d,%d,%s,%s,%d,%s,%d" % [r["plan"], " ".join(PackedStringArray(r["relics"])), r["bosses_beaten"], r["bosses_fought"], r["retries"], r["gold_end"], r["max_hit_pm"], r["perk"], r["close_wins"], r["n24_wins"], r["timeouts"], r["coffers_max"], r["castle_max"], r["coffers"], r["castle_after"], r["few_alive"], " ".join(Array(r["win_ticks"]).map(func(x: int) -> String: return str(x))), r["last_prep_gold"]])
		"d10", "d13":
			rows.append("seed,partner,target,cost,night,level,gold,first2,first3,spent3,spent,fights_won")
			var kind: Bot.Kind = Bot.Kind.FOCUS if mode == "d10" else Bot.Kind.ALL_IN
			for i: int in range(pi, runs, pn):
				var r: Dictionary = RunSim.chase_night(cs, kind, seed0 + i, _i("night", 1), _i("level", 3), _i("gold", 20), _i("cost", 1), StringName(_s("partner", "")))
				rows.append("%d,%s,%s,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [seed0 + i, r["partner"], r["target"], _i("cost", 1), _i("night", 1), _i("level", 3), _i("gold", 20), r["first2"], r["first3"], r["spent3"], r["spent"], r.get("fights_won", 0)])
		"smoke":
			rows.append("seed,bot,trait,difficulty,cfg,partner,won_run,castle,nights,fights_won,fights_lost,reroll_gold,level_ups,wins")
			var kinds: Array[Bot.Kind] = [Bot.Kind.B0, Bot.Kind.B1, Bot.Kind.B2]
			for i: int in runs:
				var kind: Bot.Kind = kinds[i % 3]
				var keep: bool = i % 5 == 0
				var r: Dictionary = RunSim.play_run(cs, kind, seed0 + i, 3, keep)
				rows.append(_run_row(r))
				if int(r["fights_won"]) + int(r["fights_lost"]) == 0:
					failures += 1
					print("FAIL run %d: no fights" % i)
				if keep:
					for sv: Dictionary in r["saves"]:
						var back: NightState = SaveSystem.restore(cs, JSON.parse_string(JSON.stringify(sv)))
						if back == null or not back.is_over():
							failures += 1
							print("FAIL run %d: a night did not replay" % i)
		_:
			print("unknown mode " + mode)
			quit(1)
			return
	var out: String = _s("out", "")
	if out != "":
		var f: FileAccess = FileAccess.open(out, FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
	var secs: float = float(Time.get_ticks_msec() - start_ms) / 1000.0   # lint:float
	print("mode=%s rows=%d time=%.1fs failures=%d" % [mode, rows.size() - 1, secs, failures])
	if mode == "smoke":
		print("SMOKE_SIM=%s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)


func _run_row(r: Dictionary) -> String:
	var nights: PackedStringArray = PackedStringArray()
	for w: PackedByteArray in r["fight_wins"]:
		var t: String = ""
		for x: int in w:
			t += str(x)
		nights.append(t)
	return "%d,%s,%s,%d,%s,%s,%d,%d,%d,%d,%d,%d,%d,%s" % [r["seed"], r["bot"], _s("trait", ""), _i("difficulty", 1000), _cfg_tag(), r["partner"], 1 if r["won_run"] else 0, r["castle"], r["nights"], r["fights_won"], r["fights_lost"], r["reroll_gold"], r["level_ups"], "|".join(nights)]


## ranks=walls:2;drill_yard:1 -> only these Castle Works ranks (price-by-power test).
func _ranks(v: String) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for part: String in v.split(";", false):
		var kv: PackedStringArray = part.split(":")
		out[StringName(kv[0])] = int(kv[1])
	return out


## The cfg.* overrides of this run, for the CSV ("" = the game's data).
func _cfg_tag() -> String:
	var t: PackedStringArray = PackedStringArray()
	var keys: Array = args.keys()
	keys.sort()
	for k: String in keys:
		if k.begins_with("cfg."):
			t.append("%s=%s" % [k.trim_prefix("cfg."), str(args[k]).replace(",", " ")])
	return ";".join(t)


func _kind(n: String) -> Bot.Kind:
	return {"B0": Bot.Kind.B0, "B1": Bot.Kind.B1, "B2": Bot.Kind.B2}.get(n, Bot.Kind.B2)


func _s(k: String, d: String) -> String:
	return str(args.get(k, d))


func _i(k: String, d: int) -> int:
	return int(args.get(k, str(d)))
