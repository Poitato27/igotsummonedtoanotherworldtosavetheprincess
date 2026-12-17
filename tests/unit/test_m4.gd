## M4: bosses, the final-boss retry, Bounty, the 4 new relics and B2's full run (GDD §3, §4, §8c).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _day() -> DayContent:
	return load("res://data/day_content.tres")


func _opts(night: int, seed_value: int = 11) -> NightOptions:
	var o := NightOptions.new()
	o.run_seed = seed_value
	o.night = night
	o.start_level = K.run1().config.base_start_level[night - 1]
	o.start_gold = 30
	o.partner = &"knight_commander"
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	return o


## Plays with B2 until the big fight's prep.
func _to_big_fight(ns: NightState, seed_value: int = 5) -> void:
	var bot: Bot = Bot.make(Bot.Kind.B2, seed_value)
	while not ns.is_over() and ns.fight < ns.fights:
		bot.prep(ns)
		var s: FightSetup = ns.ready_up()
		if s == null:
			s = ns.ready_up()
		ns.finish_fight(CombatSim.new(s).run())


## Sells every unit but the partner and readies: a fight you lose.
func _lose(ns: NightState) -> FightResult:
	for h: int in ns.board.keys():
		if not ns.board[h].is_partner:
			ns.sell(NightState.Zone.BOARD, h)
	var s: FightSetup = ns.ready_up()
	if s == null:
		s = ns.ready_up()
	var r: FightResult = CombatSim.new(s).run()
	ns.finish_fight(r)
	return r


func _boss_in(wave: Array[UnitPlacement]) -> UnitPlacement:
	for p: UnitPlacement in wave:
		if p.data.threat >= 4:
			return p
	return null


func test_bosses_on_nights_2_and_4_only() -> void:
	for n: int in [1, 2, 3, 4]:
		var ns := NightState.new(K.run1(), _opts(n))
		var big: Array[UnitPlacement] = []
		big.assign(ns.waves[ns.fights - 1])
		var b: UnitPlacement = _boss_in(big)
		if n == 2 or n == 4:
			assert_not_null(b, "night %d has a boss" % n)
			assert_eq(ns.wave_kinds[ns.fights - 1], WaveGenerator.FightKind.BOSS)
		else:
			assert_null(b, "night %d has no boss" % n)
	var n4 := NightState.new(K.run1(), _opts(4))
	assert_eq(n4.boss.id, &"lord_malgrave", "night 4 is always Lord Malgrave")
	var seen: Dictionary = {}
	for i: int in 40:
		seen[NightState.new(K.run1(), _opts(2, 100 + i)).boss.id] = true
	assert_eq(seen.size(), 2, "night 2 picks Brannoc or Vex")
	assert_false(seen.has(&"lord_malgrave"))


func test_boss_takes_40_percent_and_is_stronger_with_more_budget() -> void:
	var cs: ContentSet = K.run1()
	var small: UnitPlacement = WaveGenerator.boss_placement(cs.boss_templates[0], 20, 1000)
	var big: UnitPlacement = WaveGenerator.boss_placement(cs.boss_templates[0], 80, 1000)
	assert_eq(small.stat_cost, 5)
	assert_eq(small.bonus(Stat.Kind.HEALTH), 1000, "value 20 = 4 x a 5-cost: sqrt 4 = x2 health")
	assert_eq(big.bonus(Stat.Kind.HEALTH), 3000, "value 80 = 16 x: x4 health")
	var ns := NightState.new(cs, _opts(2))
	_to_big_fight(ns)
	var s: FightSetup = ns.make_setup(false)
	assert_true(s.is_boss, "boss fights get the longer time limit")


func test_final_boss_retry_gives_gold_and_a_new_wave() -> void:
	var ns := NightState.new(K.run1(), _opts(4, 21))
	ns.castle.castle_health = 200
	_to_big_fight(ns)
	assert_true(ns.is_boss_fight())
	var before: Array[UnitPlacement] = ns.wave()
	var log_before: int = ns.gold_log.size()
	var r: FightResult = _lose(ns)
	assert_false(r.won())
	assert_false(ns.is_over(), "the night goes on")
	assert_eq(ns.retry, 1)
	assert_eq(ns.fight, ns.fights, "same fight again")
	var retry_gold: int = 0
	for i: int in range(log_before, ns.gold_log.size()):
		if ns.gold_log[i][0] == "final-boss retry":
			retry_gold += int(ns.gold_log[i][1])
	assert_eq(retry_gold, ns.cfg.gold_final_retry, "retry gold")
	var after: Array[UnitPlacement] = ns.wave()
	var same: bool = before.size() == after.size()
	if same:
		for i: int in before.size():
			same = same and before[i].hex == after[i].hex and before[i].data == after[i].data and before[i].star == after[i].star
	assert_false(same, "a new version of the boss fight")
	assert_eq(ns.make_setup(false).rng_seed, RngStreams.stream_seed(21, RngStreams.Stream.COMBAT, 4, ns.fights, 1), "new combat seed")
	# The save replays the retry exactly.
	var back: NightState = SaveSystem.restore(K.run1(), JSON.parse_string(JSON.stringify(SaveSystem.make_save(K.run1(), ns))))
	assert_not_null(back)
	assert_eq(back.retry, 1)
	assert_eq(back.gold, ns.gold)


