## The balance tests of GDD section 13, played by the bots (RunBot) on fresh seeds. Each test returns one
## row: {"name", "value" (the number the band is about), "lo", "hi" (its pass band), "pass", "text" (the
## numbers in a line)}. The unit suite plays them with a few runs each (it checks that they run and prints
## the numbers); tools/balance/balance.sh plays thousands and reports each band.
class_name Balance
extends RefCounted

const TESTS: Array[StringName] = [&"base_game", &"full_castle", &"hardest", &"simple_bot", &"gold_split",
		&"no_solved_opening", &"fight_wins", &"boss_nights", &"full_stack", &"keep_timing", &"every_buy_used",
		&"camp_orders", &"barracks_guard", &"heroines", &"run_length", &"bond", &"gear_wins", &"gear_pieces",
		&"gear_use", &"gear_full_stack", &"gear_gap"]
## Seeds for the tests start here, so they never share seeds with other tests.
const SEED0: int = 900000


static func content() -> ContentSet:
	return load("res://data/content.tres") as ContentSet


static func run_test(id: StringName, runs: int) -> Dictionary:
	match id:
		&"base_game": return base_game(runs)
		&"full_castle": return full_castle(runs)
		&"hardest": return hardest(runs)
		&"simple_bot": return simple_bot(runs)
		&"gold_split": return gold_split(runs)
		&"no_solved_opening": return no_solved_opening(runs)
		&"fight_wins": return fight_wins(runs)
		&"boss_nights": return boss_nights(runs)
		&"full_stack": return full_stack(runs)
		&"keep_timing": return keep_timing(runs)
		&"every_buy_used": return every_buy_used(runs)
		&"camp_orders": return camp_orders(runs)
		&"barracks_guard": return barracks_guard(runs)
		&"heroines": return heroines(runs)
		&"run_length": return run_length(runs)
		&"bond": return bond(runs)
		&"gear_wins": return gear_wins(runs)
		&"gear_pieces": return gear_pieces(runs)
		&"gear_use": return gear_use(runs)
		&"gear_full_stack": return gear_full_stack(runs)
		&"gear_gap": return gear_gap(runs)
	return {}


## Every building at its top level, castle level 4.
static func full_castle_levels() -> Dictionary:
	var levels: Dictionary = {}
	for b: BuildingData in Castle.all():
		levels[b.id] = b.max_level()
	return levels


static func _row(name: String, value: float, lo: float, hi: float, text: String) -> Dictionary:
	return {"name": name, "value": value, "lo": lo, "hi": hi, "pass": value >= lo and value <= hi, "text": text}


