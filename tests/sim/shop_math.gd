## Shop-only script (GDD §11 M2a, decision D13) and the numbers for the shop math spreadsheet.
## Uses the real shop code (NightState: tonight's units, odds with the short-tier rule, copies), but
## no fights: after each "fight" the bot just gets its gold and a free new shop.
##   godot --headless --path . -s tests/sim/shop_math.gd -- [trials=2000] [out=docs/m2a]
## Writes <out>/shop_math_cost_table.csv and <out>/shop_math_d13.csv and prints both.
extends SceneTree

const PARTNERS: Array[StringName] = [&"gate_warden", &"royal_physician", &"knight_commander", &"flame_spellblade", &"winter_duchess"]

var cs: ContentSet
var trials: int = 2000


func _init() -> void:
	cs = load("res://data/run1_content.tres")
	var out_dir: String = "res://docs/m2a"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("trials="):
			trials = int(a.substr(7))
		elif a.begins_with("out="):
			out_dir = a.substr(4) if a.substr(4).begins_with("/") else "res://" + a.substr(4)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_cost_table(out_dir)
	_d13(out_dir)
	quit()


## A night with no fights: level fixed, partner given, a lot of gold.
func _night(partner: StringName, level: int, gold: int, seed_value: int, fights: int) -> NightState:
	var o := NightOptions.new()
	o.run_seed = seed_value
	o.night = 1
	o.start_level = level
	o.start_gold = gold
	o.partner = partner
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	o.auto_place = false
	var ns := NightState.new(cs, o)
	ns.fights = fights
	return ns


## One all-in try: buy every copy of `target`, reroll while gold lasts. Each "fight" adds `income`
## gold and a free shop. Returns [got 3 stars (0/1), got 2 stars (0/1), gold spent].
func _all_in(ns: NightState, target: StringName, income: int, stay_level: bool) -> PackedInt32Array:
	var start: int = ns.gold
	var earned: int = 0
	while true:
		var progress: bool = true
		while progress:
			progress = false
			for s: int in ns.shop.size():
				if ns.shop[s] != null and ns.shop[s].id == target and ns.gold >= ns.shop[s].cost:
					ns.buy(s)
					progress = true
			if ns.owned_count(target, 3) > 0:
				break
			if ns.gold >= ns.cfg.reroll_price:
				ns.reroll()
				progress = true
		if ns.owned_count(target, 3) > 0 or ns.fight >= ns.fights:
			break
		ns.fight += 1
		if stay_level:
			ns.opts.start_level = ns.level() - ((ns.fight - 1) >> 1) + ((ns.fight - 2) >> 1)
		ns.gold += income
		earned += income
		ns._new_shop()
	var three: int = 1 if ns.owned_count(target, 3) > 0 else 0
	var two: int = 1 if three == 1 or ns.owned_count(target, 2) > 0 else 0
	return PackedInt32Array([three, two, start + earned - ns.gold])


## Gold to get one chosen unit to 2 and 3 stars, staying at one level (partner: Isolde, 3-cost).
## Counts every reroll (2 gold) and every copy, with endless gold; median of `trials`.
func _cost_table(out_dir: String) -> void:
	var lines: PackedStringArray = PackedStringArray(["level,cost,unit,median_gold_2star,median_gold_3star,p90_gold_3star"])
	print("\nGold to get one unit to 2 / 3 stars at a fixed level (median; partner Isolde, 3-cost):")
	for level: int in range(3, 9):
		var row: String = "  level %d:" % level
		for cost: int in range(1, 6):
			var target: UnitData = null
			for u: UnitData in cs.units:
				if u.cost == cost and u.id != &"knight_commander":
					target = u
					break
			if cs.config.odds_row(level)[cost - 1] == 0:
				lines.append("%d,%d,%s,,," % [level, cost, target.id])
				row += "   %d-cost —" % cost
				continue
			var two := PackedInt32Array()
			var three := PackedInt32Array()
			for t: int in trials:
				var ns: NightState = _night(&"knight_commander", level, 100000, 1000 + t, 1)
				var g0: int = ns.gold
				var got2: int = -1
				var guard: int = 0
				while ns.owned_count(target.id, 3) == 0 and guard < 4000:
					guard += 1
					for s: int in ns.shop.size():
						if ns.shop[s] != null and ns.shop[s].id == target.id:
							ns.buy(s)
					if got2 < 0 and (ns.owned_count(target.id, 2) > 0 or ns.owned_count(target.id, 3) > 0):
						got2 = g0 - ns.gold
					if ns.owned_count(target.id, 3) == 0:
						ns.reroll()
				two.append(got2 if got2 >= 0 else 99999)
				three.append(g0 - ns.gold if guard < 4000 else 99999)
			two.sort()
			three.sort()
			var m2: int = two[two.size() >> 1]
			var m3: int = three[three.size() >> 1]
			var p90: int = three[(three.size() * 9) / 10]
			lines.append("%d,%d,%s,%d,%d,%d" % [level, cost, target.id, m2, m3, p90])
			row += "   %d-cost %d / %d" % [cost, m2, m3]
		print(row)
	_write(out_dir + "/shop_math_cost_table.csv", lines)


## D13: an all-in reroll bot on night 1 (level 3, 6 fights, 28 gold = 20 start + 8 night pay,
## then +6 a fight) goes for a 3-star 1-cost; once for a partner of each cost 1-5.
## Also: 3-star 3-cost at start level 7 (night 4: 8 fights, 40 gold, +6 a fight).
func _d13(out_dir: String) -> void:
	var lines: PackedStringArray = PackedStringArray(["test,partner,partner_cost,target,nights,three_star_rate,two_star_rate,median_gold_spent,band"])
	print("\nD13 (all-in reroll bot, %d nights each):" % trials)
	for p: StringName in PARTNERS:
		var pd: UnitData = cs.unit_by_id(p)
		for pair: Array in [["1-cost 3 stars, night 1 (level 3, 6 fights)", 1, 3, 28, 6, "40-65% and 30+ gold"], ["3-cost 3 stars, night 4 (level 7, 8 fights)", 3, 7, 40, 8, "35% or less"]]:
			var target: UnitData = null
			for u: UnitData in cs.units:
				if u.cost == pair[1] and u.id != p:
					target = u
					break
			var threes: int = 0
			var twos: int = 0
			var spent := PackedInt32Array()
			for t: int in trials:
				var ns: NightState = _night(p, pair[2], pair[3], 50000 + t, pair[4])
				var r: PackedInt32Array = _all_in(ns, target.id, 6, false)
				threes += r[0]
				twos += r[1]
				spent.append(r[2])
			spent.sort()
			var rate3: float = 100.0 * float(threes) / float(trials)
			var rate2: float = 100.0 * float(twos) / float(trials)
			lines.append("%s,%s,%d,%s,%d,%.1f,%.1f,%d,%s" % [pair[0], p, pd.cost, target.id, trials, rate3, rate2, spent[spent.size() >> 1], pair[5]])
			print("  %-44s partner %-17s (%d-cost) target %-14s 3 stars %5.1f%%  2 stars %5.1f%%  median spent %d  [band %s]" % [pair[0], p, pd.cost, target.id, rate3, rate2, spent[spent.size() >> 1], pair[5]])
	_write(out_dir + "/shop_math_d13.csv", lines)


func _write(path: String, lines: PackedStringArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("wrote ", ProjectSettings.globalize_path(path))