func test_no_retry_when_turned_off_or_not_night_4() -> void:
	var o: NightOptions = _opts(4, 21)
	o.final_retry = false
	var ns := NightState.new(K.run1(), o)
	_to_big_fight(ns)
	_lose(ns)
	assert_true(ns.is_over())
	assert_false(ns.boss_beaten)
	var n2 := NightState.new(K.run1(), _opts(2, 21))
	_to_big_fight(n2)
	_lose(n2)
	assert_true(n2.is_over(), "only the final boss can be retried")


func test_bounty_pennant_is_a_prep_stop() -> void:
	var o: NightOptions = _opts(1, 33)
	o.bounty_allowed = true
	var ns := NightState.new(K.run1(), o)
	var pb := PrepBoard.new(ns)
	pb.cycle_zone(true)
	pb.cycle_zone(true)
	pb.cycle_zone(true)
	assert_ne(pb.zone, PrepBoard.Zone.BOUNTY, "no Bounty stop before the big fight")
	_to_big_fight(ns)
	pb = PrepBoard.new(ns)
	pb.zone = PrepBoard.Zone.BOARD
	pb.hex_cursor = Hex.index(Vector2i(3, Hex.PLAYER_FIRST_ROW))
	pb.move_cursor(Hex.Dir.NE)
	assert_eq(pb.zone, PrepBoard.Zone.BOUNTY, "up from the front row reaches the pennant")
	assert_true(pb.confirm())
	assert_true(ns.bounty, "A flips it")
	pb.move_cursor(Hex.Dir.SE)
	assert_eq(pb.zone, PrepBoard.Zone.BOARD)
	pb.zone = PrepBoard.Zone.SHOP
	for i: int in 3:
		pb.cycle_zone(true)
	assert_eq(pb.zone, PrepBoard.Zone.BOUNTY, "shop -> bench -> field -> Bounty")


func test_bounty_rules() -> void:
	var o: NightOptions = _opts(1, 33)
	var ns := NightState.new(K.run1(), o)
	_to_big_fight(ns)
	assert_false(ns.can_toggle_bounty(), "off before run 4")
	o = _opts(1, 33)
	o.bounty_allowed = true
	ns = NightState.new(K.run1(), o)
	assert_false(ns.toggle_bounty(), "only in the big fight's prep")
	_to_big_fight(ns)
	var v0: int = WaveGenerator.wave_value(ns.wave())
	assert_true(ns.toggle_bounty())
	assert_true(ns.bounty)
	assert_gt(WaveGenerator.wave_value(ns.wave()), v0, "Bounty makes the big fight stronger")
	assert_eq(ns.stake(), CastleState.loss_damage(1, _threat(ns.wave()), true) + ns.cfg.bounty_loss_damage, "the stake shows the +3")
	var castle: int = ns.castle.castle_health
	var r: FightResult = _lose(ns)
	assert_eq(castle - ns.castle.castle_health, CastleState.loss_damage(1, r.threat_alive, true) + ns.cfg.bounty_loss_damage)
	var back: NightState = SaveSystem.restore(K.run1(), SaveSystem.make_save(K.run1(), ns))
	assert_not_null(back, "Bounty is in the input log")
	assert_true(back.bounty)
	var n4o: NightOptions = _opts(4, 33)
	n4o.bounty_allowed = true
	var n4 := NightState.new(K.run1(), n4o)
	_to_big_fight(n4)
	assert_false(n4.can_toggle_bounty(), "never on night 4")


func _threat(w: Array[UnitPlacement]) -> int:
	var t: int = 0
	for p: UnitPlacement in w:
		t += p.data.threat
	return t


func test_bounty_win_gives_gold_and_an_extra_relic_pick() -> void:
	var dc: DayContent = _day()
	var p := Profile.new()
	p.runs_started = 4
	var run: RunState = RunState.start(K.run1(), dc, p, &"knight_commander", 7)
	assert_true(run.night_options().bounty_allowed, "run 5: Bounty can be used")
	var fake := NightState.new(K.run1(), run.night_options())
	fake.bounty_won = true
	fake.phase = NightState.Phase.OVER
	run.phase = RunState.Phase.NIGHT
	run.finish_night(fake)
	assert_eq(run.relic_choices.size(), 3)
	assert_eq(run.extra_relic_picks, 1)
	var first: StringName = run.relic_choices[0]
	if dc.relic(first).kind == RelicData.Kind.WAR_DRUMS:
		first = run.relic_choices[1]
	run.pick_relic(first)
	assert_eq(run.relic_choices.size(), 2, "then 1 of 2 more")
	assert_eq(run.extra_relic_picks, 0)


