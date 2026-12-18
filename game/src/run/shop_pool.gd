## The shared pool of shop copies (GDD section 5, "Copies in the shop"): 11 / 15 / 12 / 10 / 9 copies of
## each unit by cost. Units you own and units showing in the shop are out of the pool.
class_name ShopPool
extends RefCounted

const COPIES: Array[int] = [11, 15, 12, 10, 9]
## Shop odds in % by Keep tier (rows) and cost (columns).
const ODDS: Array[Array] = [
	[70, 30, 0, 0, 0],
	[45, 35, 20, 0, 0],
	[30, 33, 25, 12, 0],
	[20, 27, 28, 18, 7],
]

var content: ContentSet
var left: Dictionary[StringName, int] = {}


func _init(p_content: ContentSet) -> void:
	content = p_content
	for u: UnitData in content.units:
		left[u.id] = COPIES[clampi(u.cost, 1, 5) - 1]


func count(d: UnitData) -> int:
	return left.get(d.id, 0)


func take(d: UnitData, n: int = 1) -> void:
	left[d.id] = maxi(0, left.get(d.id, 0) - n)


func give(d: UnitData, n: int = 1) -> void:
	left[d.id] = mini(COPIES[clampi(d.cost, 1, 5) - 1], left.get(d.id, 0) + n)


static func odds(keep_tier: int) -> Array:
	return ODDS[clampi(keep_tier, 1, 4) - 1]


## Rolls one shop slot and takes it out of the pool. Null if the pool is empty for every open cost.
func roll(rng: Pcg32, keep_tier: int) -> UnitData:
	var row: Array = odds(keep_tier)
	var r: int = rng.bounded(100)
	var cost: int = 1
	var acc: int = 0
	for i: int in 5:
		acc += int(row[i])
		if r < acc:
			cost = i + 1
			break
	# An empty cost falls back to the next cheaper one, then the dearer ones that are open.
	var order: Array[int] = []
	for c: int in range(cost, 0, -1):
		order.append(c)
	for c: int in range(cost + 1, 6):
		if int(row[c - 1]) > 0:
			order.append(c)
	for c: int in order:
		var pick: UnitData = _pick_of_cost(rng, c)
		if pick != null:
			take(pick)
			return pick
	return null


func _pick_of_cost(rng: Pcg32, cost: int) -> UnitData:
	var total: int = 0
	var units: Array[UnitData] = content.units_of_cost(cost)
	for u: UnitData in units:
		total += count(u)
	if total <= 0:
		return null
	var r: int = rng.bounded(total)
	for u: UnitData in units:
		r -= count(u)
		if r < 0:
			return u
	return null
