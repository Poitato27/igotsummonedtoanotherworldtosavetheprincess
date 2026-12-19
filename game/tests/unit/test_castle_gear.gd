## Gear (GDD section 5, "Gear"): on nights 1, 3, 4, 6 and 8 the elite wears a piece from tonight's enemy
## type and fights with it; a win makes it yours ("Who gets it?"), a loss sends it to the trader for the
## next dawn's buy-back. One piece per unit, a 3-slot chest, melting for 3 gold, the eight pieces in the
## fight, save and load, the bots. Gear turns on with the Armory. Fights without gear don't change.
extends GutTest


func _gear(id: StringName) -> GearData:
	return GearSet.find(id)


## One of your units at (3, 5) with a piece of gear (or none), against one enemy far away at (3, 0).
func _duel(id: StringName, gear: StringName, foe: StringName = &"tobin") -> CombatSim:
	var me := FightKit.place(id, 3, 5)
	if gear != &"":
		_gear(gear).apply(me)
	var mine: Array[UnitPlacement] = [me]
	var foes: Array[UnitPlacement] = [FightKit.place(foe, 3, 0)]
	return CombatSim.new(FightKit.setup(mine, foes, 7))


## A run on night 1 (a carrier night) with two units on the board; gear on (the Armory) unless off.
func _run(seed: int = 11, armory: bool = true) -> RunState:
	var run := RunState.new(FightKit.content(), seed, &"isolde")
	if armory:
		run.use_castle({&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1, &"armory": 1}, 2)
	run.skip_first_night()
	run.board.clear()
	run.board[FightKit.h(3, 4)] = _unit(&"hilde")
	run.board[FightKit.h(2, 7)] = _unit(&"nell")
	run.start_night()
	return run


func _win() -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	return r


func _loss() -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.LOSS_WIPED
	return r


func _unit(id: StringName, star: int = 1) -> OwnedUnit:
	var d: UnitData = FightKit.content().unit_by_id(id)
	return OwnedUnit.new(d, star, d.cost * [1, 3, 9][star - 1])


func _elite(wave: Array[UnitPlacement]) -> UnitPlacement:
	for p: UnitPlacement in wave:
		if p.rule_x == 2:
			return p
	return null


# ---------------------------------------------------------------- the set

func test_eight_pieces_two_per_enemy_type_each_a_new_verb() -> void:
	var set: GearSet = GearSet.default()
	assert_eq(set.gear.size(), 8)
	var effects: Dictionary = {}
	for et: StringName in [&"raiders", &"brutes", &"casters", &"ambushers"]:
		assert_eq(set.for_type(et).size(), 2, "%s bring 2 pieces" % et)
	for g: GearData in set.gear:
		assert_ne(g.display_name, "")
		assert_true(g.display_name.contains("'s "), "%s: the name says who it was taken from" % g.id)
		assert_ne(g.text, "")
		assert_ne(g.change_text, "")
		assert_ne(g.tally_one, "")
		assert_false(g.suits.is_empty(), "%s suits some roles" % g.id)
		assert_ne(g.effect, GearData.Effect.NONE)
		assert_false(effects.has(g.effect), "%s: each piece does its own thing" % g.id)
		effects[g.effect] = true
		assert_true(GearBadge.has_picture(g.charge), "%s has a picture" % g.id)
		assert_false(g.text.contains("%"), "%s: never a plain percent" % g.id)


func test_every_role_has_at_least_two_good_pieces() -> void:
	for r: int in UnitData.Role.size():
		var n: int = 0
		for g: GearData in GearSet.default().gear:
			if g.suits_role(r as UnitData.Role):
				n += 1
		assert_gte(n, 2, "%s" % Period.role_name(r as UnitData.Role))


# ---------------------------------------------------------------- when gear is on

