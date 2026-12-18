## The board grid (GDD section 5): 7 x 8 hexes, fixed neighbor order E, NE, NW, W, SW, SE.
extends GutTest


func test_board_halves() -> void:
	assert_eq(Hex.COUNT, 56)
	assert_false(Hex.is_player_side(Hex.index(Vector2i(6, 3))))
	assert_true(Hex.is_player_side(Hex.index(Vector2i(0, 4))))


func test_neighbor_order_even_row() -> void:
	var n: PackedInt32Array = Hex.neighbors(Hex.index(Vector2i(3, 4)))
	var cells: Array[Vector2i] = []
	for i: int in n:
		cells.append(Hex.cell(i))
	assert_eq(cells, [Vector2i(4, 4), Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 4), Vector2i(2, 5), Vector2i(3, 5)])


func test_neighbor_order_odd_row() -> void:
	var n: PackedInt32Array = Hex.neighbors(Hex.index(Vector2i(3, 5)))
	var cells: Array[Vector2i] = []
	for i: int in n:
		cells.append(Hex.cell(i))
	assert_eq(cells, [Vector2i(4, 5), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 5), Vector2i(3, 6), Vector2i(4, 6)])


func test_corner_has_fewer_neighbors() -> void:
	assert_eq(Hex.neighbors(0).size(), 2)


func test_distance() -> void:
	assert_eq(Hex.distance(Hex.index(Vector2i(0, 0)), Hex.index(Vector2i(0, 0))), 0)
	assert_eq(Hex.distance(Hex.index(Vector2i(3, 4)), Hex.index(Vector2i(3, 5))), 1)
	assert_eq(Hex.distance(Hex.index(Vector2i(0, 0)), Hex.index(Vector2i(6, 0))), 6)
	assert_eq(Hex.distance(Hex.index(Vector2i(3, 0)), Hex.index(Vector2i(3, 7))), 7)
	# Every neighbor is at distance 1.
	for i: int in Hex.COUNT:
		for n: int in Hex.neighbors(i):
			assert_eq(Hex.distance(i, n), 1)
