## The fight board: a hex grid, 7 wide x 8 deep (enemy rows 0-3, your rows 4-7). GDD section 5.
## Offset layout "odd-r": odd rows sit half a hex to the right. A hex is stored as its index
## (row * 7 + column), so "by hex index" ordering is row first, then column.
## Neighbor order is fixed everywhere: E, NE, NW, W, SW, SE.
class_name Hex
extends RefCounted

const COLS: int = 7
const ROWS: int = 8
const COUNT: int = COLS * ROWS
const PLAYER_FIRST_ROW: int = 4
const BACK_ROW: int = 7
const INVALID: int = -1

enum Dir { E, NE, NW, W, SW, SE }

const _EVEN: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const _ODD: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)]

static var _neighbors: Array[PackedInt32Array] = []
static var _dist: PackedInt32Array = PackedInt32Array()


static func index(cell: Vector2i) -> int:
	return cell.y * COLS + cell.x


static func cell(i: int) -> Vector2i:
	return Vector2i(i % COLS, i / COLS)


static func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < COLS and c.y >= 0 and c.y < ROWS


static func is_player_side(i: int) -> bool:
	return i / COLS >= PLAYER_FIRST_ROW


## Neighbor in one direction, or INVALID off the board.
static func step(i: int, dir: int) -> int:
	var c: Vector2i = cell(i)
	var d: Vector2i = (_ODD if (c.y & 1) == 1 else _EVEN)[dir]
	var n: Vector2i = c + d
	return index(n) if in_bounds(n) else INVALID


## Neighbors on the board, in the fixed order E, NE, NW, W, SW, SE.
static func neighbors(i: int) -> PackedInt32Array:
	_ensure_tables()
	return _neighbors[i]


static func distance(a: int, b: int) -> int:
	_ensure_tables()
	return _dist[a * COUNT + b]


static func _cube(i: int) -> Vector3i:
	var c: Vector2i = cell(i)
	var x: int = c.x - ((c.y - (c.y & 1)) >> 1)
	var z: int = c.y
	return Vector3i(x, -x - z, z)


static func _ensure_tables() -> void:
	if not _neighbors.is_empty():
		return
	_neighbors.resize(COUNT)
	for i: int in COUNT:
		var list := PackedInt32Array()
		for d: int in 6:
			var n: int = step(i, d)
			if n != INVALID:
				list.append(n)
		_neighbors[i] = list
	_dist.resize(COUNT * COUNT)
	for a: int in COUNT:
		var ca: Vector3i = _cube(a)
		for b: int in COUNT:
			var cb: Vector3i = _cube(b)
			_dist[a * COUNT + b] = maxi(maxi(absi(ca.x - cb.x), absi(ca.y - cb.y)), absi(ca.z - cb.z))