func test_gear_is_on_with_the_armory_and_never_in_the_tutorial() -> void:
	assert_false(CastleGear.on(_run(11, false)), "no Armory, no gear")
	var run := _run()
	assert_true(CastleGear.on(run))
	run.gear_mode = CastleGear.FORCED_OFF
	assert_false(CastleGear.on(run))
	var plain := _run(11, false)
	plain.gear_mode = CastleGear.FORCED_ON
	assert_true(CastleGear.on(plain), "the test switch")
	var tut := TutorialRun.make(FightKit.content(), 5)
	tut.gear_mode = CastleGear.FORCED_ON
	assert_false(CastleGear.on(tut), "never in the tutorial")


func test_carriers_on_nights_1_3_4_6_and_8_only() -> void:
	var run := _run()
	var carriers: Array[int] = []
	for n: int in range(0, RunState.NIGHTS + 1):
		if CastleGear.carrier_night(run, n):
			carriers.append(n)
	assert_eq(carriers, [1, 3, 4, 6, 8] as Array[int])


func test_the_elite_wears_a_piece_of_tonights_enemy_type_picked_by_the_seed() -> void:
	var run := _run()
	var g: GearData = CastleGear.elite_piece(run, 1)
	assert_not_null(g)
	assert_eq(g.enemy_type, run.enemy_type_for(1).id)
	assert_eq(CastleGear.elite_piece(_run(), 1), g, "same seed, same piece")
	var ns: NightState = run.night_state
	assert_eq(_elite(ns.wave_for(5)).gear, g.id, "the ghost elite wears it")
	ns.fight = 5
	var s: FightSetup = ns.start_fight()
	var worn: Array[StringName] = []
	for p: UnitPlacement in s.enemies:
		if p.gear != &"":
			worn.append(p.gear)
	assert_eq(worn, [g.id] as Array[StringName], "he fights with it")
	assert_eq(_elite(_run(11, false).night_state.wave_for(5)).gear, &"", "no gear without the Armory")


func test_a_carrier_night_trims_the_elite_budget_and_pays_no_elite_gold() -> void:
	assert_lt(WaveBuilder.budget(4, 5, &"normal", true), WaveBuilder.budget(4, 5, &"normal"))
	assert_eq(WaveBuilder.budget(4, 4, &"normal", true), WaveBuilder.budget(4, 4, &"normal"), "only the elite fight")
	var run := _run()
	var ns: NightState = run.night_state
	ns.fight = 5
	var off := _run(11, false)
	off.night_state.fight = 5
	assert_eq(off.night_state.gold_if_win() - ns.gold_if_win(), RunState.econ().gold_elite_win)


# ---------------------------------------------------------------- won, lost, bought back

func test_a_win_makes_the_piece_wait_for_who_gets_it() -> void:
	var run := _run()
	var ns: NightState = run.night_state
	var g: GearData = CastleGear.elite_piece(run, 1)
	ns.fight = 5
	var res: Dictionary = ns.finish_fight(_win())
	assert_eq(res["gear_won"], g.id)
	assert_eq(run.gear_pending, CastleGear.piece(g.id, 1))
	assert_true(run.gear_buyback.is_empty())


func test_a_normal_fight_a_loss_or_night_0_give_nothing_now() -> void:
	var run := _run()
	run.night_state.finish_fight(_win())
	assert_true(run.gear_pending.is_empty(), "fight 1 is not the elite fight")
	var r0 := RunState.new(FightKit.content(), 11, &"isolde")
	r0.gear_mode = CastleGear.FORCED_ON
	var n0: NightState = r0.start_night()
	n0.fight = n0.fights()
	n0.finish_fight(_win())
	assert_true(r0.gear_pending.is_empty(), "night 0 gives no gear")


