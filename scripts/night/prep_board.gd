## The prep cursor and your hand (GDD §4 button map) over a NightState. Pure logic, no Nodes: the night
## screen feeds it named actions; tests drive it directly to check that every prep action takes 2
## button presses or fewer (cursor moves don't count).
##
## Zones: BOARD, BENCH and SHOP are one space, top to bottom: the bench is a row under the back row
## and the shop is a row under the bench, so the d-pad walks between them. L1/R1 also jump between zones.
## Picking up a unit leaves it in its spot until you place it (so B is free); picking up from the bench
## jumps the cursor onto the board (its last hex or the first free one), so bench -> board is A, A.
class_name PrepBoard
extends RefCounted

signal changed

enum Zone { SHOP, BENCH, BOARD, BOUNTY }

const BENCH_SLOTS: int = 9

var state: NightState
var zone: Zone = Zone.BOARD
var shop_cursor: int = 0
var bench_cursor: int = 0
var hex_cursor: int = Hex.index(Vector2i(3, 5))
## The spot of the unit in your hand (it stays there until you place it).
var held: OwnedUnit
var held_zone: NightState.Zone = NightState.Zone.BENCH
var held_index: int = -1
var last_message: String = ""
## Button presses that did something (for the "2 presses max" check in the log).
var presses: int = 0


func _init(p_state: NightState) -> void:
	state = p_state


# ---------------------------------------------------------------- queries

static func is_player_hex(h: int) -> bool:
	return h >= 0 and h < Hex.COUNT and Hex.is_player_side(h)


func shop_size() -> int:
	return state.shop.size()


func unit_under_cursor() -> OwnedUnit:
	match zone:
		Zone.BENCH:
			return state.bench[bench_cursor]
		Zone.BOARD:
			return state.board.get(hex_cursor, null)
		Zone.SHOP:
			if shop_cursor < state.shop.size() and state.shop[shop_cursor] != null:
				return OwnedUnit.new(state.shop[shop_cursor])
	return null


func is_held_spot(z: NightState.Zone, idx: int) -> bool:
	return held != null and held_zone == z and held_index == idx


# ---------------------------------------------------------------- cursor

## dir: Hex.Dir (E, NE, NW, W, SW, SE). D-pad up = NE, down = SE (nearest hex in the next row, ties go right).
func move_cursor(dir: int) -> void:
	var up: bool = dir == Hex.Dir.NE or dir == Hex.Dir.NW
	var down: bool = dir == Hex.Dir.SE or dir == Hex.Dir.SW
	var n_shop: int = maxi(1, shop_size())
	match zone:
		Zone.SHOP:
			if dir == Hex.Dir.E:
				shop_cursor = mini(shop_cursor + 1, n_shop - 1)
			elif dir == Hex.Dir.W:
				shop_cursor = maxi(shop_cursor - 1, 0)
			elif up:
				zone = Zone.BENCH
				bench_cursor = clampi(FixedMath.floor_div(shop_cursor * (BENCH_SLOTS - 1) + 2, maxi(1, n_shop - 1)), 0, BENCH_SLOTS - 1)
		Zone.BENCH:
			if dir == Hex.Dir.E:
				bench_cursor = mini(bench_cursor + 1, BENCH_SLOTS - 1)
			elif dir == Hex.Dir.W:
				bench_cursor = maxi(bench_cursor - 1, 0)
			elif up:
				zone = Zone.BOARD
				hex_cursor = Hex.index(Vector2i(bench_to_col(bench_cursor), Hex.BACK_ROW))
			elif down:
				zone = Zone.SHOP
				shop_cursor = clampi(FixedMath.floor_div(bench_cursor * (n_shop - 1) + 4, BENCH_SLOTS - 1), 0, n_shop - 1)
		Zone.BOARD:
			var n: int = Hex.step(hex_cursor, dir)
			if n != Hex.INVALID and is_player_hex(n):
				hex_cursor = n
			elif n == Hex.INVALID and down:
				zone = Zone.BENCH
				bench_cursor = col_to_bench(Hex.cell(hex_cursor).x)
			elif up and state.can_toggle_bounty():
				# Up from the front row (toward the enemy ghosts) reaches the Bounty pennant (GDD §3).
				zone = Zone.BOUNTY
		Zone.BOUNTY:
			if down or dir == Hex.Dir.W:
				zone = Zone.BOARD
	changed.emit()