static func _plays(runs: int, opts: Dictionary, seed_off: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var c: ContentSet = content()
	for i: int in runs:
		out.append(RunBot.play(c, SEED0 + seed_off + i, opts))
	return out


static func _win_pct(rs: Array[Dictionary]) -> float:
	var w: int = 0
	for r: Dictionary in rs:
		if bool(r["won"]):
			w += 1
	return 100.0 * w / maxf(1.0, rs.size())


static func _good(extra: Dictionary = {}) -> Dictionary:
	var o: Dictionary = {"style": RunBot.Style.GOOD}
	o.merge(extra, true)
	return o


static func _full(extra: Dictionary = {}) -> Dictionary:
	var o: Dictionary = _good({"levels": full_castle_levels(), "castle_level": 4})
	o.merge(extra, true)
	return o


static func base_game(runs: int) -> Dictionary:
	var w: float = _win_pct(_plays(runs, _good()))
	return _row("Base game", w, 45, 55, "%.0f%% run wins (good bot, Normal, castle level 1)" % w)


static func full_castle(runs: int) -> Dictionary:
	var w: float = _win_pct(_plays(runs, _full(), 1000))
	return _row("Full castle", w, 70, 80, "%.0f%% run wins (good bot, every building at level 3)" % w)


static func hardest(runs: int) -> Dictionary:
	var w: float = _win_pct(_plays(runs, _full({"difficulty": 5}), 2000))
	return _row("Hardest", w, 15, 25, "%.0f%% run wins (good bot, level 5, full castle)" % w)


static func simple_bot(runs: int) -> Dictionary:
	var w: float = _win_pct(_plays(runs, {"style": RunBot.Style.SIMPLE}, 3000))
	return _row("Simple bot", w, 15, 30, "%.0f%% run wins (simple bot, Normal, castle level 1)" % w)


static func gold_split(runs: int) -> Dictionary:
	var u: float = 0.0
	var k: float = 0.0
	var b: float = 0.0
	for r: Dictionary in _plays(runs, _full(), 4000):
		var g: Dictionary = r["gold"]
		u += g["units"]
		k += g["keep"]
		b += g["buys"]
	var t: float = maxf(1.0, u + k + b)
	var bp: float = 100.0 * b / t
	return _row("Gold split", bp, 25, 35, "units %.0f%%, Upgrade Keep %.0f%%, building buys %.0f%% of gold spent" % [100.0 * u / t, 100.0 * k / t, bp])


static func no_solved_opening(runs: int) -> Dictionary:
	var g: float = _win_pct(_plays(runs, _full(), 5000))
	var gr: float = _win_pct(_plays(runs, _full({"style": RunBot.Style.GREEDY}), 5000))
	return _row("No solved opening", absf(g - gr), 0, 5, "greedy (Bank first) %.0f%%, good %.0f%% run wins" % [gr, g])


static func fight_wins(runs: int) -> Dictionary:
	var k: Dictionary = {"normal": [0, 0], "elite": [0, 0], "boss": [0, 0]}
	for r: Dictionary in _plays(runs, _good({"no_buys": true}), 6000):
		for key: String in k:
			k[key][0] += r["kinds"][key][0]
			k[key][1] += r["kinds"][key][1]
	var p: Dictionary = {}
	for key: String in k:
		p[key] = 100.0 * k[key][0] / maxf(1.0, k[key][1])
	return _row("Fight wins", p["normal"], 60, 80, "normal %.0f%% (about 70), elite %.0f%% (about 50), boss %.0f%% (about 37), no buys" % [p["normal"], p["elite"], p["boss"]])


static func boss_nights(runs: int) -> Dictionary:
	var won: int = 0
	var played: int = 0
	for r: Dictionary in _plays(runs, _full({"boss_buys": 2}), 7000):
		if int(r["night"]) >= RunState.NIGHTS:
			played += 1
			if bool(r["won"]):
				won += 1
	var p: float = 100.0 * won / maxf(1.0, played)
	return _row("Boss nights", p, 45, 65, "%.0f%% final boss wins with two night buys (%d runs reached him)" % [p, played])


## Team power on one board without buys and with every power buy (one Camp order): effective health times
## attack, summed, against the enemies' health.
static func full_stack(_runs: int) -> Dictionary:
	var c: ContentSet = content()
	var plain := _stack_run(c, false)
	var stacked := _stack_run(c, true)
	var ratio: float = stacked / maxf(1.0, plain)
	return _row("Full stack", ratio, 0, 1.6, "x%.2f team power with every power buy on one night" % ratio)


static func _stack_run(c: ContentSet, buys: bool) -> float:
	var run := RunState.new(c, SEED0 + 8000, &"isolde")
	run.skip_first_night()
	run.use_castle(full_castle_levels(), 4)
	run.night = 4
	run.gold = 999
	run.keep_tier = 4
	var ids: Array[StringName] = [&"isolde", &"maren", &"greta", &"tobin", &"hilde", &"nell"]
	if buys:
		for id: StringName in [&"drill", &"boiling_oil", &"holy_water", &"battle_plan", &"blessing"]:
			RunBot._try(run, {}, id)
	var ns: NightState = run.start_night()
	for id: StringName in ids:
		var d: UnitData = c.unit_by_id(id)
		run.board[run.free_board_hex(d)] = OwnedUnit.new(d, 2, d.cost * 3)
	if buys:
		run.champion = &"isolde"
		run.banners[c.unit_by_id(&"isolde").traits[0].id] = 1
	var sim := CombatSim.new(ns.start_fight())
	var mine: float = 0.0
	var foes: float = 0.0
	for u: CombatUnit in sim.units:
		if u.side == CombatUnit.Team.PLAYER:
			mine += float(u.max_hp + u.shield) * (1.0 + u.armor / 100.0) * float(u.attack)
		else:
			foes += float(u.max_hp)
	return mine / maxf(1.0, foes)


static func keep_timing(runs: int) -> Dictionary:
	var sums: Array[float] = [0.0, 0.0, 0.0]
	var counts: Array[int] = [0, 0, 0]
	for r: Dictionary in _plays(runs, _good(), 9000):
		for i: int in 3:
			if int(r["keep_nights"][i]) > 0:
				sums[i] += int(r["keep_nights"][i])
				counts[i] += 1
	var avg: Array[float] = []
	for i: int in 3:
		avg.append(sums[i] / maxf(1.0, counts[i]))
	var off: float = maxf(absf(avg[0] - 2.0), maxf(absf(avg[1] - 4.0), absf(avg[2] - 7.0)))
	return _row("Keep timing", off, 0, 1, "3-costs open night %.1f, 4-costs night %.1f, 5-costs night %.1f" % [avg[0], avg[1], avg[2]])


static func every_buy_used(runs: int) -> Dictionary:
	var used: Dictionary = {}
	for b: BuildingData in Castle.all():
		for bd: BuyData in b.buys:
			used[bd.id] = 0
	used.erase(&"upgrade_keep")
	used.erase(&"guard")   # the Barracks guard is free, so it's always taken
	var rs: Array[Dictionary] = _plays(runs, _full(), 10000)
	for r: Dictionary in rs:
		for id: Variant in r["bought"]:
			if used.has(id):
				used[id] += 1
	var bad: PackedStringArray = []
	for id: Variant in used:
		var p: float = 100.0 * used[id] / maxf(1.0, rs.size())
		if p < 10.0 or p > 80.0:
			bad.append("%s %.0f%%" % [id, p])
	var ok: float = float(used.size() - bad.size())
	return _row("Every buy used", ok, used.size(), used.size(), "%d of %d buys in 10-80%% of runs%s" % [int(ok), used.size(), (". Outside: " + ", ".join(bad)) if not bad.is_empty() else ""])


static func camp_orders(runs: int) -> Dictionary:
	var nights: int = 0
	var matched: int = 0
	for r: Dictionary in _plays(runs, _full(), 11000):
		nights += int(r["camp"][0])
		matched += int(r["camp"][1])
	var p: float = 100.0 * matched / maxf(1.0, nights)
	return _row("Camp orders follow scouting", p, 60, 100, "%.0f%% of Camp orders match tonight's enemy type" % p)


static func barracks_guard(runs: int) -> Dictionary:
	var w: Array[float] = []
	for lvl: int in [0, 1]:
		var won: int = 0
		var played: int = 0
		for r: Dictionary in _plays(runs, _good({"levels": {&"keep": 1, &"barracks": lvl, &"bank": 1, &"training_field": 1}, "castle_level": 1}), 12000):
			won += int(r["night1"][0])
			played += int(r["night1"][1])
		w.append(100.0 * won / maxf(1.0, played))
	return _row("Barracks guard", w[1] - w[0], -100, 8, "night 1 fight wins %.0f%% with the guard, %.0f%% without" % [w[1], w[0]])


static func heroines(runs: int) -> Dictionary:
	var wins: Array[float] = []
	var parts: PackedStringArray = []
	for id: StringName in Bond.HEROINES:
		var w: float = _win_pct(_plays(runs, _good({"heroine": id}), 13000))
		wins.append(w)
		parts.append("%s %.0f%%" % [String(id).capitalize(), w])
	var sorted: Array[float] = wins.duplicate()
	sorted.sort()
	var mid: float = (sorted[3] + sorted[4]) / 2.0
	var off: float = 0.0
	for w: float in wins:
		off = maxf(off, absf(w - mid))
	return _row("Heroines", off, 0, 5, ", ".join(parts))


static func run_length(runs: int) -> Dictionary:
	var mins: Array[float] = []
	for r: Dictionary in _plays(runs, _good(), 14000):
		# Fight time at x1, about 30 s a prep, and about 2 minutes a day.
		mins.append((float(r["fight_seconds"]) + 30.0 * int(r["fights"]) + 120.0 * int(r["night"])) / 60.0)
	mins.sort()
	var med: float = mins[mins.size() / 2] if not mins.is_empty() else 0.0
	return _row("Run length", med, 0, 100, "median run %.0f minutes" % med)


static func bond(runs: int) -> Dictionary:
	var total: float = 0.0
	for r: Dictionary in _plays(runs, _good({"heroine": &"isolde"}), 15000):
		total += int(r["heroine_bond"])
	var avg: float = total / maxf(1.0, runs)
	return _row("Bond", avg, 30, 40, "%.0f bond a run from fights for a heroine on the board" % avg)


# ---------------------------------------------------------------- gear (GDD section 13, "Gear")

## The run after you build the Armory: castle level 2, the free buildings and the Armory at level 1.
static func _armory(extra: Dictionary = {}) -> Dictionary:
	var o: Dictionary = _good({"levels": {&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1, &"armory": 1},
			"castle_level": 2})
	o.merge(extra, true)
	return o


## Gear adds 8-15 points of run wins (the same seeds with gear on and off).
static func gear_wins(runs: int) -> Dictionary:
	var on: float = _win_pct(_plays(runs, _armory({"gear": CastleGear.FORCED_ON}), 16000))
	var off: float = _win_pct(_plays(runs, _armory({"gear": CastleGear.FORCED_OFF}), 16000))
	return _row("Gear wins", on - off, 8, 15, "%.0f%% run wins with gear, %.0f%% without (Armory castle)" % [on, off])


## Every carrier elite wears one piece, each piece in turn: run wins stay within 4 points of the middle one.
static func gear_pieces(runs: int) -> Dictionary:
	var wins: Array[float] = []
	var parts: PackedStringArray = []
	for g: GearData in GearSet.default().gear:
		var w: float = _win_pct(_plays(runs, _armory({"gear": CastleGear.FORCED_ON, "gear_piece": g.id}), 17000))
		wins.append(w)
		parts.append("%s %.0f%%" % [g.id, w])
	var sorted: Array[float] = wins.duplicate()
	sorted.sort()
	var mid: float = (sorted[sorted.size() / 2 - 1] + sorted[sorted.size() / 2]) / 2.0
	var off: float = 0.0
	for w: float in wins:
		off = maxf(off, absf(w - mid))
	return _row("Gear pieces even", off, 0, 4, ", ".join(parts))


## Each piece is worn in 6-25% of the bots' gear placements (a piece on a board unit for one fight).
static func gear_use(runs: int) -> Dictionary:
	var worn: Dictionary = {}
	var total: int = 0
	for g: GearData in GearSet.default().gear:
		worn[g.id] = 0
	for r: Dictionary in _plays(runs, _armory({"gear": CastleGear.FORCED_ON}), 18000):
		for id: Variant in r["gear_worn"]:
			worn[id] = int(worn.get(id, 0)) + int(r["gear_worn"][id])
			total += int(r["gear_worn"][id])
	var ok: int = 0
	var parts: PackedStringArray = []
	for id: Variant in worn:
		var p: float = 100.0 * int(worn[id]) / maxf(1.0, total)
		if p >= 6.0 and p <= 25.0:
			ok += 1
		parts.append("%s %.0f%%" % [id, p])
	return _row("Gear use", ok, worn.size(), worn.size(), "%d of %d pieces in 6-25%% of placements: %s" % [ok, worn.size(), ", ".join(parts)])


## The Full stack with Champion and five pieces of gear: team power x the damage the gear adds in the fight.
static func gear_full_stack(_runs: int) -> Dictionary:
	var c: ContentSet = content()
	var plain: float = _stack_run(c, false)
	var stacked: float = _stack_run(c, true)
	var dealt: Array[float] = []
	for gear: bool in [false, true]:
		var run := RunState.new(c, SEED0 + 8000, &"isolde")
		run.skip_first_night()
		run.use_castle(full_castle_levels(), 4)
		run.night = 4
		run.keep_tier = 4
		var ns: NightState = run.start_night()
		for id: StringName in [&"isolde", &"maren", &"greta", &"tobin", &"hilde", &"nell"]:
			var d: UnitData = c.unit_by_id(id)
			run.board[run.free_board_hex(d)] = OwnedUnit.new(d, 2, d.cost * 3)
		if gear:
			for id: StringName in [&"hooked_axe", &"brute_chain", &"rune_staff"]:
				run.gear_chest.append(CastleGear.piece(id, 1))
			RunBot.place_gear(ns)
			for id: StringName in [&"seeing_stone", &"dark_cloak"]:
				run.gear_chest.append(CastleGear.piece(id, 1))
			RunBot.place_gear(ns)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		var sim := CombatSim.new(setup)
		var res: FightResult = sim.run()
		# Damage per second, so a faster win counts for more.
		dealt.append(float(res.player_damage) / maxf(1.0, float(res.ticks)))
	var gear_x: float = dealt[1] / maxf(0.001, dealt[0])
	var ratio: float = stacked / maxf(1.0, plain) * gear_x
	return _row("Full stack with gear", ratio, 0, 1.75, "x%.2f team power with every power buy and five pieces (gear alone x%.2f)" % [ratio, gear_x])


## The gap gear adds between runs that took 0-1 and 3 of the first three carrier elites stays under 5.
static func gear_gap(runs: int) -> Dictionary:
	var on: Array[Dictionary] = _plays(runs, _armory({"gear": CastleGear.FORCED_ON}), 19000)
	var off: Array[Dictionary] = _plays(runs, _armory({"gear": CastleGear.FORCED_OFF}), 19000)
	var g: Dictionary = {"low": [0, 0, 0], "high": [0, 0, 0]}   # [runs, wins with gear, wins without]
	for i: int in on.size():
		var took: int = int(on[i]["carriers"][0])
		var key: String = "low" if took <= 1 else ("high" if took >= 3 else "")
		if key == "":
			continue
		g[key][0] += 1
		g[key][1] += 1 if bool(on[i]["won"]) else 0
		g[key][2] += 1 if bool(off[i]["won"]) else 0
	var gain: Dictionary = {}
	for key: String in g:
		var n: float = maxf(1.0, g[key][0])
		gain[key] = 100.0 * (g[key][1] - g[key][2]) / n
	var gap: float = absf(float(gain["high"]) - float(gain["low"]))
	return _row("Gear gap", gap, 0, 5, "gear adds %.0f points to runs that took 3 of the first three elites (%d runs), %.0f to runs that took 0-1 (%d runs)" % [gain["high"], g["high"][0], gain["low"], g["low"][0]])
