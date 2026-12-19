## Castle gear (GDD section 5, "Castle gear"; fix list R1-RULES-T20): an elite win offers 1 of 3 pieces,
## the piece goes into the tray, you put it on one unit in prep, it moves with the unit, comes back when
## the unit is sold, works in the fight, and is kept on save and load. Fights without gear don't change.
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


func _run_at_elite(seed: int = 11) -> RunState:
	var run := RunState.new(FightKit.content(), seed, &"isolde")
	run.skip_first_night()
	if run.board.is_empty():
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


# ---------------------------------------------------------------- the set

func test_eight_pieces_each_with_a_name_a_rule_and_a_picture() -> void:
	var set: GearSet = GearSet.default()
	assert_eq(set.gear.size(), 8)
	var seen: Dictionary = {}
	for g: GearData in set.gear:
		assert_false(seen.has(g.id), "ids differ")
		seen[g.id] = true
		assert_ne(g.display_name, "")
		assert_ne(g.text, "")
		assert_lt(g.text.length(), 100, "%s: one short line" % g.id)
		assert_true(GearBadge.has_picture(g.charge), "%s has a picture" % g.id)


# ---------------------------------------------------------------- the offer

func test_winning_the_elite_fight_offers_3_different_pieces() -> void:
	var run := _run_at_elite()
	var ns: NightState = run.night_state
	ns.fight = ns.fights()
	assert_true(ns.is_elite_fight())
	var res: Dictionary = ns.finish_fight(_win())
	assert_true(bool(res["gear_offer"]))
	assert_eq(run.gear_offer.size(), 3)
	var seen: Dictionary = {}
	for id: StringName in run.gear_offer:
		assert_not_null(_gear(id))
		seen[id] = true
	assert_eq(seen.size(), 3, "3 different pieces")
	assert_eq(run.gear_offer, CastleGear.choices(run, 1), "same seed and night, same 3")


func test_no_offer_after_a_loss_a_normal_fight_or_night_0() -> void:
	var run := _run_at_elite()
	var ns: NightState = run.night_state
	ns.finish_fight(_win())
	assert_true(run.gear_offer.is_empty(), "fight 1 is not the elite fight")
	ns.fight = ns.fights()
	ns.finish_fight(_loss())
	assert_true(run.gear_offer.is_empty(), "a lost elite fight gives nothing")
	var r0 := RunState.new(FightKit.content(), 11, &"isolde")
	var n0: NightState = r0.start_night()
	n0.fight = n0.fights()
	assert_true(n0.is_elite_fight(), "night 0's Bear is an elite")
	n0.finish_fight(_win())
	assert_true(r0.gear_offer.is_empty(), "night 0 gives no gear")


func test_picking_puts_the_piece_in_the_tray() -> void:
	var run := _run_at_elite()
	run.gear_offer = CastleGear.choices(run, 1)
	var id: StringName = run.gear_offer[1]
	assert_false(CastleGear.pick(run, &"not_offered"))
	assert_true(CastleGear.pick(run, id))
	assert_eq(run.gear_tray, [id] as Array[StringName])
	assert_true(run.gear_offer.is_empty())
	assert_false(CastleGear.pick(run, id), "one pick per offer")


func test_an_offer_left_open_keeps_its_first_piece() -> void:
	var run := _run_at_elite()
	run.gear_offer = CastleGear.choices(run, 1)
	var first: StringName = run.gear_offer[0]
	CastleGear.offer(run)
	assert_eq(run.gear_tray, [first] as Array[StringName])
	assert_eq(run.gear_offer.size(), 3)


# ---------------------------------------------------------------- equip, move, sell

func test_equip_move_swap_and_take_off() -> void:
	var run := _run_at_elite()
	var ns: NightState = run.night_state
	run.board.clear()
	run.board[FightKit.h(3, 4)] = _unit(&"hilde")
	run.bench[0] = _unit(&"nell")
	run.gear_tray = [&"oil_flask", &"longbow"] as Array[StringName]
	assert_true(ns.equip_gear(0, NightState.Zone.BOARD, FightKit.h(3, 4)))
	assert_eq(run.board[FightKit.h(3, 4)].gear, &"oil_flask")
	assert_eq(run.gear_tray, [&"longbow"] as Array[StringName])
	assert_true(ns.equip_gear(0, NightState.Zone.BOARD, FightKit.h(3, 4)), "one piece per unit: the old one goes back")
	assert_eq(run.board[FightKit.h(3, 4)].gear, &"longbow")
	assert_eq(run.gear_tray, [&"oil_flask"] as Array[StringName])
	assert_true(ns.move_gear(NightState.Zone.BOARD, FightKit.h(3, 4), NightState.Zone.BENCH, 0))
	assert_eq(run.bench[0].gear, &"longbow")
	assert_eq(run.board[FightKit.h(3, 4)].gear, &"")
	ns.equip_gear(0, NightState.Zone.BOARD, FightKit.h(3, 4))
	assert_true(ns.move_gear(NightState.Zone.BENCH, 0, NightState.Zone.BOARD, FightKit.h(3, 4)), "two pieces swap")
	assert_eq(run.board[FightKit.h(3, 4)].gear, &"longbow")
	assert_eq(run.bench[0].gear, &"oil_flask")
	assert_true(ns.unequip_gear(NightState.Zone.BENCH, 0))
	assert_eq(run.bench[0].gear, &"")
	assert_eq(run.gear_tray, [&"oil_flask"] as Array[StringName])
	assert_false(ns.unequip_gear(NightState.Zone.BENCH, 0), "nothing to take off")
	assert_false(ns.equip_gear(0, NightState.Zone.BENCH, 5), "no unit there")


