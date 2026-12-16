## Prep logic: shop zone, bench (9 slots) and your half of the board, with one cursor (GDD §4 button map).
## Pure logic, no Nodes: PrepController feeds it named actions; tests drive it directly to check that
## every prep action takes 2 button presses or fewer (cursor moves don't count).
##
## Zones: BOARD, BENCH and SHOP are one space, top to bottom: the bench is a row under the back row
## and the shop is a row under the bench, so the d-pad walks between them. L1/R1 also jump between zones.
## Picking up a unit from the bench jumps the cursor onto the board (its last hex or the first free one),
## so bench -> board is A, (cursor moves), A.
##
## M1: the shop gives a free copy of any of the 6 units (gold, odds and copies come in M2a).
class_name PrepBoard
extends RefCounted

signal changed

enum Zone { SHOP, BENCH, BOARD }

const BENCH_SIZE: int = 9

var shop_units: Array[UnitData] = []
var bench: Array[OwnedUnit] = []
var board: Dictionary[int, OwnedUnit] = {}      # hex -> unit
var level: int = 3

var zone: Zone = Zone.BOARD
var shop_cursor: int = 0
var bench_cursor: int = 0
var hex_cursor: int = Hex.index(Vector2i(3, 5))
## The unit in your hand, and where it came from (to put it back on B).
var held: OwnedUnit
var held_from_zone: Zone = Zone.BENCH
var held_from_index: int = -1
var last_hex: Dictionary[StringName, int] = {}
var last_message: String = ""


func _init(p_shop_units: Array[UnitData] = []) -> void:
	shop_units = p_shop_units
	bench.resize(BENCH_SIZE)


# ---------------------------------------------------------------- queries

func board_count() -> int:
	return board.size()


func can_place_more() -> bool:
	return board.size() < level


static func is_player_hex(h: int) -> bool:
	return h >= 0 and h < Hex.COUNT and Hex.is_player_side(h)


func unit_under_cursor() -> OwnedUnit:
	match zone:
		Zone.BENCH:
			return bench[bench_cursor]
		Zone.BOARD:
			return board.get(hex_cursor, null)
		Zone.SHOP:
			if shop_cursor < shop_units.size():
				return OwnedUnit.new(shop_units[shop_cursor])
	return null


func bench_free_slot() -> int:
	for i: int in BENCH_SIZE:
		if bench[i] == null:
			return i
	return -1


func placements() -> Array[UnitPlacement]:
	var out: Array[UnitPlacement] = []
	for h: int in board:
		out.append(UnitPlacement.new(board[h].data, board[h].star, h))
	return out


# ---------------------------------------------------------------- cursor

## dir: Hex.Dir (E, NE, NW, W, SW, SE). D-pad up = NE, down = SE (nearest hex in the next row, ties go right).
func move_cursor(dir: int) -> void:
	var up: bool = dir == Hex.Dir.NE or dir == Hex.Dir.NW
	var down: bool = dir == Hex.Dir.SE or dir == Hex.Dir.SW
	match zone:
		Zone.SHOP:
			if dir == Hex.Dir.E:
				shop_cursor = mini(shop_cursor + 1, shop_units.size() - 1)
			elif dir == Hex.Dir.W:
				shop_cursor = maxi(shop_cursor - 1, 0)
			elif up:
				zone = Zone.BENCH
				bench_cursor = clampi(FixedMath.floor_div(shop_cursor * (BENCH_SIZE - 1) + 2, maxi(1, shop_units.size() - 1)), 0, BENCH_SIZE - 1)
		Zone.BENCH:
			if dir == Hex.Dir.E:
				bench_cursor = mini(bench_cursor + 1, BENCH_SIZE - 1)
			elif dir == Hex.Dir.W:
				bench_cursor = maxi(bench_cursor - 1, 0)
			elif up:
				zone = Zone.BOARD
				hex_cursor = Hex.index(Vector2i(bench_to_col(bench_cursor), Hex.BACK_ROW))
			elif down and not shop_units.is_empty():
				zone = Zone.SHOP
				shop_cursor = clampi(FixedMath.floor_div(bench_cursor * (shop_units.size() - 1) + 4, BENCH_SIZE - 1), 0, shop_units.size() - 1)
		Zone.BOARD:
			var n: int = Hex.step(hex_cursor, dir)
			if n != Hex.INVALID and is_player_hex(n):
				hex_cursor = n
			elif n == Hex.INVALID and down:
				zone = Zone.BENCH
				bench_cursor = col_to_bench(Hex.cell(hex_cursor).x)
	changed.emit()


## Hover with a mouse: jump straight to a hex or bench slot.
func point_at_hex(h: int) -> void:
	if is_player_hex(h):
		zone = Zone.BOARD
		hex_cursor = h
		changed.emit()


