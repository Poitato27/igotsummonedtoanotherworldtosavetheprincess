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


# ---------------------------------------------------------------- G3 part 2: relics

func _run2(open_all: bool = true) -> RunState:
	var p := Profile.new()
	p.runs_started = 2
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 777)
	if open_all:
		r.closed = PackedStringArray()
	return r


func test_offer_from_run_2_has_a_buy_relic_and_never_a_held_one() -> void:
	for seed: int in 20:
		var r: RunState = _run2()
		r.run_seed = 1000 + seed
		r.relics.assign([&"battle_standard"])
		r.offer_relics()
		assert_eq(r.relic_choices.size(), 3)
		var buys: int = 0
		var simple: int = 0
		for c: StringName in r.relic_choices:
			var rel: RelicData = dc.relic(c)
			assert_true(rel.enabled, String(c))
			assert_ne(c, &"battle_standard", "never a held relic")
			buys += 1 if rel.buy else 0
			simple += 1 if rel.run_1 else 0
		assert_gte(buys, 1, "a buy relic in every offer from run 2")
		assert_lte(simple, 1, "at most 1 of relics 1-4 while 2+ relics 5-11 are open")


func test_passed_relics_come_back_only_to_fill() -> void:
	var r: RunState = _run2()
	r.offer_relics()
	var first: Array[StringName] = r.relic_choices.duplicate()
	var pick: StringName = first[0]
	r.pick_relic(pick)
	if not r.relic_choices.is_empty():
		r.pick_relic(r.relic_choices[0])
	for c: StringName in first:
		if c != pick:
			assert_true(r.relics_passed.has(c), "%s counts as passed" % c)
	r.offer_relics()
	for c: StringName in r.relic_choices:
		assert_false(r.relics_passed.has(c), "fresh relics fill the offer first")


func test_empty_relic_pick_gives_5_gold() -> void:
	var r: RunState = _run2()
	for rel: RelicData in dc.relics:
		r.relics.append(rel.id)
	var before: int = r.gold
	r.offer_relics()
	assert_true(r.relic_choices.is_empty())
	assert_true(r.relic_gold_note)
	assert_eq(r.gold, before + 5, "No new relic tonight: +5 gold")


func test_fewer_relics_than_the_offer_shows_all_that_can() -> void:
	var r: RunState = _run2()
	for rel: RelicData in dc.relics:
		if rel.id != &"old_bell" and rel.id != &"iron_wall":
			r.relics.append(rel.id)
	r.offer_relics()
	assert_eq(r.relic_choices.size(), 2)


func test_crest_is_picked_with_a_trait_and_blocks_its_night_effect() -> void:
	var r: RunState = _run2()
	r.relic_choices.assign([&"crest", &"old_bell", &"iron_wall"])
	assert_true(r.pick_relic(&"crest"))
	assert_false(r.relic_choices.is_empty(), "then pick a trait")
	for c: StringName in r.relic_choices:
		var tid: StringName = RelicData.choice_trait(c)
		var n: int = 0
		for u: UnitData in r.unit_pool():
			n += 1 if u.has_trait(tid) else 0
		assert_gte(n, 4, "Crest traits have 4+ units")
	var choice: StringName = r.relic_choices[0]
	assert_true(r.pick_relic(choice))
	assert_true(r.relics.has(&"crest"))
	assert_eq(r.crest_trait, RelicData.choice_trait(choice))
	r.night = 2
	var o: NightOptions = r.night_options()
	assert_eq(o.relic_crest_trait, r.crest_trait)
	for e: NightEffectData in NightState.legal_night_effects(cs, o, null):
		assert_ne(e.buff_trait, r.crest_trait, "Crest's trait never rolls as a Night Effect")
	var ns := NightState.new(cs, NightOptions.from_dict(o.to_dict()))
	assert_true(ns.buffs.has_trait_bonus(r.crest_trait), "+1 every night")


func _night_with(relics: Array[StringName]) -> NightState:
	var r: RunState = _run2()
	r.relics.assign(relics)
	return NightState.new(cs, NightOptions.from_dict(r.night_options().to_dict()))


func test_iron_wall_and_field_medic_on_placements() -> void:
	var ns: NightState = _night_with([&"iron_wall", &"field_medic"])
	ns.board.clear()
	var front := ns._new_unit(cs.unit_by_id(&"knight_commander"), 1)
	ns._put(front, NightState.Zone.BOARD, K.h(2, Hex.PLAYER_FIRST_ROW))
	var back := ns._new_unit(cs.unit_by_id(&"court_mage"), 1)
	ns._put(back, NightState.Zone.BOARD, K.h(3, Hex.BACK_ROW))
	for p: UnitPlacement in ns.placements():
		if p.data.id == &"knight_commander":
			assert_eq(p.taken_pm, 900, "front row takes 10% less")
		else:
			assert_eq(p.taken_pm, 1000, "back row: no Iron Wall")
		assert_eq(p.first_heal_x, 2 if p.data.has_trait(&"cleric") else 1, "Field Medic: Clerics only")