func test_gear_moves_with_its_unit() -> void:
	var run := _run_at_elite()
	var ns: NightState = run.night_state
	run.board.clear()
	run.board[FightKit.h(3, 4)] = _unit(&"hilde")
	run.gear_tray = [&"iron_helm"] as Array[StringName]
	ns.equip_gear(0, NightState.Zone.BOARD, FightKit.h(3, 4))
	assert_true(ns.move(NightState.Zone.BOARD, FightKit.h(3, 4), NightState.Zone.BENCH, 2))
	assert_eq(run.bench[2].gear, &"iron_helm")


func test_no_gear_changes_during_a_fight() -> void:
	var run := _run_at_elite()
	var ns: NightState = run.night_state
	run.gear_tray = [&"iron_helm"] as Array[StringName]
	var h: int = run.board.keys()[0]
	ns.start_fight()
	assert_false(ns.equip_gear(0, NightState.Zone.BOARD, h))


func test_selling_a_unit_puts_its_gear_back_in_the_tray() -> void:
	var run := _run_at_elite()
	var ns: NightState = run.night_state
	run.bench[0] = _unit(&"nell")
	run.gear_tray = [&"quick_boots"] as Array[StringName]
	ns.equip_gear(0, NightState.Zone.BENCH, 0)
	assert_true(run.gear_tray.is_empty())
	assert_true(ns.sell(NightState.Zone.BENCH, 0))
	assert_eq(run.gear_tray, [&"quick_boots"] as Array[StringName])


func test_a_combine_keeps_one_piece_and_returns_the_rest() -> void:
	var run := _run_at_elite()
	run.board.clear()
	for i: int in 3:
		run.bench[i] = _unit(&"nell")
	run.bench[0].gear = &"longbow"
	run.bench[2].gear = &"oil_flask"
	run.combine_all()
	var kept: OwnedUnit = run.bench[0]
	assert_eq(kept.star, 2)
	assert_eq(kept.gear, &"longbow")
	assert_eq(run.gear_tray, [&"oil_flask"] as Array[StringName])
	# A copy with no piece of its own takes one from the copies that join it.
	var run2 := _run_at_elite()
	run2.board.clear()
	for i: int in 3:
		run2.bench[i] = _unit(&"nell")
	run2.bench[1].gear = &"mana_charm"
	run2.combine_all()
	assert_eq(run2.bench[0].gear, &"mana_charm")
	assert_true(run2.gear_tray.is_empty())


# ---------------------------------------------------------------- each piece in the fight

func test_oil_flask_attacks_set_the_target_on_fire() -> void:
	var plain: CombatSim = _duel(&"hilde", &"")
	var oil: CombatSim = _duel(&"hilde", &"oil_flask")
	assert_eq(plain.units[0].burn_on_hit_pm, 0)
	assert_eq(oil.units[0].burn_on_hit_pm, 250)
	assert_eq(oil.units[0].burn_ticks, 60)
	while not oil.is_over() and oil.units[1].burn_until == 0:
		oil.step()
	assert_gt(oil.units[1].burn_per_second, 0, "the first hit sets a burn")


func test_tower_shield_gives_armor_and_pulls_the_two_nearest_enemies() -> void:
	var me := FightKit.place(&"hilde", 3, 4)
	_gear(&"tower_shield").apply(me)
	var mine: Array[UnitPlacement] = [me, FightKit.place(&"nell", 3, 7)]
	var foes: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3), FightKit.place(&"tobin", 0, 0),
			FightKit.place(&"kes", 4, 2)]
	var sim := CombatSim.new(FightKit.setup(mine, foes, 7))
	var plain: CombatSim = _duel(&"hilde", &"")
	assert_eq(sim.units[0].armor, plain.units[0].armor + 20)
	# Ids: yours by hex (hilde 0, nell 1), then enemies by hex: (0,0) 2, (4,2) 3, (3,3) 4.
	assert_eq(sim.units[4].taunt_by, 0, "nearest enemy")
	assert_eq(sim.units[3].taunt_by, 0, "second nearest")
	assert_eq(sim.units[2].taunt_by, -1, "the far one is free")
	assert_eq(sim.units[4].taunt_until, 60, "for 3 seconds")


