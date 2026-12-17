## Tonight's units (GDD §4 "The Company"): all of your company is in the shop every night, except your
## partner (she starts on your bench). Run 1 uses the 18 starters; from run 2 the 2 recruits join (20).
class_name TonightsUnits
extends RefCounted


## Units per trait in this list.
static func trait_units(list: Array[UnitData]) -> Dictionary[StringName, int]:
	var n: Dictionary[StringName, int] = {}
	for u: UnitData in list:
		for t: TraitData in u.traits():
			n[t.id] = n.get(t.id, 0) + 1
	return n


## Traits that are really in play: 4+ units with it, 2+ of them costing 1-2.
static func active_traits(unlocked: Array[UnitData]) -> Dictionary[StringName, bool]:
	var n: Dictionary[StringName, int] = trait_units(unlocked)
	var cheap: Dictionary[StringName, int] = {}
	for u: UnitData in unlocked:
		if u.cost <= 2:
			for t: TraitData in u.traits():
				cheap[t.id] = cheap.get(t.id, 0) + 1
	var out: Dictionary[StringName, bool] = {}
	for tid: StringName in n:
		if n[tid] >= 4 and cheap.get(tid, 0) >= 2:
			out[tid] = true
	return out


## The shop's units tonight: the company without the partner, cheapest first.
static func pick(company: Array[UnitData], partner: UnitData) -> Array[UnitData]:
	var picked: Array[UnitData] = []
	for u: UnitData in company:
		if partner == null or u.id != partner.id:
			picked.append(u)
	picked.sort_custom(func(a: UnitData, b: UnitData) -> bool: return a.cost < b.cost or (a.cost == b.cost and String(a.id) < String(b.id)))
	return picked


static func counts_by_cost(list: Array[UnitData]) -> PackedInt32Array:
	var out := PackedInt32Array([0, 0, 0, 0, 0])
	for u: UnitData in list:
		out[u.cost - 1] += 1
	return out
