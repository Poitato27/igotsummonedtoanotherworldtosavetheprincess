## M5: the 10 unlockable units (GDD §4 unit table, §6), Elven dodge and Rogue crits and jumps.
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")
const IDS: Array[StringName] = [&"elven_ranger", &"castle_spy", &"elven_knife_dancer", &"elven_druid", &"smoke_runner",
	&"elven_spellsinger", &"elven_blademaster", &"crossbow_captain", &"moonbow", &"spymaster"]


func _all_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in IDS:
		out.append(String(id))
	return out


func test_unlock_units_match_the_roster() -> void:
	assert_eq(cs.unlock_units.size(), 10)
	var by_cost: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
	for u: UnitData in cs.unlock_units:
		assert_true(IDS.has(u.id), "%s is a planned unlock" % u.id)
		assert_true(u.needs_unlock)
		assert_false(cs.units.has(u), "not a starter")
		var r: Dictionary = WritingTable.find("roster.csv", "id", String(u.id))
		assert_eq(u.display_name, String(r["name"]), "%s name" % u.id)
		assert_eq(u.cost, int(r["cost"]), "%s cost" % u.id)
		assert_eq(u.age, int(r["age"]))
		assert_gte(u.age, 21, "adults only")
		assert_eq(u.origin.display_name, String(r["origin"]))
		assert_eq(u.classes.map(func(t: TraitData) -> String: return t.display_name), Array(String(r["classes"]).split(";")))
		assert_lte(u.ability.text.length(), 90)
		by_cost[u.cost - 1] += 1
	assert_eq(by_cost, PackedInt32Array([3, 3, 2, 1, 1]), "GDD unit table: 3/3/2/1/1 (incl. the 2 free)")


func test_unlocked_units_join_the_shop_only_when_unlocked() -> void:
	assert_eq(cs.pool(PackedStringArray()).size(), 18)
	assert_eq(cs.pool(PackedStringArray(["moonbow"])).size(), 19)
	var off: Dictionary = TonightsUnits.active_traits(cs.pool(PackedStringArray()))
	assert_false(off.has(&"elven") or off.has(&"rogue"), "run 1: no Elven, no Rogue")
	var on: Dictionary = TonightsUnits.active_traits(cs.pool(_all_ids()))
	assert_true(on.has(&"elven") and on.has(&"rogue"), "all unlocked: both turn on")
	# Over a few nights with everything unlocked, some unlocked units show up tonight.
	var seen: int = 0
	for s: int in 10:
		var o := NightOptions.new()
		o.run_seed = 100 + s
		o.night = 2
		o.unlocked_units = _all_ids()
		var ns := NightState.new(cs, o)
		for u: UnitData in ns.tonight:
			if IDS.has(u.id):
				seen += 1
	assert_gt(seen, 0, "unlocked units are in tonight's units")
	var plain := NightOptions.new()
	plain.run_seed = 100
	plain.night = 2
	for u: UnitData in NightState.new(cs, plain).tonight:
		assert_false(IDS.has(u.id), "locked units never show")


func _setup(mine: Array[UnitPlacement], foes: Array[UnitPlacement]) -> FightSetup:
	var s := FightSetup.new()
	s.config = cs.config
	s.player = mine
	s.enemies = foes
	s.rng_seed = 99
	return s


func _p(id: StringName, hex: Vector2i, star: int = 1) -> UnitPlacement:
	return UnitPlacement.new(cs.unit_by_id(id), star, Hex.index(hex))


func test_rogues_jump_to_the_back_line() -> void:
	var sim := CombatSim.new(_setup([_p(&"castle_spy", Vector2i(3, 7))] as Array[UnitPlacement],
		[_p(&"gate_spearman", Vector2i(3, 3)), _p(&"castle_archer", Vector2i(5, 0))] as Array[UnitPlacement]))
	var spy: CombatUnit = sim.units[0]
	assert_eq(Hex.distance(spy.hex, Hex.index(Vector2i(5, 0))), 1, "next to the enemy farthest back")
	var plain := CombatSim.new(_setup([_p(&"gate_spearman", Vector2i(3, 7))] as Array[UnitPlacement],
		[_p(&"castle_archer", Vector2i(5, 0))] as Array[UnitPlacement]))
	assert_eq(plain.units[0].hex, Hex.index(Vector2i(3, 7)), "other units don't jump")


