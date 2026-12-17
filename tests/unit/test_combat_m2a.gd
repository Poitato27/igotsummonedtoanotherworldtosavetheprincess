## Fight rules added in M2a: the 6 run-1 traits, enemy type rules (GDD v1.6 §4), Clerics, the partner's
## stat cost, and bonuses from things that are not units.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _setup(player: Array[UnitPlacement], enemies: Array[UnitPlacement], et: StringName = &"") -> FightSetup:
	var s := FightSetup.new()
	s.config = K.run1().config
	s.player = player
	s.enemies = enemies
	s.enemy_type = K.run1().enemy_type_by_id(et) if et != &"" else null
	s.rng_seed = 42
	s.record_events = true
	return s


func _p(id: StringName, col: int, row: int, star: int = 1) -> UnitPlacement:
	return UnitPlacement.new(K.r1(id), star, K.h(col, row))


func _foe(id: StringName, col: int, row: int) -> UnitPlacement:
	for u: UnitData in K.run1().enemy_templates + K.run1().elite_templates:
		if u.id == id:
			return UnitPlacement.new(u, 1, K.h(col, row))
	return null


func test_cleric_role() -> void:
	var sim := CombatSim.new(_setup([_p(&"flame_acolyte", 0, 6)], []))
	var u: CombatUnit = sim.units[0]
	assert_eq(u.attack_range, 2, "GDD §4: Cleric-only units at range 2")
	assert_eq(u.max_hp, 495, "550 x 0.9")
	assert_true(u.is_ranged)


func test_mage_trait_ability_power() -> void:
	# Maren + Zara = 2 Mages: abilities +20%.
	var sim := CombatSim.new(_setup([_p(&"court_mage", 0, 7), _p(&"pyromancer", 2, 7)], []))
	assert_eq(sim.units[0].ability_pm, 1200)


func test_cleric_trait_shields_everyone_at_start() -> void:
	var sim := CombatSim.new(_setup([_p(&"flame_acolyte", 0, 7), _p(&"royal_physician", 2, 7), _p(&"gate_spearman", 3, 4)], []))
	for u: CombatUnit in sim.units:
		assert_eq(u.shield, 100, "2 Clerics: 100 shield")
		assert_eq(u.shield_until, 120)
	assert_eq(sim.units[1].data.id, &"flame_acolyte")
	assert_eq(sim.units[1].heal_pm, 1200, "Clerics heal 20% more")
	assert_eq(sim.units[0].heal_pm, 1000, "the Spearman is no Cleric")


func test_flame_trait_burns_on_hit() -> void:
	var sim := CombatSim.new(_setup([_p(&"flame_squire", 3, 4), _p(&"ember_archer", 0, 7), _p(&"wildfire_scout", 2, 7)], [_foe(&"brute", 3, 3)]))
	var squire: CombatUnit = sim.units[0]
	assert_eq(squire.data.id, &"flame_squire")
	assert_eq(squire.burn_on_hit_pm, 200)
	var brute: CombatUnit = sim.units[3]
	while not sim.is_over() and brute.burn_per_second == 0:
		sim.step()
	assert_gt(brute.burn_per_second, 0, "a Flame attack set a burn")


func test_partner_uses_3_cost_stats() -> void:
	var p := _p(&"gate_warden", 0, 7)
	p.stat_cost = 3
	var sim := CombatSim.new(_setup([p], []))
	assert_eq(sim.units[0].max_hp, 600)
	assert_eq(sim.units[0].attack, 97)


func test_bonus_pm_from_night_things() -> void:
	var p := _p(&"shieldbearer", 3, 4)
	p.bonus_pm.resize(Stat.Kind.size())
	p.bonus_pm[Stat.Kind.ARMOR] = 150
	p.bonus_pm[Stat.Kind.ATTACK] = 100
	p.bonus_pm[Stat.Kind.HEALTH] = 250
	p.start_mana = 20
	var sim := CombatSim.new(_setup([p], []))
	var u: CombatUnit = sim.units[0]
	assert_eq(u.armor, 57, "(30 + 20) x 1.15")
	assert_eq(u.attack, 71, "82 x 0.8 = 65, x 1.1 = 71.5, rounded down")
	assert_eq(u.max_hp, 1015, "650 x 1.25 = 812, x 1.25")
	assert_eq(u.mana, 20)


func test_trait_bonus_counts() -> void:
	var s := _setup([_p(&"flame_acolyte", 0, 7)], [])
	s.trait_bonus = {&"cleric": 1}
	var sim := CombatSim.new(s)
	assert_eq(sim.trait_counts[&"cleric"], 2, "1 Cleric + Holy Night")
	assert_eq(sim.units[0].shield, 100)


func test_raiders_rule() -> void:
	var sim := CombatSim.new(_setup([], [_foe(&"footman", 3, 2)], &"raiders"))
	var f: CombatUnit = sim.units[0]
	assert_eq(f.attack_speed, 780, "650 x 1.2")
	assert_eq(f.current_attack(50), 80, "67 x 1.2 in the first 5 s")
	assert_eq(f.current_attack(101), 67)


func test_engineers_rule() -> void:
	var sim := CombatSim.new(_setup([], [_foe(&"footman", 3, 2)], &"engineers"))
	assert_eq(sim.units[0].armor, 45)
	assert_eq(sim.units[0].attack_speed, 585)


func test_shieldwall_takes_less_ability_damage() -> void:
	var sim := CombatSim.new(_setup([_p(&"castle_archer", 3, 7)], [_foe(&"footman", 3, 2)], &"shieldwall"))
	var f: CombatUnit = sim.units[1]
	sim._hit(0, f.id, 1000, true, true)
	sim._hit(0, f.id, 1000, true, false)
	sim._apply_hits()
	assert_eq(f.max_hp - f.hp, 800 + 1000, "abilities -20%, attacks full")


func test_ally_area_ability_on_self_shields_allies() -> void:
	# Isolde's shield goes to the most hurt ally and allies next to it, even when that is herself.
	var sim := CombatSim.new(_setup([_p(&"knight_commander", 3, 4), _p(&"gate_spearman", 2, 4)], [_foe(&"footman", 3, 3)]))
	var isolde: CombatUnit = sim.units[1]
	assert_eq(isolde.data.id, &"knight_commander")
	isolde.hp = 10
	isolde.mana = isolde.max_mana
	sim.step()
	assert_gt(isolde.shield, 0)
	assert_eq(sim.units[2].shield, 0, "the enemy got no shield")