func test_a_loss_sends_the_piece_to_the_trader_for_the_next_dawn_only() -> void:
	var run := _run()
	var ns: NightState = run.night_state
	var g: GearData = CastleGear.elite_piece(run, 1)
	ns.fight = 5
	var res: Dictionary = ns.finish_fight(_loss())
	assert_eq(res["gear_lost"], g.id)
	assert_true(run.gear_pending.is_empty())
	assert_true(run.is_day())
	var line: DayBuy = null
	for b: DayBuy in run.ready_to_buy():
		if b.id == &"buy_back":
			line = b
	assert_not_null(line, "the Armory sells it back at dawn")
	assert_eq(line.price, CastleGear.BUY_BACK_PRICE)
	assert_false(line.power, "not a power buy")
	assert_string_contains(line.effect_text, g.display_name)
	run.gold = 10
	assert_true(run.buy_day(&"buy_back"))
	assert_eq(run.gold, 7)
	assert_eq(run.gear_pending["id"], g.id, "it waits for Who gets it?")
	assert_true(CastleGear.buyback(run).is_empty())


func test_the_buy_back_is_gone_once_the_night_starts() -> void:
	var run := _run()
	run.night_state.fight = 5
	run.night_state.finish_fight(_loss())
	run.start_night()
	assert_true(run.gear_buyback.is_empty())
	run.night_state.fight = 5
	run.night_state.finish_fight(_win())   # night 2: no carrier
	for b: DayBuy in run.ready_to_buy():
		assert_ne(b.id, &"buy_back")


# ---------------------------------------------------------------- who gets it, the chest, melting

func test_who_gets_it_gives_the_piece_and_her_old_one_goes_to_the_chest() -> void:
	var run := _run()
	var o: OwnedUnit = run.board[FightKit.h(3, 4)]
	o.gear = &"brute_chain"
	o.gear_night = 3
	run.gear_pending = CastleGear.piece(&"hooked_axe", 4)
	assert_true(CastleGear.give_pending(run, o))
	assert_eq(o.gear, &"hooked_axe")
	assert_eq(o.gear_night, 4)
	assert_eq(run.gear_chest, [CastleGear.piece(&"brute_chain", 3)] as Array[Dictionary])


func test_with_the_chest_full_her_old_piece_waits_instead() -> void:
	var run := _run()
	var o: OwnedUnit = run.board[FightKit.h(3, 4)]
	o.gear = &"brute_chain"
	for id: StringName in [&"grapple", &"rune_staff", &"war_horn"]:
		run.gear_chest.append(CastleGear.piece(id, 1))
	run.gear_pending = CastleGear.piece(&"hooked_axe", 4)
	assert_false(CastleGear.give_pending(run, o), "you choose again")
	assert_eq(run.gear_pending["id"], &"brute_chain")
	assert_false(CastleGear.pending_to_chest(run), "the chest is full")
	run.gold = 0
	assert_true(CastleGear.melt_pending(run))
	assert_eq(run.gold, CastleGear.MELT_GOLD)
	assert_true(run.gear_pending.is_empty())


func test_put_it_in_the_chest() -> void:
	var run := _run()
	run.gear_pending = CastleGear.piece(&"dark_cloak", 1)
	assert_true(CastleGear.pending_to_chest(run))
	assert_eq(run.gear_chest.size(), 1)
	assert_true(run.gear_pending.is_empty())


# ---------------------------------------------------------------- moving pieces in prep

func test_equip_move_swap_take_off_and_melt() -> void:
	var run := _run()
	var ns: NightState = run.night_state
	var front: int = FightKit.h(3, 4)
	run.bench[0] = _unit(&"nell")
	run.gear_chest = [CastleGear.piece(&"brute_chain", 1), CastleGear.piece(&"grapple", 3)] as Array[Dictionary]
	assert_true(ns.equip_gear(0, NightState.Zone.BOARD, front))
	assert_eq(run.board[front].gear, &"brute_chain")
	assert_eq(run.gear_chest.size(), 1)
	assert_true(ns.equip_gear(0, NightState.Zone.BOARD, front), "one piece per unit: the old one goes to the chest")
	assert_eq(run.board[front].gear, &"grapple")
	assert_eq(run.board[front].gear_night, 3)
	assert_eq(run.gear_chest[0]["id"], &"brute_chain")
	assert_true(ns.move_gear(NightState.Zone.BOARD, front, NightState.Zone.BENCH, 0))
	assert_eq(run.bench[0].gear, &"grapple")
	assert_eq(run.board[front].gear, &"")
	ns.equip_gear(0, NightState.Zone.BOARD, front)
	assert_true(ns.move_gear(NightState.Zone.BENCH, 0, NightState.Zone.BOARD, front), "two pieces swap")
	assert_eq(run.board[front].gear, &"grapple")
	assert_eq(run.bench[0].gear, &"brute_chain")
	assert_true(ns.unequip_gear(NightState.Zone.BENCH, 0))
	assert_eq(run.gear_chest[0]["id"], &"brute_chain")
	run.gold = 0
	assert_true(ns.melt_gear(0))
	assert_eq(run.gold, CastleGear.MELT_GOLD)
	assert_true(run.gear_chest.is_empty())
	for id: StringName in [&"war_horn", &"rune_staff", &"dark_cloak"]:
		run.gear_chest.append(CastleGear.piece(id, 1))
	assert_false(ns.unequip_gear(NightState.Zone.BOARD, front), "no room in the chest")


