## G3 part 1: castle states + Breach, boss signature rules (and Malgrave's Level 4 rule), elites x2 (GDD §3, §4, §6).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")

var cs: ContentSet
var dc: DayContent


func before_all() -> void:
	cs = K.run1()
	dc = load("res://data/day_content.tres")


func _boss(id: StringName) -> UnitData:
	for b: UnitData in cs.boss_templates:
		if b.id == id:
			return b
	return null


func _fight(player: Array[UnitPlacement], enemies: Array[UnitPlacement], rules: Array[int]) -> CombatSim:
	var s := FightSetup.new()
	s.config = cs.config
	s.player = player
	s.enemies = enemies
	s.rng_seed = 42
	s.is_boss = true
	s.record_events = true
	s.boss_rules = PackedInt32Array(rules)
	return CombatSim.new(s)


# ---------------------------------------------------------------- castle states

func test_castle_states_by_percent() -> void:
	assert_eq(CastleState.state_of(40, 40), CastleState.State.STRONG)
	assert_eq(CastleState.state_of(30, 40), CastleState.State.STRONG, "75% is Strong")
	assert_eq(CastleState.state_of(29, 40), CastleState.State.DAMAGED)
	assert_eq(CastleState.state_of(16, 40), CastleState.State.DAMAGED, "40% is Damaged")
	assert_eq(CastleState.state_of(15, 40), CastleState.State.BREACHED, "37.5% rounds down to 37%: Breached")
	assert_eq(CastleState.state_of(14, 40), CastleState.State.BREACHED, "35% is Breached")
	assert_eq(CastleState.state_of(18, 50), CastleState.State.BREACHED, "36% with Walls")


func _day_after_night(castle: int) -> DayState:
	var p := Profile.new()
	p.runs_started = 1
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	r.night = 2
	r.phase = RunState.Phase.DAY
	r.castle_health = castle
	r.dawn_state = CastleState.state_of(castle, r.castle_max)
	r.gold = 40
	return DayState.new(r)


func test_breach_heal_is_cheap_and_strong_once() -> void:
	var d: DayState = _day_after_night(12)
	assert_true(d.breached())
	assert_eq(d.heal_price(0), 3)
	assert_eq(d.heal_price(1), d.run.heal_prices()[1], "the 2nd Heal is the normal 2nd price")
	var before: int = d.castle_now()
	assert_true(d.buy(DayState.ROW_HEAL))
	assert_eq(d.castle_now(), before + 8, "first Heal while Breached heals +8")
	assert_true(d.buy(DayState.ROW_HEAL))
	assert_eq(d.castle_now(), before + 8 + 6)


func test_breach_makes_the_partner_rested_for_free() -> void:
	var d: DayState = _day_after_night(12)
	assert_true(d.is_rested())
	assert_eq(d.night_options().partner_start_mana, dc.config.rested_mana)
	var ok: DayState = _day_after_night(35)
	assert_false(ok.breached())
	assert_false(ok.is_rested())
	assert_eq(ok.heal_price(0), ok.run.heal_prices()[0])


func test_dawn_state_is_set_at_night_end_and_saved() -> void:
	var d: DayState = _day_after_night(12)
	var back: RunState = RunState.from_dict(cs, dc, d.run.to_dict())
	assert_eq(back.dawn_state, CastleState.State.BREACHED)
	assert_eq(d.dawn_card()["castle_state"], "Breached")


# ---------------------------------------------------------------- boss rules

func test_brannoc_charges_the_starting_front_row() -> void:
	var b: UnitData = _boss(&"brannoc_the_ram")
	assert_eq(b.boss_rule, UnitData.BossRule.RAM_CHARGE)
	var front := K.place(K.r1(&"knight_commander"), 2, Hex.PLAYER_FIRST_ROW)
	var back := K.place(K.r1(&"court_mage"), 3, Hex.BACK_ROW)
	var boss := UnitPlacement.new(b, 1, K.h(3, 0))
	boss.stat_cost = 5
	var sim: CombatSim = _fight([front, back], [boss], [UnitData.BossRule.RAM_CHARGE])
	while sim.tick < cs.config.boss_charge_tick - 1 and not sim.is_over():
		sim.step()
	var hp_front: int = sim.units[0].hp
	var hp_back: int = sim.units[1].hp
	sim.step()
	assert_lt(sim.units[0].hp, hp_front, "front row is hit")
	assert_gt(sim.units[0].stun_ticks, 0, "and stunned")
	assert_eq(sim.units[1].stun_ticks, 0, "the back row is not stunned")
	assert_true(sim.units[1].hp <= hp_back)
	assert_eq(CombatSim.ram_targets([front, back]).size(), 1)


