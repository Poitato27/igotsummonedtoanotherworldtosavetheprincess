## GDD §3 gold and §4 shop: odds, copies, rerolls, lock, Level Up, gold rules (D10, D11, D12, D13).
extends GutTest

## Run 1's company by cost (the 18 starters).
const NORMAL: PackedInt32Array = [5, 4, 4, 3, 2]

const K = preload("res://tests/fight_test_kit.gd")


func test_odds_rows_add_up_to_100() -> void:
	var cfg: EconomyConfig = K.run1().config
	for lv: int in range(1, 9):
		var w: PackedInt32Array = ShopOdds.weights(cfg, lv, NORMAL, NORMAL)
		var t: int = 0
		for v: int in w:
			t += v
		assert_eq(t, 100000, "level %d" % lv)


func test_short_tier_shrinks_and_shares_the_rest() -> void:
	# Level 4 odds 55/30/15/0/0. A 3-cost partner leaves 3 of 4 three-costs: 15 -> 11.25,
	# and the 3.75 left is shared over 1- and 2-costs in line with 55 : 30.
	var cfg: EconomyConfig = K.run1().config
	var w: PackedInt32Array = ShopOdds.weights(cfg, 4, PackedInt32Array([5, 4, 3, 3, 2]), NORMAL)
	assert_eq(w[2], 11250)
	assert_eq(w[0], 55000 + 2426 + 1)   # floor(3750 x 55 / 85) = 2426, +1 rounding to the biggest tier
	assert_eq(w[1], 30000 + 1323)
	assert_eq(w[0] + w[1] + w[2] + w[3] + w[4], 100000)


func test_full_list_keeps_the_table() -> void:
	var cfg: EconomyConfig = K.run1().config
	var w: PackedInt32Array = ShopOdds.weights(cfg, 7, PackedInt32Array([5, 4, 4, 3, 2]), NORMAL)
	assert_eq(w, PackedInt32Array([18000, 27000, 35000, 18000, 2000]))


func test_shop_sells_only_tonights_units_and_uses_copies() -> void:
	var ns: NightState = K.night(2, 7)
	var before: int = 0
	for id: StringName in ns.copies_left:
		before += ns.copies_left[id]
	var shown: int = 0
	for d: UnitData in ns.shop:
		if d != null:
			shown += 1
			assert_true(ns.tonight.has(d), "%s is one of tonight's units" % d.id)
			assert_ne(d.id, ns.partner.id, "the partner is never in the shop")
	assert_eq(shown, 5, "5 units per roll")
	assert_true(ns.reroll())
	var after: int = 0
	for id: StringName in ns.copies_left:
		after += ns.copies_left[id]
	assert_eq(after, before, "units not bought go back to the pool on a reroll")


func test_copies_per_cost() -> void:
	var ns: NightState = K.night(0, 3)
	var cfg: EconomyConfig = ns.cfg
	var in_shop: Dictionary[StringName, int] = {}
	for d: UnitData in ns.shop:
		if d != null:
			in_shop[d.id] = in_shop.get(d.id, 0) + 1
	for d: UnitData in ns.tonight:
		assert_eq(ns.copies_left[d.id] + in_shop.get(d.id, 0), cfg.copies_by_cost[d.cost - 1], String(d.id))


func test_buy_and_sell_give_exactly_back() -> void:
	var ns: NightState = K.night(0, 5)
	K.stock(ns, 0, &"castle_archer")
	var g: int = ns.gold
	assert_true(ns.buy(0))
	assert_eq(ns.gold, g - 1)
	var spot: int = ns.last_hex[&"castle_archer"]
	assert_true(ns.sell(NightState.Zone.BOARD, spot))
	assert_eq(ns.gold, g, "selling gives back what you paid")


func test_reroll_costs_2_and_free_rerolls_first() -> void:
	var ns: NightState = K.night(0, 5)
	var g: int = ns.gold
	assert_true(ns.reroll())
	assert_eq(ns.gold, g - 2)
	ns.free_rerolls = 1
	assert_true(ns.reroll())
	assert_eq(ns.gold, g - 2, "a free reroll costs nothing")
	ns.gold = 1
	assert_false(ns.reroll(), "not enough gold")