func test_gear_moves_with_its_unit_and_not_during_a_fight() -> void:
	var run := _run()
	var ns: NightState = run.night_state
	run.gear_chest = [CastleGear.piece(&"brute_maul", 1)] as Array[Dictionary]
	ns.equip_gear(0, NightState.Zone.BOARD, FightKit.h(3, 4))
	assert_true(ns.move(NightState.Zone.BOARD, FightKit.h(3, 4), NightState.Zone.BENCH, 2))
	assert_eq(run.bench[2].gear, &"brute_maul")
	run.gear_chest = [CastleGear.piece(&"rune_staff", 1)] as Array[Dictionary]
	ns.start_fight()
	assert_false(ns.equip_gear(0, NightState.Zone.BOARD, FightKit.h(2, 7)))


func test_selling_sends_her_gear_to_the_chest_or_melts_it() -> void:
	var run := _run()
	var ns: NightState = run.night_state
	run.bench[0] = _unit(&"nell")
	run.bench[0].gear = &"seeing_stone"
	assert_true(ns.sell(NightState.Zone.BENCH, 0))
	assert_eq(run.gear_chest[0]["id"], &"seeing_stone")
	run.gear_chest = [CastleGear.piece(&"war_horn", 1), CastleGear.piece(&"rune_staff", 1), CastleGear.piece(&"dark_cloak", 1)] as Array[Dictionary]
	run.bench[0] = _unit(&"nell")
	run.bench[0].gear = &"seeing_stone"
	var before: int = run.gold
	ns.sell(NightState.Zone.BENCH, 0)
	assert_eq(run.gold, before + 1 + CastleGear.MELT_GOLD, "the unit's price and the melted piece")
	assert_eq(run.gear_chest.size(), 3)


func test_a_combine_keeps_her_piece_and_a_second_one_goes_to_the_chest() -> void:
	var run := _run()
	run.board.clear()
	for i: int in 3:
		run.bench[i] = _unit(&"nell")
	run.bench[0].gear = &"dark_cloak"
	run.bench[2].gear = &"rune_staff"
	run.combine_all()
	var kept: OwnedUnit = run.bench[0]
	assert_eq(kept.star, 2)
	assert_eq(kept.gear, &"dark_cloak")
	assert_eq(run.gear_chest[0]["id"], &"rune_staff")
	var run2 := _run()
	run2.board.clear()
	for i: int in 3:
		run2.bench[i] = _unit(&"nell")
	run2.bench[1].gear = &"rune_staff"
	run2.combine_all()
	assert_eq(run2.bench[0].gear, &"rune_staff", "the copy without a piece takes one")
	assert_true(run2.gear_chest.is_empty())


# ---------------------------------------------------------------- each piece in the fight

func test_hooked_axe_stuns_her_first_target_for_1_5_seconds_once() -> void:
	var sim: CombatSim = _duel(&"hilde", &"hooked_axe")
	assert_eq(sim.units[0].snare_ticks, 30)
	var foe: CombatUnit = sim.units[1]
	while not sim.is_over() and sim.units[0].snare_ticks > 0:
		sim.step()
	assert_eq(sim.units[0].snare_ticks, 0, "used on the first hit")
	assert_between(foe.stun_ticks, 28, 30, "a 1.5 s stun")
	assert_eq(sim.units[0].gear_fired, 1)