## Hover with a mouse: jump straight to a hex, bench slot or shop slot.
func point_at_hex(h: int) -> void:
	if is_player_hex(h):
		zone = Zone.BOARD
		hex_cursor = h
		changed.emit()


func point_at_bench(slot: int) -> void:
	zone = Zone.BENCH
	bench_cursor = clampi(slot, 0, BENCH_SLOTS - 1)
	changed.emit()


func point_at_shop(slot: int) -> void:
	zone = Zone.SHOP
	shop_cursor = clampi(slot, 0, maxi(0, shop_size() - 1))
	changed.emit()


static func col_to_bench(col: int) -> int:
	return FixedMath.floor_div(col * 8 + 3, 6)


static func bench_to_col(slot: int) -> int:
	return FixedMath.floor_div(slot * 6 + 4, 8)


## L1 / R1: shop -> bench -> board -> shop (-> Bounty before the big fight, when it can be switched).
func cycle_zone(forward: bool) -> void:
	var n: int = 4 if state.can_toggle_bounty() else 3
	var z: int = (int(zone) + (1 if forward else n - 1)) % n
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
			return _did(state.buy(shop_cursor))
		Zone.BENCH:
			if held == null:
				return _pick(NightState.Zone.BENCH, bench_cursor)
			return _place(NightState.Zone.BENCH, bench_cursor)
		Zone.BOARD:
			if held == null:
				return _pick(NightState.Zone.BOARD, hex_cursor)
			return _place(NightState.Zone.BOARD, hex_cursor)
		Zone.BOUNTY:
			return _did(state.toggle_bounty())
	return false


## B: cancel / put back (the unit never left its spot).
func cancel() -> bool:
	if held == null:
		return false
	held = null
	changed.emit()
	return true


## Hold Y: sell the unit in your hand, or the one under the cursor.
func sell() -> bool:
	if held != null:
		var ok: bool = state.sell(held_zone, held_index)
		if ok:
			held = null
		return _did(ok)
	match zone:
		Zone.BENCH:
			return _did(state.sell(NightState.Zone.BENCH, bench_cursor))
		Zone.BOARD:
			return _did(state.sell(NightState.Zone.BOARD, hex_cursor))
	return _fail("Nothing to sell here")


## Price shown on the hold ring.
func sell_price() -> int:
	var u: OwnedUnit = held if held != null else (unit_under_cursor() if zone != Zone.SHOP else null)
	return 0 if u == null or u.is_partner else u.paid


func reroll() -> bool:
	return _did(state.reroll())


func toggle_lock() -> bool:
	return _did(state.toggle_lock())


func level_up() -> bool:
	return _did(state.level_up())


func _pick(z: NightState.Zone, idx: int) -> bool:
	var u: OwnedUnit = state.unit_at(z, idx)
	if u == null:
		return _fail("Empty")
	held = u
	held_zone = z
	held_index = idx
	if z == NightState.Zone.BENCH:
		# Jump onto the board: last hex this night if free, else the first free hex from the front.
		zone = Zone.BOARD
		var h: int = state.last_hex.get(u.data.id, Hex.INVALID)
		if h == Hex.INVALID or state.board.has(h):
			h = _first_free_hex()
		if h != Hex.INVALID:
			hex_cursor = h
	presses += 1
	changed.emit()
	return true


func _place(z: NightState.Zone, idx: int) -> bool:
	var ok: bool = state.move(held_zone, held_index, z, idx)
	if ok:
		held = null
	return _did(ok)


func _first_free_hex() -> int:
	for row: int in range(Hex.PLAYER_FIRST_ROW, Hex.ROWS):
		for col: int in [3, 2, 4, 1, 5, 0, 6]:
			var h: int = Hex.index(Vector2i(col, row))
			if not state.board.has(h):
				return h
	return Hex.INVALID


func _did(ok: bool) -> bool:
	if ok:
		presses += 1
		last_message = ""
	else:
		last_message = state.last_message
	changed.emit()
	return ok


func _fail(msg: String) -> bool:
	last_message = msg
	changed.emit()
	return false