func test_longbow_adds_one_range() -> void:
	assert_eq(_duel(&"nell", &"longbow").units[0].attack_range, _duel(&"nell", &"").units[0].attack_range + 1)
	assert_eq(_duel(&"hilde", &"longbow").units[0].attack_range, 2)


func test_healing_potion_heals_the_first_ally_below_half_once() -> void:
	var me := FightKit.place(&"agnes", 3, 7)
	_gear(&"healing_potion").apply(me)
	var mine: Array[UnitPlacement] = [FightKit.place(&"hilde", 3, 4), me]
	var foes: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 0)]
	var sim := CombatSim.new(FightKit.setup(mine, foes, 7))
	var tank: CombatUnit = sim.units[0]
	sim.step()
	assert_eq(tank.hp, tank.max_hp, "nobody is hurt yet")
	tank.hp = tank.max_hp / 4
	var before: int = tank.hp
	sim.step()
	assert_eq(tank.hp, before + FixedMath.apply_pm(tank.max_hp, 350), "35% of max health back")
	assert_eq(sim.units[1].heal_once_pm, 0, "used up")
	tank.hp = tank.max_hp / 4
	sim.step()
	assert_eq(tank.hp, tank.max_hp / 4, "only once a fight")


func test_quick_boots_iron_helm_and_mana_charm() -> void:
	var plain: CombatUnit = _duel(&"maren", &"").units[0]
	assert_eq(_duel(&"maren", &"quick_boots").units[0].attack_speed, FixedMath.apply_pm(plain.attack_speed, 1200))
	assert_eq(_duel(&"maren", &"iron_helm").units[0].max_hp, FixedMath.apply_pm(plain.max_hp, 1250))
	assert_eq(_duel(&"maren", &"mana_charm").units[0].mana, plain.mana + 30)


func test_rope_snare_stuns_the_first_enemy_it_attacks() -> void:
	var sim: CombatSim = _duel(&"hilde", &"rope_snare")
	var foe: CombatUnit = sim.units[1]
	while not sim.is_over() and sim.units[0].snare_ticks > 0:
		sim.step()
	assert_eq(sim.units[0].snare_ticks, 0, "used on the first attack")
	assert_gt(foe.stun_ticks, 30, "stunned for about 2 seconds")


func test_the_sheet_and_board_know_which_piece_a_fighter_wears() -> void:
	assert_eq(_duel(&"hilde", &"iron_helm").units[0].gear, &"iron_helm")
	assert_eq(_duel(&"hilde", &"").units[0].gear, &"")


# ---------------------------------------------------------------- fights without gear

func test_gear_in_the_tray_does_not_change_the_fight() -> void:
	var a := _run_at_elite(21)
	var b := _run_at_elite(21)
	b.gear_tray = [&"oil_flask", &"tower_shield", &"healing_potion"] as Array[StringName]
	var sa: FightSetup = a.night_state.start_fight()
	var sb: FightSetup = b.night_state.start_fight()
	var ra: FightResult = CombatSim.new(sa).run()
	var rb: FightResult = CombatSim.new(sb).run()
	assert_eq(rb.event_hash, ra.event_hash)
	assert_eq(rb.ticks, ra.ticks)


func test_gear_on_a_unit_does_change_the_fight() -> void:
	var a := _run_at_elite(21)
	var b := _run_at_elite(21)
	b.gear_tray = [&"iron_helm"] as Array[StringName]
	b.night_state.equip_gear(0, NightState.Zone.BOARD, b.board.keys()[0])
	var ra: FightResult = CombatSim.new(a.night_state.start_fight()).run()
	var rb: FightResult = CombatSim.new(b.night_state.start_fight()).run()
	assert_ne(rb.event_hash, ra.event_hash)


# ---------------------------------------------------------------- save and load

func test_save_keeps_the_tray_the_offer_and_who_wears_what() -> void:
	var run := _run_at_elite()
	run.bench[0] = _unit(&"nell")
	var h: int = run.board.keys()[0]
	run.gear_tray = [&"longbow", &"rope_snare", &"mana_charm"] as Array[StringName]
	run.night_state.equip_gear(0, NightState.Zone.BOARD, h)
	run.night_state.equip_gear(0, NightState.Zone.BENCH, 0)
	run.gear_offer = CastleGear.choices(run, 3)
	var back: RunState = RunState.from_dict(FightKit.content(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.gear_tray, [&"mana_charm"] as Array[StringName])
	assert_eq(back.gear_offer, run.gear_offer)
	assert_eq((back.board[h] as OwnedUnit).gear, &"longbow")
	assert_eq(back.bench[0].gear, &"rope_snare")
	assert_eq(back.to_dict(), run.to_dict())


func test_a_save_without_gear_loads_with_an_empty_tray() -> void:
	var run := _run_at_elite()
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	d.erase("gear")
	var back: RunState = RunState.from_dict(FightKit.content(), d)
	assert_true(back.gear_tray.is_empty())
	assert_true(back.gear_offer.is_empty())
	assert_false((d["board"] as Dictionary).values()[0].has("gear"), "units without gear save as before")