func test_war_horn_gives_her_and_the_units_next_to_her_a_tenth_of_their_mana() -> void:
	var horn := FightKit.place(&"hilde", 3, 5)
	_gear(&"war_horn").apply(horn)
	var mine: Array[UnitPlacement] = [horn, FightKit.place(&"maren", 3, 6), FightKit.place(&"agnes", 0, 7)]
	var foes: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 0)]
	var sim := CombatSim.new(FightKit.setup(mine, foes, 7))
	var plain := CombatSim.new(FightKit.setup([FightKit.place(&"hilde", 3, 5), FightKit.place(&"maren", 3, 6),
			FightKit.place(&"agnes", 0, 7)] as Array[UnitPlacement], [FightKit.place(&"tobin", 3, 0)] as Array[UnitPlacement], 7))
	var her: CombatUnit = sim.units[0]
	var next: CombatUnit = sim.units[1]
	assert_eq(her.mana, plain.units[0].mana + FixedMath.apply_pm(her.max_mana, 100))
	assert_eq(next.mana, plain.units[1].mana + FixedMath.apply_pm(next.max_mana, 100))
	assert_eq(sim.units[2].mana, plain.units[2].mana, "not next to her")
	assert_eq(her.gear_fired, 2)


func test_brute_chain_pulls_the_two_nearest_enemies_for_4_seconds() -> void:
	var me := FightKit.place(&"hilde", 3, 4)
	_gear(&"brute_chain").apply(me)
	var mine: Array[UnitPlacement] = [me, FightKit.place(&"nell", 3, 7)]
	var foes: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3), FightKit.place(&"tobin", 0, 0),
			FightKit.place(&"kes", 4, 2)]
	var sim := CombatSim.new(FightKit.setup(mine, foes, 7))
	# Ids: yours by hex (hilde 0, nell 1), then enemies by hex: (0,0) 2, (4,2) 3, (3,3) 4.
	assert_eq(sim.units[4].taunt_by, 0, "nearest enemy")
	assert_eq(sim.units[3].taunt_by, 0, "second nearest")
	assert_eq(sim.units[2].taunt_by, -1, "the far one is free")
	assert_eq(sim.units[4].taunt_until, 80, "for 4 seconds")


func test_brute_maul_knocks_the_target_back_every_third_hit() -> void:
	var me := FightKit.place(&"hilde", 3, 4)
	_gear(&"brute_maul").apply(me)
	var foe := FightKit.place(&"tobin", 3, 3)
	var sim := CombatSim.new(FightKit.setup([me] as Array[UnitPlacement], [foe] as Array[UnitPlacement], 7))
	var her: CombatUnit = sim.units[0]
	var t: CombatUnit = sim.units[1]
	var start: int = t.hex
	var moved_at: int = -1
	while not sim.is_over() and her.gear_hits < 3:
		sim.step()
		if t.hex != start and moved_at < 0:
			moved_at = her.gear_hits
	assert_eq(her.gear_hits, 3)
	assert_eq(moved_at, 3, "pushed on the third hit, not before")
	assert_gt(Hex.distance(her.hex, t.hex), 1, "one hex farther away")


func test_rune_staff_starts_her_with_a_fifth_of_a_bar_more() -> void:
	var plain: CombatUnit = _duel(&"maren", &"").units[0]
	var staff: CombatUnit = _duel(&"maren", &"rune_staff").units[0]
	assert_eq(staff.mana, mini(staff.max_mana, plain.mana + FixedMath.apply_pm(staff.max_mana, 200)))