func test_iron_wall_cuts_damage_in_a_fight() -> void:
	var hp_left: Array[int] = []
	for taken: int in [1000, 900]:
		var me := K.place(K.r1(&"knight_commander"), 2, Hex.PLAYER_FIRST_ROW)
		me.taken_pm = taken
		var foe := UnitPlacement.new(cs.enemy_templates[0], 1, K.h(2, 0))
		var s := FightSetup.new()
		s.config = cs.config
		s.player = [me] as Array[UnitPlacement]
		s.enemies = [foe] as Array[UnitPlacement]
		s.rng_seed = 5
		var sim := CombatSim.new(s)
		for i: int in 200:
			sim.step()
		hp_left.append(sim.units[0].hp)
	assert_gt(hp_left[1], hp_left[0], "Iron Wall keeps more health")


func test_rank_and_file_counts_different_1_costs() -> void:
	var ns: NightState = _night_with([&"rank_and_file"])
	ns.board.clear()
	var ones: Array[UnitData] = []
	for u: UnitData in cs.units:
		if u.cost == 1 and ones.size() < 3:
			ones.append(u)
	assert_eq(ones.size(), 3)
	var col: int = 0
	for d: UnitData in ones:
		ns._put(ns._new_unit(d, 1), NightState.Zone.BOARD, K.h(col, Hex.PLAYER_FIRST_ROW))
		col += 1
	# A second copy of the same unit doesn't count again.
	ns._put(ns._new_unit(ones[0], 1), NightState.Zone.BOARD, K.h(col, Hex.PLAYER_FIRST_ROW))
	for p: UnitPlacement in ns.placements():
		assert_eq(p.bonus(Stat.Kind.HEALTH), 60, "3 different 1-costs: +6% health")


# ---------------------------------------------------------------- G3 part 2: last night's units

func _night2_shop(back: PackedStringArray) -> NightState:
	var r: RunState = _run2()
	r.night = 2
	r.back_units = back
	return NightState.new(cs, NightOptions.from_dict(r.night_options().to_dict()))


func test_last_nights_units_fill_slots_4_and_5_only() -> void:
	var plain: NightState = _night2_shop(PackedStringArray())
	var back := PackedStringArray()
	for u: UnitData in plain.tonight:
		if u.cost <= 2 and back.size() < 4:
			back.append(String(u.id))
	back.append("knight_commander")   # the partner never comes back this way
	var ns: NightState = _night2_shop(back)
	for i: int in 3:
		assert_eq(ns.shop[i], plain.shop[i], "slots 1-3 keep the shop stream's roll")
		assert_false(ns.shop_back[i])
	for i: int in [3, 4]:
		assert_true(ns.shop_back[i], "slot %d is one of last night's units" % (i + 1))
		assert_true(back.has(String(ns.shop[i].id)))
		assert_ne(ns.shop[i].id, &"knight_commander")
	assert_ne(ns.shop[3], ns.shop[4], "2 different units")


func test_last_nights_units_need_shop_odds_and_skip_night_1() -> void:
	var r: RunState = _run2()
	r.back_units = PackedStringArray(["court_mage"])
	var n1 := NightState.new(cs, NightOptions.from_dict(r.night_options().to_dict()))
	for b: bool in n1.shop_back:
		assert_false(b, "night 1 has no last night")
	var ns: NightState = _night2_shop(PackedStringArray(["royal_champion"]))
	var cost: int = cs.unit_by_id(&"royal_champion").cost
	if ns.odds(ns.level())[cost - 1] <= 0:
		for b: bool in ns.shop_back:
			assert_false(b, "no odds for its cost at this level: it doesn't come back")
	else:
		pass_test("royal_champion has odds at this level")


# ---------------------------------------------------------------- G3 part 4: her asks

func test_asks_roll_from_run_3_never_twice_max_4() -> void:
	var p := Profile.new()
	p.runs_started = 1
	var r2: RunState = RunState.start(cs, dc, p, &"knight_commander", 55)
	assert_eq(r2.night_options().ask, 0, "no asks before run 3")
	p.runs_started = 2
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 55)
	var seen: Array[int] = []
	for n: int in range(1, 6):
		r.night = n
		var a: int = r.night_options().ask
		if n <= 4:
			assert_ne(a, 0, "an ask every night")
			assert_false(seen.has(a), "never the same twice")
			seen.append(a)
			r.asks_used.append(a)
		else:
			assert_eq(a, 0, "max 4 a run")
	assert_false(AskRules.text(seen[0], cs.unit_by_id(&"knight_commander")).is_empty())


func _ask_night(ask: int) -> NightState:
	var o: NightOptions = NightOptions.setup(0)
	o.run_seed = 99
	o.partner = &"knight_commander"
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	o.ask = ask
	return NightState.new(cs, o)


func _won(partner_alive: bool) -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	r.partner_alive = partner_alive
	return r


