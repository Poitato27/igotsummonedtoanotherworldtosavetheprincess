## BFS on the hex grid (GDD section 5 "Moving and blocking"). No AStar or Navigation nodes.
## Units block hexes (1 per hex); the walls array marks them.
## Buffers are reused between calls, so a search allocates nothing.
class_name HexPathing
extends RefCounted

var dist: PackedInt32Array = PackedInt32Array()
var parent: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	dist.resize(Hex.COUNT)
	parent.resize(Hex.COUNT)
	_queue.resize(Hex.COUNT)


## Fills `dist` / `parent` with steps from `start` over hexes that are not walls.
## The start hex is always allowed (a unit standing on its own hex). Unreached = -1.
func search_from(start: int, walls: PackedByteArray) -> void:
	dist.fill(-1)
	parent.fill(-1)
	var head: int = 0
	var tail: int = 0
	dist[start] = 0
	_queue[tail] = start
	tail += 1
	while head < tail:
		var h: int = _queue[head]
		head += 1
		var d: int = dist[h] + 1
		for n: int in Hex.neighbors(h):
			if dist[n] == -1 and walls[n] == 0:
				dist[n] = d
				parent[n] = h
				_queue[tail] = n
				tail += 1


## First step on the way from the search start to `goal` (needs search_from first). -1 if unreached.
func first_step_to(goal: int) -> int:
	if dist[goal] <= 0:
		return -1
	var h: int = goal
	while dist[h] > 1:
		h = parent[h]
	return h

