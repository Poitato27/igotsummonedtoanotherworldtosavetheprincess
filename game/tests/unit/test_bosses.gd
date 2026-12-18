## Boss rules, enemy type extras and night modifiers in the sim (GDD section 5).
extends GutTest


func _rc() -> RunContent:
	return RunContent.default()


func _boss_setup(boss: UnitData, rule: StringName) -> FightSetup:
	var s := FightKit.setup([FightKit.place(&"hilde", 3, 4), FightKit.place(&"nell", 2, 4), FightKit.place(&"lira", 3, 7)],
			[UnitPlacement.new(boss, 3, FightKit.h(3, 2))])
	s.is_boss = true
	s.boss_rule = rule
	return s


func test_brannoc_pushes_the_front_row_back_and_stuns_it() -> void:
	var sim := CombatSim.new(_boss_setup(_rc().brannoc, &"brannoc"))
	for u: CombatUnit in sim.units:
		if u.side == CombatUnit.Team.PLAYER and u.start_hex != FightKit.h(3, 7):
			assert_eq(Hex.cell(u.hex).y, 5, "%s pushed back" % u.data.id)
			assert_eq(u.stun_ticks, 20)


func test_vex_comes_back_behind_your_back_row() -> void:
	var sim := CombatSim.new(_boss_setup(_rc().vex, &"vex"))
	var vex: CombatUnit = sim.units[sim.units.size() - 1]
	for i: int in 120:
		sim.step()
	if vex.alive:
		var lira: CombatUnit = sim.units[2]
		assert_eq(Hex.distance(vex.hex, lira.hex), 1, "next to the back-row unit")


func test_malgrave_calls_two_guards_at_half_health() -> void:
	var s := FightKit.setup([FightKit.place(&"astrid", 3, 4, 3), FightKit.place(&"celeste", 2, 4, 3), FightKit.place(&"zara", 3, 6, 3)],
			[UnitPlacement.new(_rc().malgrave, 1, FightKit.h(3, 3))])
	s.is_boss = true
	s.boss_rule = &"malgrave"
	s.boss_guard = _rc().body(_rc().malgrave_army, false, 4, true)
	var sim := CombatSim.new(s)
	var before: int = sim.units.size()
	sim.run()
	assert_eq(sim.units.size(), before + 2, "two guards joined")
	assert_eq(sim.units[before].threat, 2, "elite guards")


func test_casters_start_with_mana_and_hit_harder() -> void:
	var body := _rc().body(_rc().enemy_type(&"casters"), true, 1)
	var s := FightKit.setup([FightKit.place(&"hilde", 3, 4)], [UnitPlacement.new(body, 1, FightKit.h(3, 0))])
	s.enemy_type = _rc().enemy_type(&"casters")
	var sim := CombatSim.new(s)
	var e: CombatUnit = sim.units[1]
	assert_eq(e.mana, 20)
	assert_eq(e.ability_pm, 1250)
	assert_eq(e.data.short_name, "Apprentice")


func test_fog_and_clear_sky_change_range_and_frost_mana() -> void:
	var s := FightKit.setup([FightKit.place(&"lira", 3, 7)], [UnitPlacement.new(_rc().ranged_bodies[0], 1, FightKit.h(3, 0))])
	s.ranged_range_delta = -1
	s.archer_range_delta = 1
	s.mana_cost_delta = 10
	var sim := CombatSim.new(s)
	assert_eq(sim.units[1].attack_range, 3, "fog")
	var lira: CombatUnit = sim.units[0]
	var expect: int = FightKit.content().config.ranged_range - 1 if lira.is_ranged else 1
	if lira.data.role == UnitData.Role.ARCHER or lira.data.has_trait(&"archer"):
		expect += 1
	assert_eq(lira.attack_range, expect)
	assert_eq(sim.units[1].max_mana, FightKit.content().config.base_mana_max[0] + 10)
