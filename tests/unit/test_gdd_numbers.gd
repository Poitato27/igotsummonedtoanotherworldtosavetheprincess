## GDD §8 data check: "every number in a marked GDD table matches the data". The GDD lives in the repo at
## docs/gdd/GDD.md (one clean read-through). A table is marked by a `<!-- data-check: <name> -->` line right
## above it. Key numbers in the text (gold, nights, copies, difficulty) are checked too. If this fails,
## the GDD and the data disagree: fix one of them on purpose, never both by accident.
extends GutTest

const GDD_PATH: String = "res://docs/gdd/GDD.md"

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")
var meta: MetaContent = preload("res://data/meta/meta_content.tres")
var text: String = ""


func before_all() -> void:
	var f: FileAccess = FileAccess.open(GDD_PATH, FileAccess.READ)
	if f != null:
		text = f.get_as_text()


## The body rows of a marked table, each as a list of trimmed cells.
func _table(name: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var at: int = text.find("<!-- data-check: %s -->" % name)
	if at < 0:
		return out
	var lines: PackedStringArray = text.substr(at).split("\n")
	var row: int = 0
	for i: int in range(1, lines.size()):
		var l: String = lines[i].strip_edges()
		if not l.begins_with("|"):
			break
		row += 1
		if row <= 2:
			continue   # header and |---|
		var cells := PackedStringArray()
		for c: String in l.trim_prefix("|").trim_suffix("|").split("|"):
			cells.append(c.strip_edges())
		out.append(cells)
	return out


## Every whole number in a string, in order ("◉8 (sweep 7 / 8)" -> [8, 7, 8]).
static func _nums(s: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	var re := RegEx.new()
	re.compile("\\d+")
	for m: RegExMatch in re.search_all(s):
		out.append(int(m.get_string()))
	return out


func _has(fragment: String, why: String) -> void:
	assert_true(text.contains(fragment), "GDD text has \"%s\" (%s)" % [fragment, why])


func test_gdd_is_in_the_repo() -> void:
	assert_gt(text.length(), 10000, "docs/gdd/GDD.md exists")
	for name: String in ["shop_odds", "base_stats", "day_shop", "buildings", "castle_works"]:
		assert_gt(_table(name).size(), 0, "marked table %s" % name)


func test_shop_odds_table() -> void:
	var rows: Array[PackedStringArray] = _table("shop_odds")
	assert_eq(rows.size(), cs.config.shop_odds.size())
	for r: PackedStringArray in rows:
		var lv: int = int(r[0])
		var want := PackedInt32Array()
		for i: int in range(1, 6):
			want.append(int(r[i]))
		assert_eq(cs.config.odds_row(lv), want, "odds at level %d" % lv)


func test_base_stats_table() -> void:
	var c: EconomyConfig = cs.config
	var rows: Array[PackedStringArray] = _table("base_stats")
	assert_eq(rows.size(), 5)
	for r: PackedStringArray in rows:
		var i: int = int(r[0]) - 1
		assert_eq(c.base_health[i], int(r[1]), "health, cost %d" % (i + 1))
		assert_eq(c.base_attack[i], int(r[2]), "attack, cost %d" % (i + 1))
		assert_eq(c.base_attack_speed[i], int(round(float(r[3]) * 1000.0)), "attack speed, cost %d" % (i + 1))   # lint:float
		assert_eq(c.base_armor[i], int(r[4]), "armor, cost %d" % (i + 1))
		var mana: PackedStringArray = r[5].split("/")
		assert_eq(c.base_mana_start[i], int(mana[0]))
		assert_eq(c.base_mana_max[i], int(mana[1]))
	_has("Knight health ×1.25, attack ×0.8, armor +20", "roles")
	assert_eq([c.knight_health_pm, c.knight_attack_pm, c.knight_armor_flat], [1250, 800, 20])
	_has("Archer and Mage health ×0.75, range 4", "roles")
	assert_eq([c.ranged_health_pm, c.ranged_range], [750, 4])
	_has("Cleric-only units are ranged, at range 2 and health ×0.9", "roles")
	assert_eq([c.cleric_range, c.cleric_health_pm], [2, 900])
	_has("health ×1 / 1.8 / 3.24, attack ×1 / 1.5 / 2.25, abilities ×1 / 1.5 / 2.25", "stars")
	assert_eq(c.star_health_pm, PackedInt32Array([1000, 1800, 3240]))
	assert_eq(c.star_attack_pm, PackedInt32Array([1000, 1500, 2250]))
	assert_eq(c.star_ability_pm, PackedInt32Array([1000, 1500, 2250]))


func test_day_shop_table() -> void:
	var d: DayConfig = dc.config
	for r: PackedStringArray in _table("day_shop"):
		if r[0].begins_with("Hire"):
			assert_true(r[1].contains("3 × cost + %d" % d.hire_extra), "Hire price")
			assert_true(r[1].contains("◉%d / ◉%d" % [3 + d.hire_extra, 6 + d.hire_extra]))
			assert_eq(int(r[2]), d.hire_limit)
			assert_true(r[0].contains("cost 1–%d" % d.hire_max_cost))
		elif r[0].begins_with("Heal Castle"):
			assert_true(r[0].contains("+%d castle health" % d.heal_amount))
			var n: PackedInt32Array = _nums(r[1])
			assert_eq(PackedInt32Array([n[0], n[2]]), d.heal_prices, "Heal prices")
			assert_eq(PackedInt32Array([n[4], n[6]]), meta.l2_heal_prices, "Level 2 Heal prices")
			assert_eq(int(r[2]), d.heal_prices.size())
		elif r[0].begins_with("Hang Out"):
			var n2: PackedInt32Array = _nums(r[1])
			assert_eq(PackedInt32Array([n2[0], n2[2]]), d.hang_out_prices, "Hang Out prices")
			assert_eq(_nums(r[2])[0], d.hang_out_prices.size())


func test_buildings_table() -> void:
	var rows: Array[PackedStringArray] = _table("buildings")
	assert_eq(rows.size(), dc.buildings.size(), "one row per building")
	for r: PackedStringArray in rows:
		var b: BuildingData = null
		for x: BuildingData in dc.buildings:
			if x.display_name == r[0]:
				b = x
		assert_not_null(b, "building %s in data" % r[0])
		if b == null:
			continue
		assert_eq(_nums(r[1])[0], b.price_for(1), "%s level 1 price" % r[0])
		if b.max_level() >= 2:
			assert_eq(_nums(r[3])[0], b.price_for(2), "%s level 2 price" % r[0])
		else:
			assert_true(r[3] == "—", "%s has 1 level" % r[0])
		if b.effect == BuildingData.Effect.NIGHT_PAY:
			assert_eq(_nums(r[2]), PackedInt32Array([cs.config.night_pay, b.value_at(1)]), "Treasury pay")
			assert_eq(_nums(r[4])[0], b.value_at(2))
		elif b.effect == BuildingData.Effect.DAWN_HEAL:
			assert_eq(_nums(r[2])[0], b.value_at(1))
	var total: int = 0
	for b2: BuildingData in dc.buildings:
		for p: int in b2.prices:
			total += p
	_has("All building levels together cost **◉%d**" % total, "building total")


func test_castle_works_table() -> void:
	var rows: Array[PackedStringArray] = _table("castle_works")
	assert_eq(rows.size(), meta.castle_works.size())
	for r: PackedStringArray in rows:
		var w: CastleWorkData = null
		for x: CastleWorkData in meta.castle_works:
			if x.display_name == r[0]:
				w = x
		assert_not_null(w, "Castle Works %s in data" % r[0])
		if w == null:
			continue
		assert_eq(int(r[1]), w.price_for(1), "%s rank 1" % r[0])
		if w.max_rank() >= 2:
			assert_eq(int(r[2]), w.price_for(2), "%s rank 2" % r[0])
		else:
			assert_eq(r[2], "—")
		var v: int = w.value / 10 if w.effect == CastleWorkData.Effect.DRILL_YARD else w.value
		assert_eq(_nums(r[3])[0], v, "%s effect" % r[0])
	_has("Castle Works 510 + relics", "total")
	var works_total: int = 0
	for w2: CastleWorkData in meta.castle_works:
		for p: int in w2.prices:
			works_total += p
	assert_eq(works_total, 510)


func test_numbers_in_the_text() -> void:
	var c: EconomyConfig = cs.config
	var d: DayConfig = dc.config
	_has("Fights per night: %s" % " / ".join(Array(c.fights_per_night).map(func(x: int) -> String: return str(x))), "fights")
	_has("Base start level by night: **%s**" % " / ".join(Array(c.base_start_level).map(func(x: int) -> String: return str(x))), "start levels")
	_has("night tune by night **%s**" % " / ".join(Array(c.budget_pm_by_night).map(func(x: int) -> String: return "%d.%02d" % [x / 1000, (x % 1000) / 10])), "night tune")
	_has("`Budget(N, f) = (%df − %d + %d(N − 1)f) × night tune`" % [c.budget_per_fight, -c.budget_base, c.budget_night_per_fight], "budget")
	assert_eq(c.budget_night_add, 0)
	_has("**Copies in the shop:** **%d** / %d / %d / %d / %d" % Array(c.copies_by_cost), "copies")
	_has("**Castle health: %d**" % c.castle_health, "castle")
	_has("Night base by night: **%s**" % " / ".join(Array(c.night_base).map(func(x: int) -> String: return str(x))), "night base")
	_has("**Start of run:** %d gold" % c.start_gold, "start gold")
	_has("**Night pay:** +%d gold" % c.night_pay, "night pay")
	_has("**After every fight:** +%d gold, +%d more if you won." % [c.gold_per_fight, c.gold_per_win], "fight gold")
	_has("**Night survived:** +%d gold. **Boss beaten:** +%d gold. **Bounty won:** +%d gold." % [c.gold_night_survived, c.gold_boss, c.gold_bounty_win], "night gold")
	_has("you carry **at most %d gold**" % d.war_chest, "War Chest")
	_has("Reroll ◉%d (◉%d from difficulty Level 3" % [c.reroll_price, meta.l3_reroll_price], "reroll")
	_has("price **%d × current level**" % c.level_up_price_per_level, "Level Up")
	_has("On: enemy budget × %d.%02d" % [c.bounty_budget_pm / 1000, (c.bounty_budget_pm % 1000) / 10], "Bounty")
	_has("+%d bond with any unit" % d.hang_out_bond, "Hang Out")
	_has("**+%d copies in the shop tonight**" % d.hang_out_copies, "Hang Out copies")
	_has("Rested** tonight (+%d mana" % d.rested_mana, "Rested")


func test_meta_numbers_in_the_text() -> void:
	_has("`floor` = %d in your first %d runs" % [meta.floor_points, meta.floor_runs], "floor")
	_has("Level 1: enemy budget ×1.1, ×1.15 on nights 2-3", "L1")
	assert_eq([meta.l1_budget_pm, meta.l1_budget_mid_pm], [1100, 1150])
	_has("Level 2: max castle health −%d" % meta.l2_castle_less, "L2")
	_has("Level 3: Reroll costs ◉%d" % meta.l3_reroll_price, "L3")
	_has("Level 4: enemy budget ×1.2", "L4")
	assert_eq(meta.l4_budget_pm, 1200)
	_has("Level 5: no retry on the final boss, and enemy health +%d%%" % (meta.l5_enemy_health_pm / 10), "L5")
	_has("relics 5-11 (Old Comrades, War Drums, Hiring Sergeant, Fletchers' Guild, Crest, Field Medic, Iron Wall) cost %d each" % meta.prices[0], "relic price")
	_has("the next 4 cost %d each" % meta.prices[1], "perk price")
	_has("Full Coffers: +◉%d at the start" % meta.starting_perk(&"full_coffers").value, "Full Coffers")
	_has("Fortified: +%d max castle health" % meta.starting_perk(&"fortified").value, "Fortified")