func test_rogue_trait_crits_and_elven_trait_dodges() -> void:
	var rogues: Array[UnitPlacement] = [_p(&"castle_spy", Vector2i(1, 6)), _p(&"elven_knife_dancer", Vector2i(2, 6))]
	var sim := CombatSim.new(_setup(rogues, [_p(&"royal_champion", Vector2i(3, 2), 2)] as Array[UnitPlacement]))
	assert_eq(sim.units[0].crit_pm, 200, "Rogue 2: 20% crit")
	var elves: Array[UnitPlacement] = [_p(&"elven_ranger", Vector2i(1, 7)), _p(&"elven_druid", Vector2i(2, 7))]
	var sim2 := CombatSim.new(_setup(elves, [_p(&"royal_champion", Vector2i(3, 2))] as Array[UnitPlacement]))
	assert_eq(sim2.units[0].dodge_pm, 150, "Elven 2: 15% dodge")
	var one := CombatSim.new(_setup([_p(&"elven_ranger", Vector2i(1, 7))] as Array[UnitPlacement], [_p(&"royal_champion", Vector2i(3, 2))] as Array[UnitPlacement]))
	assert_eq(one.units[0].dodge_pm, 0, "one Elven: no dodge")
	# Dodge in action: a fight vs a plain attacker, same seed twice gives the same result (no float, own rng).
	var a: FightResult = CombatSim.new(_setup(elves, [_p(&"gate_spearman", Vector2i(3, 3), 2)] as Array[UnitPlacement])).run()
	var b: FightResult = CombatSim.new(_setup(elves, [_p(&"gate_spearman", Vector2i(3, 3), 2)] as Array[UnitPlacement])).run()
	assert_eq(a.outcome, b.outcome)
	assert_eq(a.enemy_damage, b.enemy_damage)


func test_dodge_and_crit_change_damage() -> void:
	# The same Elven pair takes less damage than if they could not dodge.
	var elves: Array[UnitPlacement] = [_p(&"elven_ranger", Vector2i(1, 7)), _p(&"elven_druid", Vector2i(2, 7)),
		_p(&"elven_spellsinger", Vector2i(3, 7)), _p(&"moonbow", Vector2i(4, 7))]
	var foes: Array[UnitPlacement] = [_p(&"gate_spearman", Vector2i(2, 3), 2), _p(&"flame_squire", Vector2i(3, 3), 2)]
	var with := CombatSim.new(_setup(elves, foes))
	var taken_with: int = 0
	var taken_without: int = 0
	var without := CombatSim.new(_setup(elves, foes))
	for u: CombatUnit in without.units:
		u.dodge_pm = 0
	for i: int in 200:
		if not with.is_over():
			with.step()
		if not without.is_over():
			without.step()
	taken_with = with.result.enemy_damage
	taken_without = without.result.enemy_damage
	assert_lt(taken_with, taken_without, "Elven 4 (25%) dodges attacks")


func test_tonights_traits() -> void:
	var cs: ContentSet = load("res://data/run1_content.tres")
	var isolde: UnitData = cs.unit_by_id(&"knight_commander")
	var rng := Pcg32.new(5, 1)
	assert_true(TonightsUnits.tonight_trait_set(cs.config, cs.units, isolde, &"", rng).is_empty(), "18 starters: all traits, no draw")
	var all: Array[UnitData] = cs.pool(PackedStringArray(cs.unlock_units.map(func(u: UnitData) -> String: return String(u.id))))
	for seed: int in range(1, 30):
		var kept: Dictionary[StringName, bool] = TonightsUnits.tonight_trait_set(cs.config, all, isolde, &"mage", Pcg32.new(seed, 1))
		assert_eq(kept.size(), cs.config.tonight_traits)
		for t: TraitData in isolde.traits():
			assert_true(kept.has(t.id), "partner trait kept")
		assert_true(kept.has(&"mage"), "buffed trait kept")
		var o := NightOptions.new()
		o.run_seed = seed
		o.night = 2
		o.run_number = 3
		o.unlocked_units = PackedStringArray(cs.unlock_units.map(func(u: UnitData) -> String: return String(u.id)))
		var ns := NightState.new(cs, o)
		assert_eq(ns.tonight.size(), 17, "still 17 units tonight")
