## GDD §4 button map: every prep action takes 2 button presses or fewer (cursor moves don't count).
## Each PrepBoard call below is one button press.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")

var ns: NightState
var pb: PrepBoard
var presses: int = 0


func before_each() -> void:
	ns = K.night(0, 1, &"knight_commander")
	ns.opts.auto_place = false
	ns.gold = 99
	pb = PrepBoard.new(ns)
	presses = 0


func _press_confirm() -> bool:
	presses += 1
	return pb.confirm()


func _stock_and_buy(id: StringName) -> void:
	K.stock(ns, 0, id)
	ns.buy(0)


func test_buy_is_one_press() -> void:
	K.stock(ns, 2, &"castle_archer")
	pb.point_at_shop(2)
	assert_true(_press_confirm())
	assert_eq(presses, 1)
	assert_eq(ns.bench[0].data.id, &"castle_archer")


func test_bench_to_board_is_two_presses() -> void:
	_stock_and_buy(&"castle_archer")
	pb.point_at_bench(0)
	assert_true(_press_confirm())
	assert_eq(pb.zone, PrepBoard.Zone.BOARD, "picking up jumps the cursor onto the board")
	pb.move_cursor(Hex.Dir.W)   # a cursor move, not a press
	assert_true(_press_confirm())
	assert_eq(presses, 2)
	assert_eq(ns.board.size(), 2)
	assert_null(ns.bench[0])


func test_move_on_board_is_two_presses() -> void:
	var from: int = ns.last_hex[&"knight_commander"]
	pb.point_at_hex(from)
	assert_true(_press_confirm())
	pb.move_cursor(Hex.Dir.SE)
	assert_true(_press_confirm())
	assert_eq(presses, 2)
	assert_false(ns.board.has(from))
	assert_true(ns.board.has(pb.hex_cursor))


func test_board_to_bench_by_walking_down() -> void:
	pb.point_at_hex(ns.last_hex[&"knight_commander"])
	assert_true(_press_confirm())
	while pb.zone == PrepBoard.Zone.BOARD:
		pb.move_cursor(Hex.Dir.SE)
	assert_eq(pb.zone, PrepBoard.Zone.BENCH)
	assert_true(_press_confirm())
	assert_eq(presses, 2)
	assert_eq(ns.board.size(), 0)


func test_sell_is_one_hold_and_refunds() -> void:
	_stock_and_buy(&"shieldbearer")
	var g: int = ns.gold
	pb.point_at_bench(0)
	assert_true(pb.sell())
	assert_null(ns.bench[0])
	assert_eq(ns.gold, g + 2)


func test_sell_the_unit_in_your_hand() -> void:
	_stock_and_buy(&"shieldbearer")
	pb.point_at_bench(0)
	pb.confirm()
	pb.zone = PrepBoard.Zone.SHOP
	assert_eq(pb.sell_price(), 2)
	assert_true(pb.sell(), "hold Y in the shop sells a unit you carried there")
	assert_null(pb.held)


func test_reroll_lock_level_up_are_one_press_each() -> void:
	var g: int = ns.gold
	assert_true(pb.reroll())
	assert_true(pb.toggle_lock())
	assert_true(pb.level_up())
	assert_eq(ns.gold, g - 2 - 6)
	assert_true(ns.shop_locked)


func test_cancel_puts_it_back() -> void:
	_stock_and_buy(&"castle_archer")
	pb.point_at_bench(0)
	pb.confirm()
	assert_true(pb.cancel())
	assert_not_null(ns.bench[0], "B: it never left its slot")
	assert_eq(ns.board.size(), 1)


func test_cursor_up_is_ne_and_down_is_se() -> void:
	pb.point_at_hex(Hex.index(Vector2i(3, 6)))
	pb.move_cursor(Hex.Dir.NE)
	assert_eq(Hex.cell(pb.hex_cursor), Vector2i(3, 5), "even row 6 -> NE is (3,5)")
	pb.move_cursor(Hex.Dir.NE)
	assert_eq(Hex.cell(pb.hex_cursor), Vector2i(4, 4), "odd row 5: ties go right")


func test_zone_cycle() -> void:
	pb.zone = PrepBoard.Zone.SHOP
	pb.cycle_zone(true)
	assert_eq(pb.zone, PrepBoard.Zone.BENCH)
	pb.cycle_zone(true)
	assert_eq(pb.zone, PrepBoard.Zone.BOARD)
	pb.cycle_zone(true)
	assert_eq(pb.zone, PrepBoard.Zone.SHOP)
	pb.cycle_zone(false)
	assert_eq(pb.zone, PrepBoard.Zone.BOARD)


func test_partner_sell_is_refused_with_a_message() -> void:
	pb.point_at_hex(ns.last_hex[&"knight_commander"])
	assert_false(pb.sell())
	assert_eq(pb.last_message, "Your partner stays with you")