func test_seeing_stone_goes_for_the_enemy_with_the_most_mana() -> void:
	var me := FightKit.place(&"nell", 3, 6)
	_gear(&"seeing_stone").apply(me)
	var foes: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3), FightKit.place(&"zara", 0, 0)]
	foes[1].start_mana = 40
	var sim := CombatSim.new(FightKit.setup([me] as Array[UnitPlacement], foes, 7))
	sim.step()
	var zara: CombatUnit = sim.units[1] if sim.units[1].data.id == &"zara" else sim.units[2]
	assert_eq(sim.units[0].target_id, zara.id, "not the nearest: the one with the most mana")
	var plain := CombatSim.new(FightKit.setup([FightKit.place(&"nell", 3, 6)] as Array[UnitPlacement], foes, 7))
	plain.step()
	assert_ne(plain.units[0].target_id, zara.id)


func test_grapple_jumps_her_next_to_the_enemy_back_row() -> void:
	var sim: CombatSim = _duel(&"hilde", &"grapple")
	assert_eq(Hex.distance(sim.units[0].hex, sim.units[1].hex), 1, "next to the enemy at the back")
	assert_eq(sim.units[0].gear_fired, 1)


func test_dark_cloak_hides_her_for_the_first_3_seconds() -> void:
	var cloak := FightKit.place(&"nell", 3, 6)
	_gear(&"dark_cloak").apply(cloak)
	var mine: Array[UnitPlacement] = [FightKit.place(&"hilde", 0, 7), cloak]
	var foes: Array[UnitPlacement] = [FightKit.place(&"kes", 3, 2)]
	var sim := CombatSim.new(FightKit.setup(mine, foes, 7))
	var her: CombatUnit = sim.units[1] if sim.units[1].data.id == &"nell" else sim.units[0]
	var foe: CombatUnit = sim.units[2]
	for i: int in 59:
		sim.step()
		assert_ne(foe.target_id, her.id, "can't pick her yet")
	assert_eq(her.hidden_until, 60)


func test_the_elite_fights_with_his_piece_on_the_enemy_side() -> void:
	var elite := FightKit.place(&"tobin", 3, 3)
	_gear(&"brute_chain").apply(elite)
	var sim := CombatSim.new(FightKit.setup([FightKit.place(&"hilde", 3, 4), FightKit.place(&"nell", 0, 7)] as Array[UnitPlacement],
			[elite] as Array[UnitPlacement], 7))
	var him: CombatUnit = sim.units[2]
	assert_eq(him.gear, &"brute_chain")
	assert_eq(sim.units[0].taunt_by, him.id, "your nearest unit has to attack him")


# ---------------------------------------------------------------- fights without gear

func test_gear_in_the_chest_does_not_change_the_fight() -> void:
	var a := _run(21)
	var b := _run(21)
	b.gear_chest = [CastleGear.piece(&"brute_chain", 1), CastleGear.piece(&"grapple", 1)] as Array[Dictionary]
	var ra: FightResult = CombatSim.new(a.night_state.start_fight()).run()
	var rb: FightResult = CombatSim.new(b.night_state.start_fight()).run()
	assert_eq(rb.event_hash, ra.event_hash)
	assert_eq(rb.ticks, ra.ticks)


func test_a_run_without_gear_builds_the_same_waves_as_before() -> void:
	var off := _run(31, false)
	var on := _run(31)
	on.gear_mode = CastleGear.FORCED_OFF
	for f: int in range(1, 6):
		var wa: Array[UnitPlacement] = off.night_state.wave_for(f)
		var wb: Array[UnitPlacement] = on.night_state.wave_for(f)
		assert_eq(wa.size(), wb.size())
		for i: int in wa.size():
			assert_eq(wb[i].data, wa[i].data)
			assert_eq(wb[i].star, wa[i].star)
			assert_eq(wb[i].gear, &"")


func test_gear_on_a_unit_does_change_the_fight() -> void:
	var a := _run(21)
	var b := _run(21)
	b.gear_chest = [CastleGear.piece(&"grapple", 1)] as Array[Dictionary]
	b.night_state.equip_gear(0, NightState.Zone.BOARD, FightKit.h(3, 4))
	var ra: FightResult = CombatSim.new(a.night_state.start_fight()).run()
	var rb: FightResult = CombatSim.new(b.night_state.start_fight()).run()
	assert_ne(rb.event_hash, ra.event_hash)


