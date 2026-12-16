## GDD §4 button map: every prep action takes 2 button presses or fewer (cursor moves don't count).
## Each PrepBoard call below is one button press.
extends GutTest

var cs: ContentSet
var pb: PrepBoard
var presses: int = 0


func before_each() -> void:
	cs = FightTestKit.content()
	pb = PrepBoard.new(cs.units)
	pb.level = 3
	presses = 0


func _press_confirm() -> bool:
	presses += 1
	return pb.confirm()


func test_buy_is_one_press() -> void:
	pb.point_at_shop(2)
	assert_true(_press_confirm())
	assert_eq(presses, 1)
	assert_eq(pb.bench[0].data.id, &"gate_warden")


func test_bench_to_board_is_two_presses() -> void:
	pb.buy(0)
	pb.point_at_bench(0)
	assert_true(_press_confirm())
	assert_eq(pb.zone, PrepBoard.Zone.BOARD, "picking up jumps the cursor onto the board")
	pb.move_cursor(Hex.Dir.E)   # a cursor move, not a press
	assert_true(_press_confirm())
	assert_eq(presses, 2)
	assert_eq(pb.board_count(), 1)
	assert_null(pb.bench[0])


func test_move_on_board_is_two_presses() -> void:
	pb.buy(0)
	pb.point_at_bench(0)
	pb.confirm()
	pb.confirm()
	var from: int = pb.hex_cursor
	presses = 0
	assert_true(_press_confirm())
	pb.move_cursor(Hex.Dir.SE)
	assert_true(_press_confirm())
	assert_eq(presses, 2)
	assert_false(pb.board.has(from))
	assert_true(pb.board.has(pb.hex_cursor))


func test_board_to_bench_by_walking_down() -> void:
	pb.buy(0)
	pb.point_at_bench(0)
	pb.confirm()
	pb.confirm()
	presses = 0
	assert_true(_press_confirm())
	while pb.zone == PrepBoard.Zone.BOARD:
		pb.move_cursor(Hex.Dir.SE)
	assert_eq(pb.zone, PrepBoard.Zone.BENCH)
	assert_true(_press_confirm())
	assert_eq(presses, 2)
	assert_eq(pb.board_count(), 0)


func test_sell_is_one_hold() -> void:
	pb.buy(0)
	pb.point_at_bench(0)
	assert_true(pb.sell())
	assert_null(pb.bench[0])


func test_unit_limit_is_the_level() -> void:
	for i: int in 4:
		pb.buy(i)
	for i: int in 3:
		pb.point_at_bench(i)
		pb.confirm()
		pb.confirm()
	assert_eq(pb.board_count(), 3)
	pb.point_at_bench(3)
	pb.confirm()
	assert_false(pb.confirm(), "board full at level 3")
	assert_eq(pb.last_message, "Board full (3/3)")


func test_swap_never_breaks_the_limit() -> void:
	for i: int in 4:
		pb.buy(i)
	for i: int in 3:
		pb.point_at_bench(i)
		pb.confirm()
		pb.confirm()
	var target: int = pb.board.keys()[0]
	pb.point_at_bench(3)
	pb.confirm()
	pb.point_at_hex(target)
	assert_true(pb.confirm(), "placing on a taken hex swaps")
	assert_eq(pb.board_count(), 3)
	assert_not_null(pb.bench[3], "the swapped unit went back to the bench")


func test_cancel_puts_it_back() -> void:
	pb.buy(0)
	pb.point_at_bench(0)
	pb.confirm()
	assert_true(pb.cancel())
	assert_not_null(pb.bench[0], "B puts it back")
	assert_eq(pb.board_count(), 0)


func test_bench_full() -> void:
	for i: int in PrepBoard.BENCH_SIZE:
		assert_true(pb.buy(0))
	assert_false(pb.buy(0))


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