func test_ask_checks() -> void:
	var ns: NightState = _ask_night(AskRules.Ask.SHE_STANDS)
	ns.results.append(_won(false))
	assert_false(AskRules.check(AskRules.Ask.SHE_STANDS, ns, 0), "she fell")
	ns.results.append(_won(true))
	assert_true(AskRules.check(AskRules.Ask.SHE_STANDS, ns, 1))
	# Row: Isolde is melee -> front row.
	ns.fight_partner_rows = PackedInt32Array([Hex.BACK_ROW, Hex.PLAYER_FIRST_ROW])
	assert_false(AskRules.check(AskRules.Ask.ROW, ns, 0))
	assert_true(AskRules.check(AskRules.Ask.ROW, ns, 1))
	# Clean half: no loss up to Midnight.
	var m: int = ns.midnight_after()
	var cn: NightState = _ask_night(AskRules.Ask.CLEAN_HALF)
	for i: int in m:
		cn.results.append(_won(true))
	assert_true(AskRules.check(AskRules.Ask.CLEAN_HALF, cn, m - 1))
	cn.results[0].outcome = FightResult.Outcome.LOSS_WIPED
	assert_false(AskRules.check(AskRules.Ask.CLEAN_HALF, cn, m - 1))
	# Big fight: only the last fight.
	var bn: NightState = _ask_night(AskRules.Ask.BIG_FIGHT)
	for i: int in bn.fights:
		bn.results.append(_won(true))
	assert_false(AskRules.check(AskRules.Ask.BIG_FIGHT, bn, 0))
	assert_true(AskRules.check(AskRules.Ask.BIG_FIGHT, bn, bn.fights - 1))


func test_partner_alive_is_in_the_fight_result() -> void:
	var me := K.place(K.r1(&"knight_commander"), 2, Hex.PLAYER_FIRST_ROW, 3)
	me.is_partner = true
	var foe := UnitPlacement.new(cs.enemy_templates[0], 1, K.h(2, 0))
	var s := FightSetup.new()
	s.config = cs.config
	s.player = [me] as Array[UnitPlacement]
	s.enemies = [foe] as Array[UnitPlacement]
	s.rng_seed = 5
	var r: FightResult = CombatSim.new(s).run()
	assert_true(r.won())
	assert_true(r.partner_alive)


func test_ask_done_gives_5_bond() -> void:
	var p := Profile.new()
	p.runs_started = 2
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 55)
	var o: NightOptions = r.night_options()
	var ns := NightState.new(cs, NightOptions.from_dict(o.to_dict()))
	ns.ask_done_fight = 0
	var before: int = r.bond_this_run(&"knight_commander")
	r.finish_night(ns)
	assert_eq(r.asks_done, 1)
	assert_eq(r.asks_used.size(), 1)
	assert_gte(r.bond_this_run(&"knight_commander"), before + AskRules.BOND)


# ---------------------------------------------------------------- G3 part 5

func test_formation_memory_puts_units_back_on_last_nights_hexes() -> void:
	var o: NightOptions = NightOptions.setup(0)
	o.run_seed = 99
	o.partner = &"knight_commander"
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	var ranged: UnitData = null
	for u: UnitData in cs.units:
		if u.is_ranged() and u.id != &"knight_commander":
			ranged = u
			break
	var spot: int = Hex.index(Vector2i(6, Hex.BACK_ROW))
	o.formation = PackedStringArray(["%d:%d:%d" % [spot, NightState.role_group(ranged), ranged.cost]])
	var ns := NightState.new(cs, o)
	assert_eq(ns._auto_spot(ranged), [NightState.Zone.BOARD, spot], "same role group: last night's hex")
	ns.fight = 2
	assert_ne(ns._auto_spot(ranged), [NightState.Zone.BOARD, spot], "first prep only")


func test_held_strong_badge() -> void:
	var r: RunState = _run2()
	r.won = true
	assert_eq(r.run_badge(), "Held Strong")
	r.always_strong = false
	r.bare = true
	assert_eq(r.run_badge(), "Bare")
	r.won = false
	r.bare = false
	assert_eq(r.run_badge(), "")


func test_story_help_offer() -> void:
	var p := Profile.new()
	p.runs_started = 1
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 5)
	r.won = false
	var ds: GDScript = load("res://scenes/day/day_screen.gd")
	assert_true(ds.story_offer(r, p), "lost run 1, no win yet")
	p.runs_won = 1
	assert_false(ds.story_offer(r, p), "not after your first win")


func test_reading_time_rule() -> void:
	assert_eq(ReadingTime.words("[center][b]Victory[/b][/center]\n+7 gold"), 3)
	assert_almost_eq(ReadingTime.seconds("Victory", 2.0), 2.0, 0.001, "short text: its timer")
	var long_text: String = "one two three four five six seven eight nine ten"
	assert_almost_eq(ReadingTime.seconds(long_text, 2.0), 4.0, 0.001, "1 s + 0.3 s x 10 words")