# ---------------------------------------------------------------- save and load

func test_save_keeps_the_chest_the_waiting_piece_the_buy_back_and_who_wears_what() -> void:
	var run := _run()
	run.bench[0] = _unit(&"nell")
	var h: int = FightKit.h(3, 4)
	run.gear_chest = [CastleGear.piece(&"grapple", 1), CastleGear.piece(&"rune_staff", 3), CastleGear.piece(&"war_horn", 4)] as Array[Dictionary]
	run.night_state.equip_gear(0, NightState.Zone.BOARD, h)
	run.night_state.equip_gear(0, NightState.Zone.BENCH, 0)
	run.gear_pending = CastleGear.piece(&"hooked_axe", 6)
	run.gear_buyback = CastleGear.piece(&"brute_chain", 8)
	run.gear_mode = CastleGear.FORCED_ON
	var back: RunState = RunState.from_dict(FightKit.content(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.gear_chest, [CastleGear.piece(&"war_horn", 4)] as Array[Dictionary])
	assert_eq(back.gear_pending, run.gear_pending)
	assert_eq(back.gear_buyback, run.gear_buyback)
	assert_eq(back.gear_mode, CastleGear.FORCED_ON)
	assert_eq((back.board[h] as OwnedUnit).gear, &"grapple")
	assert_eq(back.bench[0].gear, &"rune_staff")
	assert_eq(back.bench[0].gear_night, 3)
	assert_eq(back.to_dict(), run.to_dict())


func test_a_save_without_gear_loads_with_an_empty_chest() -> void:
	var run := _run()
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	d.erase("gear")
	var back: RunState = RunState.from_dict(FightKit.content(), d)
	assert_true(back.gear_chest.is_empty())
	assert_true(back.gear_pending.is_empty())
	assert_false((d["board"] as Dictionary).values()[0].has("gear"), "units without gear save as before")


# ---------------------------------------------------------------- the bots

func test_the_bot_puts_each_piece_on_a_unit_it_suits() -> void:
	var run := _run()
	run.gear_chest = [CastleGear.piece(&"dark_cloak", 1), CastleGear.piece(&"brute_chain", 1)] as Array[Dictionary]
	RunBot.place_gear(run.night_state)
	assert_eq((run.board[FightKit.h(3, 4)] as OwnedUnit).gear, &"brute_chain", "the chain on the Front")
	assert_eq((run.board[FightKit.h(2, 7)] as OwnedUnit).gear, &"dark_cloak", "the cloak on the Shooter")
	assert_true(run.gear_chest.is_empty())


func test_the_bot_buys_back_a_lost_piece_and_gives_it_out() -> void:
	var run := _run()
	run.night_state.fight = 5
	run.night_state.finish_fight(_loss())
	run.gold = 20
	var st: Dictionary = {"gold": {"units": 0, "keep": 0, "buys": 0}, "keep_nights": [0, 0, 0], "camp": [0, 0]}
	RunBot._good_day(run, st, RunBot.Style.GOOD, {})
	assert_eq(int(run.bought.get(&"buy_back", 0)), 1)
	RunBot._place_pending(run)
	assert_true(run.gear_pending.is_empty())
	var worn: int = 0
	for h: Variant in run.board:
		if (run.board[h] as OwnedUnit).gear != &"":
			worn += 1
	assert_eq(worn, 1, "a unit on the board wears it")


func test_the_bot_plays_with_gear() -> void:
	var r: Dictionary = RunBot.play(FightKit.content(), 77, {"style": RunBot.Style.GOOD, "gear": CastleGear.FORCED_ON,
			"levels": {&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1, &"armory": 1}, "castle_level": 2, "max_fights": 25})
	assert_gt((r["gear_worn"] as Dictionary).size(), 0, "the bot wears gear")
	assert_eq(int(r["carriers"][1]), 3, "three carrier elites by night 4")
