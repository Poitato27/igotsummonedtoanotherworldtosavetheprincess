## GDD §3/§4 night rules: tonight's units, waves and big fights, Night Effects, enemy types,
## Midnight Bonus, the buff limit and the 10th bench slot.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func test_tonights_units_run1_is_17_with_a_partner() -> void:
	for p: UnitData in K.run1().romance_options():
		var ns: NightState = K.night(0, 5, p.id)
		assert_eq(ns.tonight.size(), 17, String(p.id))
		var want := PackedInt32Array(ns.cfg.tonight_by_cost)
		want[p.cost - 1] -= 1
		assert_eq(ns.tonight_counts, want, "her slot comes out of her cost tier")
		assert_false(ns.tonight.has(p))


func test_guarantees_hold_on_small_unlock_sets() -> void:
	# With more units than slots the guarantees matter. Use a doubled roster (ids made unique).
	var cs: ContentSet = K.run1()
	var cfg: EconomyConfig = cs.config
	var pool: Array[UnitData] = []
	for u: UnitData in cs.units:
		pool.append(u)
		var twin: UnitData = u.duplicate()
		twin.id = StringName(String(u.id) + "_b")
		twin.romance_no = 0
		pool.append(twin)
	for p: UnitData in cs.romance_options():
		for i: int in 200:
			var rng := Pcg32.new(i, 1)
			var list: Array[UnitData] = TonightsUnits.pick(cfg, pool, p, &"knight", rng)
			assert_eq(list.size(), 17)
			var h3: int = 0
			var h3_cheap: int = 0
			var kn: int = 0
			var kn_cheap: int = 0
			for u: UnitData in list:
				if u.has_trait(p.heart3_trait.id):
					h3 += 1
					h3_cheap += 1 if u.cost <= 2 else 0
				if u.has_trait(&"knight"):
					kn += 1
					kn_cheap += 1 if u.cost <= 2 else 0
			assert_true(h3 >= 3 and h3_cheap >= 1, "%s: Heart 3 trait guarantee (roll %d)" % [p.id, i])
			assert_true(kn >= 3 and kn_cheap >= 2, "%s: buffed trait guarantee (roll %d)" % [p.id, i])
			if h3 < 3 or kn < 3:
				return


func test_waves_big_fight_and_mid_elite() -> void:
	var ns: NightState = K.night(1, 3)   # night 2, 7 fights
	assert_eq(ns.fights, 7)
	var elites: Array[int] = []
	for f: int in range(1, 8):
		var n: int = 0
		for p: UnitPlacement in ns.waves[f - 1]:
			if p.data.threat > 1:
				n += 1
		elites.append(n)
	assert_eq(elites[6], 1, "the big fight has an elite")
	assert_eq(elites[4], 1, "from night 2: 1 elite in fight ceil(F/2) + 1 = 5")
	assert_eq(elites[0] + elites[1] + elites[2] + elites[3] + elites[5], 0)
	ns.fight = 7
	assert_true(ns.is_big_fight())


func test_wave_budget_includes_the_partner() -> void:
	var ns: NightState = K.night(0, 3)
	var cfg: EconomyConfig = ns.cfg
	for f: int in range(1, ns.fights):
		var v: int = WaveGenerator.wave_value(ns.waves[f - 1])
		var inp := WaveGenerator.BudgetInputs.new()
		inp.partner_star = 1
		assert_lte(v, WaveGenerator.final_budget(cfg, 1, f, WaveGenerator.FightKind.NORMAL, inp), "fight %d stays in budget (+3 for a 1-star partner)" % f)
		assert_lte(ns.waves[f - 1].size(), cfg.max_enemies(1, f))


func test_stake_shows_the_castle_damage() -> void:
	var ns: NightState = K.night(0, 3)
	assert_eq(ns.stake(), 1 + ns.wave().size())
	ns.fight = ns.fights
	var threat: int = 0
	for p: UnitPlacement in ns.wave():
		threat += p.data.threat
	assert_eq(ns.stake(), 2 + threat, "big fight: 2N + threat")


func test_night_1_has_no_night_effect_and_run_1_night_1_is_shieldwall() -> void:
	var o := NightOptions.setup(0)
	o.night_effect = NightOptions.ROLL
	o.enemy_type = NightOptions.ROLL
	o.run_number = 1
	for s: int in 30:
		o.run_seed = s
		var ns := NightState.new(K.run1(), o)
		assert_null(ns.night_effect)
		assert_eq(ns.enemy_type.id, &"shieldwall")


func test_rolled_night_effects_are_legal() -> void:
	var cs: ContentSet = K.run1()
	var active: Dictionary[StringName, bool] = TonightsUnits.active_traits(cs.units)
	for p: UnitData in cs.romance_options():
		for s: int in 200:
			var o := NightOptions.setup(1)
			o.run_number = 3
			o.run_seed = s
			o.partner = p.id
			var e: NightEffectData = NightState.roll_night_effect(cs, o, p, Pcg32.new(s, 4))
			if e == null:
				continue
			assert_true(active.has(e.buff_trait), "buffed trait is active")
			assert_false(p.has_trait(e.nerf_trait), "never nerfs the partner's traits")


