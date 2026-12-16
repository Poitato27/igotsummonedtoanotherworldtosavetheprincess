## GDD §4: combines (3 copies = 2 stars, 3 x 2 stars = 3 stars), auto-place, the partner as a unit.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _buy(ns: NightState, id: StringName) -> bool:
	K.stock(ns, 0, id)
	ns.gold = maxi(ns.gold, 50)
	return ns.buy(0)


func test_three_copies_make_two_stars() -> void:
	var ns: NightState = K.night(0, 1)
	ns.opts.auto_place = false
	for i: int in 3:
		assert_true(_buy(ns, &"castle_archer"))
	assert_eq(ns.owned_count(&"castle_archer", 1), 0)
	assert_eq(ns.owned_count(&"castle_archer", 2), 1)
	var two: OwnedUnit = ns.bench[0]
	assert_eq(two.star, 2, "the 2-star sits in the lowest bench slot of the copies")
	assert_eq(two.paid, 3, "it sells for the gold paid for its copies")
	assert_eq(two.copies, 3)


func test_combine_goes_to_the_board_copy() -> void:
	var ns: NightState = K.night(0, 1)
	assert_true(_buy(ns, &"castle_archer"))   # auto-placed on the board
	var hex: int = ns.last_hex[&"castle_archer"]
	ns.opts.auto_place = false
	_buy(ns, &"castle_archer")
	_buy(ns, &"castle_archer")
	assert_true(ns.board.has(hex))
	assert_eq(ns.board[hex].star, 2)
	assert_eq(ns.owned_count(&"castle_archer", 1), 0)


func test_nine_copies_make_three_stars() -> void:
	var ns: NightState = K.night(0, 1)
	ns.opts.auto_place = false
	for i: int in 9:
		assert_true(_buy(ns, &"flame_squire"), "copy %d" % i)
	assert_eq(ns.owned_count(&"flame_squire", 3), 1)
	assert_eq(ns.owned_count(&"flame_squire", 2), 0)


func test_the_copy_that_finishes_a_combine_fits_a_full_bench() -> void:
	var ns: NightState = K.night(0, 1)
	ns.opts.auto_place = false
	_buy(ns, &"castle_archer")
	_buy(ns, &"castle_archer")
	for id: StringName in [&"gate_warden", &"gate_spearman", &"flame_squire", &"flame_acolyte", &"shieldbearer", &"ember_archer", &"wildfire_scout"]:
		assert_true(_buy(ns, id))
	assert_eq(ns.bench_free_slot(), -1, "bench is full")
	assert_false(_buy(ns, &"flame_squire"), "a new unit doesn't fit")
	assert_true(_buy(ns, &"castle_archer"), "the third copy combines")
	assert_eq(ns.owned_count(&"castle_archer", 2), 1)


func test_partner_never_combines_or_sells() -> void:
	var ns: NightState = K.night(0, 1, &"gate_warden")
	var hex: int = ns.last_hex[&"gate_warden"]
	assert_true(ns.board[hex].is_partner)
	assert_false(ns.sell(NightState.Zone.BOARD, hex))
	assert_eq(ns.copies_left.get(&"gate_warden", -1), -1, "her copies are out of tonight's units")


func test_partner_stats_and_stars() -> void:
	var ns: NightState = K.night(0, 1, &"gate_warden")
	var p: UnitPlacement = ns.placements()[0]
	assert_eq(p.data.id, &"gate_warden")
	assert_eq(p.stat_cost, 3, "always 3-cost stats")
	assert_eq(p.star, 1, "1 star on nights 1-2")
	var ns3: NightState = K.night(2, 1, &"gate_warden")
	assert_eq(ns3.placements()[0].star, 2, "2 stars on nights 3-4")
	var sim := CombatSim.new(ns.make_setup(false))
	assert_eq(sim.units[0].max_hp, 600, "3-cost Archer: 800 x 0.75")


func test_auto_place_by_role() -> void:
	var ns: NightState = K.night(2, 1, &"court_mage")
	assert_eq(Hex.cell(ns.last_hex[&"court_mage"]), Vector2i(0, 7), "ranged: back row, hex 1 first")
	_buy(ns, &"shieldbearer")
	assert_eq(Hex.cell(ns.last_hex[&"shieldbearer"]), Vector2i(3, 4), "Knights: front row, middle first")
	_buy(ns, &"gate_spearman")
	assert_eq(Hex.cell(ns.last_hex[&"gate_spearman"]), Vector2i(2, 4))
	_buy(ns, &"castle_archer")
	assert_eq(Hex.cell(ns.last_hex[&"castle_archer"]), Vector2i(2, 7), "back row hexes 1, 3, 5, 7")
	_buy(ns, &"flame_acolyte")
	assert_eq(Hex.cell(ns.last_hex[&"flame_acolyte"]), Vector2i(4, 7), "Clerics stand back with the ranged units")


func test_auto_place_never_pushes_and_respects_the_level() -> void:
	var ns: NightState = K.night(0, 1)
	_buy(ns, &"shieldbearer")
	_buy(ns, &"castle_archer")
	assert_eq(ns.board.size(), 3, "level 3: partner + 2")
	_buy(ns, &"flame_squire")
	assert_eq(ns.board.size(), 3)
	assert_not_null(ns.bench[0], "no room: it goes to the bench")


func test_auto_place_uses_the_last_hex() -> void:
	var ns: NightState = K.night(0, 1)
	_buy(ns, &"castle_archer")
	var from: int = ns.last_hex[&"castle_archer"]
	var to: int = Hex.index(Vector2i(6, 6))
	assert_true(ns.move(NightState.Zone.BOARD, from, NightState.Zone.BOARD, to))
	assert_true(ns.sell(NightState.Zone.BOARD, to))
	_buy(ns, &"castle_archer")
	assert_true(ns.board.has(to), "it goes back to its last hex")


func test_board_limit_on_move() -> void:
	var ns: NightState = K.night(0, 1)
	ns.opts.auto_place = false
	for id: StringName in [&"shieldbearer", &"castle_archer", &"flame_squire"]:
		_buy(ns, id)
	assert_true(ns.move(NightState.Zone.BENCH, 0, NightState.Zone.BOARD, Hex.index(Vector2i(0, 4))))
	assert_true(ns.move(NightState.Zone.BENCH, 1, NightState.Zone.BOARD, Hex.index(Vector2i(1, 4))))
	assert_false(ns.move(NightState.Zone.BENCH, 2, NightState.Zone.BOARD, Hex.index(Vector2i(2, 4))))
	assert_eq(ns.last_message, "Board full (3/3)")
	assert_true(ns.move(NightState.Zone.BENCH, 2, NightState.Zone.BOARD, Hex.index(Vector2i(0, 4))), "a swap is always fine")
	assert_eq(ns.board.size(), 3)