func test_lock_keeps_the_shop_for_the_next_fight() -> void:
	var ns: NightState = K.night(0, 11)
	var before: Array[UnitData] = ns.shop.duplicate()
	assert_true(ns.toggle_lock())
	var s: FightSetup = ns.ready_up()
	ns.finish_fight(CombatSim.new(s).run())
	assert_eq(ns.shop, before, "a locked shop is not refreshed")
	assert_true(ns.toggle_lock())
	s = ns.ready_up()
	ns.finish_fight(CombatSim.new(s).run())
	assert_ne(ns.shop, before, "unlocked: a free new shop before the fight")


func test_level_by_fight_and_level_up() -> void:
	var ns: NightState = K.night(0, 1)
	assert_eq(ns.level(), 3)
	assert_true(ns.level_up())
	assert_eq(ns.level(), 4)
	assert_eq(ns.gold, 20 - 6)
	assert_false(ns.level_up(), "once per night")
	# start 3 -> 3,3,4,4,5,5 (+1 from Level Up)
	var seen: PackedInt32Array = PackedInt32Array()
	for f: int in range(1, 7):
		ns.fight = f
		seen.append(ns.level())
	assert_eq(seen, PackedInt32Array([4, 4, 5, 5, 6, 6]))


func test_level_up_is_off_on_run_1() -> void:
	var ns: NightState = K.night(0, 1)
	ns.opts.run_number = 1
	assert_false(ns.level_up())


func test_level_never_passes_8() -> void:
	var ns: NightState = K.night(2, 1)
	ns.fight = 7
	assert_eq(ns.level(), 8)
	assert_false(ns.level_up())


func test_gold_after_fights_and_night_end() -> void:
	var ns: NightState = K.night(0, 21)
	K.stock(ns, 0, &"castle_archer")
	ns.buy(0)
	# Put a bought unit on the bench: it sells for full price at night end.
	K.stock(ns, 1, &"flame_squire")
	ns.opts.auto_place = false
	ns.buy(1)
	var g: int = ns.gold
	var wins: int = 0
	while not ns.is_over():
		var s: FightSetup = ns.ready_up()
		var r: FightResult = CombatSim.new(s).run()
		wins += 1 if r.won() else 0
		ns.finish_fight(r)
		if ns.midnight != null and ns.midnight.kind == MidnightBonusData.Kind.GOLD:
			g += ns.midnight.value
	var survived: int = 0 if ns.castle.is_fallen() else 5
	assert_eq(ns.gold, g + 5 * ns.results.size() + 2 * wins + survived + 1, "+5 a fight, +2 a win, +5 night, bench sold (Tobin 1g)")
	assert_eq(ns.bench_sold, 1)


func test_gold_log_adds_up() -> void:
	for seed_value: int in [1, 2, 3, 4]:
		var ns: NightState = K.night(seed_value % 3, seed_value)
		K.play_random_night(ns, Pcg32.new(seed_value, 7))
		assert_eq(ns.gold_log_total(), ns.gold, "start gold + gold in - gold spent = gold now")


func test_prep_actions_never_create_gold() -> void:
	# Property (GDD §8b): in prep, gold + what you paid for the units you own never goes up.
	for seed_value: int in range(1, 41):
		var ns: NightState = K.night(seed_value % 3, seed_value)
		var rng := Pcg32.new(seed_value, 3)
		var worth: int = ns.gold + _paid(ns)
		for i: int in 60:
			match rng.bounded(5):
				0, 1:
					ns.buy(rng.bounded(5))
				2:
					ns.reroll()
				3:
					ns.sell(NightState.Zone.BENCH, rng.bounded(9))
				4:
					var hexes: Array[int] = ns.board.keys()
					if not hexes.is_empty():
						ns.sell(NightState.Zone.BOARD, hexes[rng.bounded(hexes.size())])
			var now: int = ns.gold + _paid(ns)
			assert_true(now <= worth, "seed %d step %d: gold appeared" % [seed_value, i])
			worth = now
			assert_true(ns.gold >= 0)


func _paid(ns: NightState) -> int:
	var t: int = 0
	for u: OwnedUnit in ns._all_owned():
		t += u.paid
	return t
