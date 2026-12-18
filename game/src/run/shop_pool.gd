## The shared pool of shop copies (GDD section 5, "Copies in the shop"): 11 / 15 / 12 / 10 / 9 copies of
## each unit by cost (EconomyConfig.pool_copies; shop odds: EconomyConfig.shop_odds). Units you own and
## units showing in the shop are out of the pool.
class_name ShopPool
extends RefCounted

var content: ContentSet
var left: Dictionary[StringName, int] = {}
## The Barracks' Muster: trait id -> times bought. Each makes that trait's units 50% more likely.
var muster: Dictionary = {}


func _init(p_content: ContentSet) -> void:
	content = p_content
	for u: UnitData in content.units:
		left[u.id] = max_copies(u)


func count(d: UnitData) -> int:
	return left.get(d.id, 0)


func take(d: UnitData, n: int = 1) -> void:
	left[d.id] = maxi(0, left.get(d.id, 0) - n)


func give(d: UnitData, n: int = 1) -> void:
	left[d.id] = mini(max_copies(d), left.get(d.id, 0) + n)


## Copies of a unit in a full pool.
static func max_copies(d: UnitData) -> int:
	return EconomyConfig.main().pool_copies[clampi(d.cost, 1, 5) - 1]


## Shop odds in % by cost 1..5 for a Keep tier.
static func odds(keep_tier: int) -> Array:
	return EconomyConfig.main().shop_odds[clampi(keep_tier, 1, 4) - 1]


## Rolls one shop slot and takes it out of the pool. Null if the pool is empty for every open cost.
## `row_override`: other odds for tonight (the Gatehouse's Open the gate), or [] for the normal ones.
func roll(rng: Pcg32, keep_tier: int, row_override: Array = []) -> UnitData:
	var row: Array = odds(keep_tier) if row_override.is_empty() else row_override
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
		total += _weight(u)
	if total <= 0:
		return null
	var r: int = rng.bounded(total)
	for u: UnitData in units:
		r -= _weight(u)
		if r < 0:
			return u
	return null


## Copies left, or with a Muster: copies x (2 + musters of its traits), so each Muster is +50%.
func _weight(u: UnitData) -> int:
	if muster.is_empty():
		return count(u)
	var m: int = 0
	for t: TraitData in u.traits:
		m += int(muster.get(t.id, 0))
	return count(u) * (2 + m)
