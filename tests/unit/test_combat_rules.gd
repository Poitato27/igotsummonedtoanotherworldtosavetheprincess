## D17 / GDD §8a: how a fight works, rule by rule.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _first_event(sim: CombatSim, type: int, a: int) -> PackedInt32Array:
	var ev: PackedInt32Array = sim.events
	for i: int in range(0, ev.size(), 5):
		if ev[i + 1] == type and ev[i + 2] == a:
			return ev.slice(i, i + 5)
	return PackedInt32Array()


func test_ids_follow_hex_order() -> void:
	var s: FightSetup = K.setup(
		[K.place(K.unit(&"bowman"), 5, 6), K.place(K.unit(&"squire"), 1, 4)],
		[K.place(K.enemy(&"footman"), 4, 2), K.place(K.enemy(&"slinger"), 0, 0)])
	var sim := CombatSim.new(s)
	assert_eq(sim.units[0].hex, K.h(1, 4), "your units first, by hex index")
	assert_eq(sim.units[1].hex, K.h(5, 6))
	assert_eq(sim.units[2].hex, K.h(0, 0), "then enemies, by hex index")
	assert_eq(sim.units[3].hex, K.h(4, 2))
	assert_eq(sim.units.size(), 4, "no castle parts on the board")


func test_base_stats_roles_and_stars() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 1, 4), K.place(K.unit(&"bowman"), 3, 6, 2)], [])
	var sim := CombatSim.new(s)
	var squire: CombatUnit = sim.units[0]
	assert_eq(squire.max_hp, 687, "550 x 1.25 (Knight)")
	assert_eq(squire.attack, 53, "67 x 0.8 (Knight)")
	assert_eq(squire.armor, 45, "25 + 20 (Knight)")
	assert_eq(squire.attack_range, 1)
	var bow: CombatUnit = sim.units[1]
	assert_eq(bow.max_hp, 741, "550 x 0.75 (Archer) = 412, x 1.8 (2 stars) = 741.6, rounded down")
	assert_eq(bow.attack, 100, "67 x 1.5 (2 stars)")
	assert_eq(bow.attack_range, 4)


func test_attack_timer_and_armor() -> void:
	# Bowman (0.65 attacks/s) shoots a Footman 3 hexes away: first shot on tick ceil(20000/650) = 31.
	var s: FightSetup = K.setup([K.place(K.unit(&"bowman"), 3, 6)], [K.place(K.enemy(&"footman"), 3, 3)])
	var sim := CombatSim.new(s)
	while sim.tick < 40:
		sim.step()
	var shot: PackedInt32Array = _first_event(sim, CombatSim.Ev.ATTACK, 0)
	assert_eq(shot[0], 31)
	# Damage taken = 67 x 100 / (100 + 25) = 53.
	var ev: PackedInt32Array = sim.events
	var found: bool = false
	for i: int in range(0, ev.size(), 5):
		if ev[i + 1] == CombatSim.Ev.DAMAGE and ev[i + 4] == 0:
			assert_eq(ev[i + 3], 53)
			found = true
			break
	assert_true(found)


func test_overtime_adds_half() -> void:
	var sim := CombatSim.new(K.setup([K.place(K.unit(&"squire"), 1, 4)], [K.place(K.enemy(&"footman"), 1, 0)]))
	sim.tick = 499
	assert_eq(sim._damage_now(100), 100)
	sim.tick = 500
	assert_eq(sim._damage_now(100), 150)


func test_no_enemies_is_a_win() -> void:
	var r: FightResult = CombatSim.new(K.setup([K.place(K.unit(&"squire"), 1, 4)], [])).run()
	assert_eq(r.outcome, FightResult.Outcome.WIN)
	assert_eq(r.ticks, 1)


func test_no_units_is_a_loss() -> void:
	var r: FightResult = CombatSim.new(K.setup([], [K.place(K.enemy(&"footman"), 1, 0)])).run()
	assert_eq(r.outcome, FightResult.Outcome.LOSS_WIPED)
	assert_eq(r.threat_alive, 1)


func test_time_runs_out() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 0, 4)], [K.place(K.enemy(&"footman"), 6, 0)])
	s.config = s.config.duplicate()
	s.config.max_ticks = 5
	var r: FightResult = CombatSim.new(s).run()
	assert_eq(r.outcome, FightResult.Outcome.LOSS_TIME)
	assert_eq(r.ticks, 5)


func test_last_team_standing_wins() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"shield_captain"), 3, 4, 3)], [K.place(K.enemy(&"footman"), 3, 3)])
	var r: FightResult = CombatSim.new(s).run()
	assert_eq(r.outcome, FightResult.Outcome.WIN)
	assert_eq(r.units_alive, 1)


func test_knight_trait_gives_armor_to_knights_only() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 1, 4), K.place(K.unit(&"shield_captain"), 2, 4), K.place(K.unit(&"bowman"), 3, 6)], [])
	var sim := CombatSim.new(s)
	assert_eq(sim.trait_tiers.get(&"knight", -1), 0)
	assert_eq(sim.units[0].armor, 45 + 20)
	assert_eq(sim.units[2].armor, 25, "the Bowman is not a Knight")


func test_copies_count_once_for_traits() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 1, 4), K.place(K.unit(&"squire"), 2, 4)], [])
	var sim := CombatSim.new(s)
	assert_eq(sim.trait_counts[&"knight"], 1)
	assert_false(sim.trait_tiers.has(&"knight"))


func test_royal_guard_takes_less_damage_next_to_another_royal_guard() -> void:
	# Squire + Gate Warden = 2 Royal Guard: first bonus (15% less damage when next to each other).
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 2, 6), K.place(K.unit(&"gate_warden"), 3, 6)], [])
	var sim := CombatSim.new(s)
	var sq: CombatUnit = sim.units[0]
	assert_eq(sq.data.id, &"squire")
	assert_eq(sq.ally_cut_pm, 150)
	sim._hit(-1, sq.id, 1000, true)
	sim._apply_hits()
	assert_eq(sq.max_hp - sq.hp, 850)


func test_royal_guard_alone_takes_full_damage() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 0, 4), K.place(K.unit(&"gate_warden"), 6, 7)], [])
	var sim := CombatSim.new(s)
	var sq: CombatUnit = sim.units[0]
	sim._hit(-1, sq.id, 1000, true)
	sim._apply_hits()
	assert_eq(sq.max_hp - sq.hp, 1000)


func test_shield_soaks_damage() -> void:
	var sim := CombatSim.new(K.setup([K.place(K.unit(&"squire"), 1, 4)], [K.place(K.enemy(&"footman"), 1, 0)]))
	var u: CombatUnit = sim.units[0]
	u.shield = 50
	u.shield_until = 100
	sim._hit(-1, u.id, 80, true)
	sim._apply_hits()
	assert_eq(u.max_hp - u.hp, 30)
	assert_eq(u.shield, 0)


func test_mana_fills_and_ability_casts() -> void:
	# A 3-star Squire holds the Brute while the Bowman (id 1) fills its mana: 60 mana = 6 attacks.
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 3, 4, 3), K.place(K.unit(&"bowman"), 3, 6)], [K.place(K.enemy(&"brute"), 3, 3, 3)])
	var sim := CombatSim.new(s)
	while not sim.is_over() and sim.tick < 400:
		sim.step()
	assert_gt(_first_event(sim, CombatSim.Ev.CAST, 1).size(), 0, "the Bowman cast Aimed Shot")