func test_vex_jumps_the_highest_cost_unit() -> void:
	var b: UnitData = _boss(&"vex_the_night_hunter")
	assert_eq(b.boss_rule, UnitData.BossRule.NIGHT_JUMP)
	var cheap := K.place(K.r1(&"knight_commander"), 1, Hex.PLAYER_FIRST_ROW)
	var dear: UnitData = null
	for u: UnitData in cs.units:
		if dear == null or u.cost > dear.cost:
			dear = u
	var big := K.place(dear, 5, Hex.BACK_ROW)
	var boss := UnitPlacement.new(b, 1, K.h(3, 0))
	var sim: CombatSim = _fight([cheap, big], [boss], [UnitData.BossRule.NIGHT_JUMP])
	while sim.tick < cs.config.boss_jump_tick and not sim.is_over():
		sim.step()
	var vex: CombatUnit = sim.units[2]
	assert_eq(Hex.distance(vex.hex, sim.units[1].hex), 1, "Vex lands next to the highest-cost unit")


func test_malgrave_shields_his_lowest_health_unit() -> void:
	var b: UnitData = _boss(&"lord_malgrave")
	assert_eq(b.boss_rule, UnitData.BossRule.DARK_SHIELD)
	var me := K.place(K.r1(&"knight_commander"), 3, Hex.BACK_ROW)
	var boss := UnitPlacement.new(b, 1, K.h(3, 0))
	var grunt := UnitPlacement.new(cs.enemy_templates[0], 1, K.h(0, 0))
	var sim: CombatSim = _fight([me], [boss, grunt], [UnitData.BossRule.DARK_SHIELD])
	while sim.tick < cs.config.boss_shield_every and not sim.is_over():
		sim.step()
	var lowest: CombatUnit = sim.units[1] if sim.units[1].hp <= sim.units[2].hp else sim.units[2]
	assert_gt(lowest.shield, 0, "his lowest-health unit got a shield")


func test_level_4_gives_malgrave_the_other_night_2_rule() -> void:
	var o := NightOptions.new()
	o.run_seed = 12
	o.night = 4
	o.start_level = 5
	o.start_gold = 30
	o.partner = &"knight_commander"
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	var ns := NightState.new(cs, o)
	assert_eq(ns.boss_rules(), PackedInt32Array([UnitData.BossRule.DARK_SHIELD]), "Normal: one rule")
	o.boss_double_rule = true
	var ns4 := NightState.new(cs, o)
	var rules: PackedInt32Array = ns4.boss_rules()
	assert_eq(rules.size(), 2)
	o.night = 2
	var met: UnitData = NightState.new(cs, o).boss
	assert_ne(rules[1], met.boss_rule, "the night-2 boss you did not meet")
	var p := Profile.new()
	p.runs_started = 4
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	MetaRules.set_difficulty(r.meta_content(), r, 4, false)
	assert_true(r.night_options().boss_double_rule)


# ---------------------------------------------------------------- elites x2

func test_elites_carry_the_enemy_type_rule_twice() -> void:
	var e: UnitData = cs.elite_templates[0]
	var one := UnitPlacement.new(e, 1, K.h(2, 0))
	var two := UnitPlacement.new(e, 1, K.h(4, 0))
	two.rule_x = 2
	var s := FightSetup.new()
	s.config = cs.config
	s.player = [K.place(K.r1(&"knight_commander"), 3, Hex.BACK_ROW)]
	s.enemies = [one, two]
	s.enemy_type = cs.enemy_type_by_id(&"engineers")
	s.rng_seed = 1
	var sim := CombatSim.new(s)
	var a: CombatUnit = sim.units[1]
	var b: CombatUnit = sim.units[2]
	assert_eq(b.armor - a.armor, s.enemy_type.armor_bonus, "+20 armor twice")
	assert_lt(b.attack_speed, a.attack_speed, "-10% attack speed twice")


func test_waves_mark_elites_x2_but_not_on_run_1_night_1() -> void:
	var inputs := WaveGenerator.BudgetInputs.new()
	var w: Array[UnitPlacement] = WaveGenerator.generate(cs, 3, 7, 5, inputs, WaveGenerator.FightKind.ELITE, 1)
	var marked: int = 0
	for p: UnitPlacement in w:
		marked += 1 if p.rule_x == 2 else 0
	assert_eq(marked, 1)
	inputs.elite_rule_x = 1
	w = WaveGenerator.generate(cs, 1, 6, 5, inputs, WaveGenerator.FightKind.ELITE, 1)
	for p: UnitPlacement in w:
		assert_eq(p.rule_x, 1)