func point_at_bench(slot: int) -> void:
	zone = Zone.BENCH
	bench_cursor = clampi(slot, 0, BENCH_SIZE - 1)
	changed.emit()


func point_at_shop(slot: int) -> void:
	zone = Zone.SHOP
	shop_cursor = clampi(slot, 0, shop_units.size() - 1)
	changed.emit()


static func col_to_bench(col: int) -> int:
	return FixedMath.floor_div(col * 8 + 3, 6)


static func bench_to_col(slot: int) -> int:
	return FixedMath.floor_div(slot * 6 + 4, 8)


## L1 / R1: shop -> bench -> board -> shop.
func cycle_zone(forward: bool) -> void:
	var z: int = (int(zone) + (1 if forward else 2)) % 3
	zone = z as Zone
	changed.emit()


# ---------------------------------------------------------------- actions (each is one button press)

## A: buy / pick up / place.
func confirm() -> bool:
	last_message = ""
	match zone:
		Zone.SHOP:
			if held != null:
				return _fail("Hold Y to sell, or B to put it back")
			return buy(shop_cursor)
		Zone.BENCH:
			if held == null:
				return _pick_from_bench(bench_cursor)
			return _drop_on_bench(bench_cursor)
		Zone.BOARD:
			if held == null:
				return _pick_from_board(hex_cursor)
			return _drop_on_board(hex_cursor)
	return false


## B: cancel / put back.
func cancel() -> bool:
	if held == null:
		return false
	if held_from_zone == Zone.BOARD and not board.has(held_from_index):
		board[held_from_index] = held
	elif held_from_zone == Zone.BENCH and bench[held_from_index] == null:
		bench[held_from_index] = held
	else:
		var s: int = bench_free_slot()
		if s < 0:
			return _fail("No room to put it back")
		bench[s] = held
	held = null
	changed.emit()
	return true


## Hold Y: sell the unit in your hand, or the one under the cursor (M1: it just leaves; gold comes in M2a).
func sell() -> bool:
	if held != null:
		held = null
		changed.emit()
		return true
	match zone:
		Zone.BENCH:
			if bench[bench_cursor] != null:
				bench[bench_cursor] = null
				changed.emit()
				return true
		Zone.BOARD:
			if board.has(hex_cursor):
				board.erase(hex_cursor)
				changed.emit()
				return true
	return _fail("Nothing to sell here")


func buy(slot: int) -> bool:
	if slot < 0 or slot >= shop_units.size():
		return false
	var s: int = bench_free_slot()
	if s < 0:
		return _fail("Bench is full")
	bench[s] = OwnedUnit.new(shop_units[slot])
	changed.emit()
	return true


func _pick_from_bench(slot: int) -> bool:
	if bench[slot] == null:
		return _fail("Empty slot")
	held = bench[slot]
	bench[slot] = null
	held_from_zone = Zone.BENCH
	held_from_index = slot
	# Jump onto the board: last hex this run if free, else the first free hex from the front.
	zone = Zone.BOARD
	var h: int = last_hex.get(held.data.id, Hex.INVALID)
	if h == Hex.INVALID or board.has(h):
		h = _first_free_hex()
	if h != Hex.INVALID:
		hex_cursor = h
	changed.emit()
	return true


func _pick_from_board(h: int) -> bool:
	if not board.has(h):
		return _fail("Empty hex")
	held = board[h]
	board.erase(h)
	held_from_zone = Zone.BOARD
	held_from_index = h
	changed.emit()
	return true


func _drop_on_board(h: int) -> bool:
	if board.has(h):
		# Swap: the unit there goes where yours came from.
		var other: OwnedUnit = board[h]
		board[h] = held
		last_hex[held.data.id] = h
		if held_from_zone == Zone.BOARD:
			board[held_from_index] = other
		else:
			bench[held_from_index] = other
		held = null
		changed.emit()
		return true
	if held_from_zone != Zone.BOARD and not can_place_more():
		return _fail("Board full (%d/%d)" % [board.size(), level])
	board[h] = held
	last_hex[held.data.id] = h
	held = null
	changed.emit()
	return true


func _drop_on_bench(slot: int) -> bool:
	var other: OwnedUnit = bench[slot]
	bench[slot] = held
	held = null
	if other != null:
		if held_from_zone == Zone.BOARD:
			board[held_from_index] = other
		else:
			bench[held_from_index] = other
	changed.emit()
	return true


func _first_free_hex() -> int:
	for row: int in range(Hex.PLAYER_FIRST_ROW, Hex.ROWS):
		for col: int in [3, 2, 4, 1, 5, 0, 6]:
			var h: int = Hex.index(Vector2i(col, row))
			if not board.has(h):
				return h
	return Hex.INVALID


func _fail(msg: String) -> bool:
	last_message = msg
	changed.emit()
	return false