func test_enemy_type_never_counters_the_buff() -> void:
	for s: int in 100:
		var o := NightOptions.setup(1)
		o.run_seed = s
		o.night_effect = &"hunters_moon"
		o.enemy_type = NightOptions.ROLL
		var ns := NightState.new(K.run1(), o)
		assert_false(ns.enemy_type.counter_tags.has(&"archer"), "Archer buff: no Raiders or Ambushers")


func test_night_effect_stat_buff_and_count_buff() -> void:
	var ns: NightState = K.night(1, 3, &"knight_commander", &"iron_rain")
	var p: UnitPlacement = ns.placements()[0]
	assert_eq(p.bonus(Stat.Kind.ARMOR), 150, "Iron Rain: Knights +15% armor")
	var ns2: NightState = K.night(2, 3, &"royal_physician", &"holy_night")
	assert_eq(ns2.buffs.trait_count.get(&"cleric", 0), 1, "Holy Night: +1 Cleric")
	assert_eq(ns2.make_setup(false).trait_bonus.get(&"cleric", 0), 1)
	assert_false(ns2.buffs.add_trait_count(&"cleric", "test"), "Already +1 tonight")


func test_no_nerfs_on_runs_1_and_2() -> void:
	var ns: NightState = K.night(1, 3, &"court_mage", &"iron_rain")
	ns.opts.run_number = 2
	var p: UnitPlacement = ns.placements()[0]
	assert_eq(p.bonus(Stat.Kind.BURN), 0, "Iron Rain's Flame nerf is off on run 2")
	var o := NightOptions.setup(1)
	o.run_number = 3
	o.partner = &"court_mage"
	o.night_effect = &"iron_rain"
	var ns3 := NightState.new(K.run1(), o)
	assert_eq(ns3.placements()[0].bonus(Stat.Kind.BURN), -150, "run 3: -15% burn")


func test_buff_limit_cuts_at_30_percent_then_nerfs() -> void:
	var b := NightBuffs.new(K.run1().config)
	var d: UnitData = K.r1(&"royal_champion")
	b.add_stat(NightBuffs.Who.TRAIT, &"royal_guard", Stat.Kind.HEALTH, 150, true, "King Rides Out")
	b.add_stat(NightBuffs.Who.UNIT, &"7", Stat.Kind.HEALTH, 250, true, "Midnight Bonus")
	b.add_stat(NightBuffs.Who.TRAIT, &"royal_guard", Stat.Kind.HEALTH, -150, false, "nerf")
	assert_eq(b.unit_bonus(d, 7)[Stat.Kind.HEALTH], 300 - 150, "+40% is cut to +30%, then the nerf")
	assert_eq(b.unit_bonus(d, 8)[Stat.Kind.HEALTH], 0, "the unit bonus is only for unit 7")


func test_midnight_bonus_after_fight_ceil_f_half() -> void:
	for s: int in 12:
		var ns: NightState = K.night(s % 3, 100 + s)
		var at: int = -1
		while not ns.is_over():
			var setup: FightSetup = ns.ready_up()
			ns.finish_fight(CombatSim.new(setup).run())
			if ns.midnight != null:
				assert_eq(at, -1, "only one Midnight Bonus a night")
				at = ns.fight - 1
				assert_true(ns.midnight.enabled)
				assert_ne(ns.midnight_text, "")
		if not ns.castle.is_fallen() or at != -1:
			assert_eq(at, (ns.fights + 1) >> 1)
		assert_eq(ns.opts.used_midnight.size(), 1 if at != -1 else 0)


func test_midnight_never_repeats_in_a_run() -> void:
	var ns: NightState = K.night(0, 3)
	var all: int = ns.legal_midnight().size()
	ns.opts.used_midnight.append(ns.legal_midnight()[0].id)
	assert_eq(ns.legal_midnight().size(), all - 1)


func test_midnight_pick_card_is_off_until_m4() -> void:
	var ns: NightState = K.night(0, 3)
	for m: MidnightBonusData in ns.legal_midnight():
		assert_ne(m.kind, MidnightBonusData.Kind.PICK_FREE)


func test_level_bonus_not_rolled_at_level_7() -> void:
	var ns: NightState = K.night(2, 3)
	ns.fight = 5
	assert_eq(ns.level(), 7)
	for m: MidnightBonusData in ns.legal_midnight():
		assert_ne(m.kind, MidnightBonusData.Kind.LEVEL)


func test_free_unit_with_a_full_bench_uses_the_10th_slot_and_warns_once() -> void:
	var ns: NightState = K.night(0, 3)
	ns.opts.auto_place = false
	ns.gold = 99
	for id: StringName in [&"gate_spearman", &"flame_squire", &"castle_archer", &"flame_acolyte", &"gate_warden", &"shieldbearer", &"ember_archer", &"wildfire_scout", &"royal_physician"]:
		K.stock(ns, 0, id)
		assert_true(ns.buy(0))
	ns._gain_free(K.r1(&"court_mage"), 1, 1)
	assert_not_null(ns.bench[NightState.EXTRA_SLOT])
	assert_null(ns.ready_up(), "first Ready: a warning")
	var copies: int = ns.copies_left[&"court_mage"]
	assert_not_null(ns.ready_up(), "second Ready: the fight starts")
	assert_null(ns.bench[NightState.EXTRA_SLOT], "the 10th unit left for 0 gold")
	assert_eq(ns.copies_left[&"court_mage"], copies + 1, "its copy went back")