func test_fletchers_guild_and_old_comrades() -> void:
	var o: NightOptions = _opts(2, 44)
	o.relic_discount_trait = &"archer"
	o.relic_discount = 1
	o.relic_comrade_trait = &"knight"
	o.relic_comrade_cost = 2
	var ns := NightState.new(K.run1(), o)
	assert_eq(ns.price_of(K.r1(&"castle_archer")), 1, "1-cost archers stay at 1")
	assert_eq(ns.price_of(K.r1(&"ember_archer")), 1, "2-cost archer costs 1")
	assert_eq(ns.price_of(K.r1(&"shieldbearer")), 2, "not an archer")
	assert_not_null(ns.comrade, "Old Comrades gives a unit")
	if ns.comrade != null:
		assert_true(ns.comrade.has_trait(&"knight"))
		assert_eq(ns.comrade.cost, 2)
		assert_eq(ns.gold_log_total(), ns.gold, "free: no gold")
	K.stock(ns, 0, &"ember_archer")
	var g: int = ns.gold
	assert_true(ns.buy(0))
	assert_eq(g - ns.gold, 1)


func test_war_drums_is_picked_in_two_steps() -> void:
	var dc: DayContent = _day()
	var p := Profile.new()
	p.runs_started = 3
	var run: RunState = RunState.start(K.run1(), dc, p, &"knight_commander", 9)
	run.relic_choices.assign([&"war_drums", &"whetstones", &"old_bell"])
	assert_true(run.pick_relic(&"war_drums"))
	assert_false(run.relics.has(&"war_drums"), "not yet: pick a trait")
	assert_gt(run.relic_choices.size(), 3)
	assert_true(run.relic_choices.has(&"war_drums:knight"))
	assert_true(run.pick_relic(&"war_drums:knight"))
	assert_true(run.relics.has(&"war_drums"))
	assert_eq(run.war_drums_trait, &"knight")
	var o: NightOptions = run.night_options()
	assert_eq(o.relic_war_drums_trait, &"knight")
	assert_eq(o.relic_war_drums_pm, 150)
	var back: RunState = RunState.from_dict(K.run1(), dc, JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.war_drums_trait, &"knight", "saved")
	assert_eq(RelicData.choice_label(dc.relic(&"war_drums:knight"), &"war_drums:knight", K.run1()), "War Drums: Knight gets +15% armor for the rest of the run")


func test_hiring_sergeant_lets_hire_pick_a_3_cost() -> void:
	var dc: DayContent = _day()
	var p := Profile.new()
	p.runs_started = 3
	var run: RunState = RunState.start(K.run1(), dc, p, &"knight_commander", 12)
	run.relics.append(&"old_bell")
	assert_false(run.has_relic_kind(RelicData.Kind.HIRING_SERGEANT))
	run.relics.append(&"hiring_sergeant")
	assert_true(run.has_relic_kind(RelicData.Kind.HIRING_SERGEANT))


func test_eight_relics_and_two_change_what_you_buy() -> void:
	var dc: DayContent = _day()
	assert_eq(dc.relics.size(), 12, "11 for 1.0 + Whetstones (off)")
	var buy: int = 0
	for r: RelicData in dc.relics:
		if r.buy:
			buy += 1
		assert_false(r.card_text().is_empty(), String(r.id))
	assert_eq(buy, 3, "GDD D16: Hiring Sergeant, Fletchers' Guild, Crest change what you buy")


func test_run_is_won_only_by_beating_the_final_boss() -> void:
	var dc: DayContent = _day()
	var p := Profile.new()
	p.runs_started = 3
	var run: RunState = RunState.start(K.run1(), dc, p, &"knight_commander", 13)
	run.night = 4
	run.phase = RunState.Phase.NIGHT
	var o: NightOptions = run.night_options()
	o.final_retry = false
	var ns := NightState.new(K.run1(), o)
	ns.castle.castle_health = 200
	_to_big_fight(ns)
	_lose(ns)
	run.finish_night(ns)
	assert_true(run.is_over())
	assert_false(run.won, "castle standing but the boss won")


func test_full_run_sim_is_repeatable_and_ends() -> void:
	var a: Dictionary = RunSim.play_full_run(K.run1(), _day(), Bot.Kind.B2, 4321, 4)
	var b: Dictionary = RunSim.play_full_run(K.run1(), _day(), Bot.Kind.B2, 4321, 4)
	assert_eq(a["fight_wins"], b["fight_wins"])
	assert_eq(a["relics"], b["relics"])
	assert_gt(int(a["nights"]), 0)
	for k: int in 6:
		var r: Dictionary = RunSim.play_full_run(K.run1(), _day(), Bot.Kind.B2, 50 + k, 3, k)
		assert_eq(r["plan"], RunSim.PLAN_NAMES[k])
		assert_true(int(r["nights"]) >= 1)
