## Where the hexes and bench slots are on the board painting (art/board/board.jpg, 1920x1088).
## Everything on the board is placed in these painting pixels; BoardView scales the whole stage
## to fit its board rect. Numbers measured on the painting (screen_mocks/grid.py).
class_name BoardGeometry
extends RefCounted

const IMAGE_SIZE := Vector2(1920, 1088)
## Field edges: (y, x left, x right) at the top and bottom, straight lines between.
const TOP := Vector3(150, 600, 1350)
const BOTTOM := Vector3(735, 478, 1462)
const ROW_Y: Array[float] = [183.0, 240.0, 298.0, 357.0, 437.0, 520.0, 604.0, 690.0]
## Bench slots on the painted wall. A 10-slot bench (castle level 2, GDD section 6) squeezes 10 slots
## between the same first and last spots (set_bench_slots).
const BENCH_SLOTS: int = 9
const PAINTED_BENCH_SLOTS: int = 9
const BENCH_X0: float = 486.0
const BENCH_STEP: float = 117.5
## Center of the last slot of a 9-slot bench: a longer bench (castle level 2) squeezes its slots
## between BENCH_X0 and this, so the wall layout never grows past the painted wall.
const BENCH_X1: float = BENCH_X0 + BENCH_STEP * 8.0
const BENCH_Y: float = 795.0
## Part of the painting that must always show (field, wall and bench). Fit into the board rect.
const FOCUS := Rect2(440, 30, 1050, 825)
## Hex width at the player's front row; unit sizes are relative to it.
const REF_HEX_W: float = 115.0

## Slots on the bench now (BoardView sets it from run.bench.size(); at least BENCH_SLOTS).
static var bench_slots: int = BENCH_SLOTS


## Sets how many bench slots the wall shows (the run's bench size; never fewer than BENCH_SLOTS).
static func set_bench_slots(n: int) -> void:
	bench_slots = maxi(BENCH_SLOTS, n)


## Distance between two bench slots: BENCH_STEP, or less when more slots share the wall.
static func bench_step() -> float:
	if bench_slots <= 1:
		return BENCH_STEP
	return minf(BENCH_STEP, (BENCH_X1 - BENCH_X0) / float(bench_slots - 1))


## How much smaller bench units stand when slots are closer than BENCH_STEP (1 on a 9-slot bench).
static func bench_squeeze() -> float:
	return bench_step() / BENCH_STEP


static func _edges(y: float) -> Vector2:
	var t: float = (y - TOP.x) / (BOTTOM.x - TOP.x)
	return Vector2(lerpf(TOP.y, BOTTOM.y, t), lerpf(TOP.z, BOTTOM.z, t))


## Hex width (painting pixels) on a row.
static func hex_width(row: int) -> float:
	var e: Vector2 = _edges(ROW_Y[row])
	return (e.y - e.x) / 7.5


## Center of a hex on the painting.
static func hex_center(i: int) -> Vector2:
	var c: Vector2i = Hex.cell(i)
	var e: Vector2 = _edges(ROW_Y[c.y])
	var w: float = (e.y - e.x) / 7.5
	var off: float = 0.5 if (c.y & 1) == 1 else 0.0
	return Vector2(e.x + w * (c.x + 0.5 + off), ROW_Y[c.y])


static func bench_center(slot: int) -> Vector2:
	return Vector2(BENCH_X0 + slot * bench_step(), BENCH_Y)


## Unit size factor at a painting point (perspective: farther rows are smaller).
static func depth_scale(p: Vector2) -> float:
	var y: float = clampf(p.y, ROW_Y[0], BENCH_Y)
	var e: Vector2 = _edges(minf(y, BOTTOM.x + 60.0))
	return ((e.y - e.x) / 7.5) / REF_HEX_W


## Hex under a painting point, or Hex.INVALID.
static func hex_at(p: Vector2) -> int:
	var best: int = Hex.INVALID
	var best_d: float = INF
	for i: int in Hex.COUNT:
		var c: Vector2 = hex_center(i)
		var w: float = hex_width(Hex.cell(i).y)
		var d: Vector2 = p - c
		# Hexes are squashed by the camera: about 0.75 as tall as wide.
		var dist: float = Vector2(d.x, d.y / 0.75).length()
		if dist < w * 0.55 and dist < best_d:
			best_d = dist
			best = i
	return best


## Bench slot under a painting point, or -1.
static func bench_at(p: Vector2) -> int:
	var step: float = bench_step()
	for s: int in bench_slots:
		var c: Vector2 = bench_center(s)
		if absf(p.x - c.x) < step * 0.5 and p.y > c.y - 95.0 and p.y < c.y + 50.0:
			return s
	return -1
