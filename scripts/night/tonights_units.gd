## Tonight's units (GDD §4): each dawn the game picks 18 units (5/4/4/3/2 by cost) from your unlocked
## units; with a partner her slot comes out of her cost tier (17). The shop only sells these.
## Guarantees, in this order (the higher one wins a clash; the partner never counts):
##   1. Hang Out units (M3) are in the list.
##   2. At least 3 units with the partner's Heart 3 trait, at least 1 costing 1-2.
##   3. At least 3 units with tonight's buffed trait, at least 2 costing 1-2.
##   4. At least 2 units with each of the partner's traits, at least 1 costing 1-2.
## Only active traits are used (4+ unlocked units with it, 2+ of them costing 1-2).
## Tonight's traits (M5): once unlocks bring more than cfg.tonight_traits traits, each night keeps that
## many (the partner's traits, her Heart 3 trait and the buffed trait first, the rest at random) and
## picks units whose traits are all kept. If a cost tier runs short, other units of that cost fill it.
class_name TonightsUnits
extends RefCounted


static func active_traits(unlocked: Array[UnitData]) -> Dictionary[StringName, bool]:
	var n: Dictionary[StringName, int] = {}
	var cheap: Dictionary[StringName, int] = {}
	for u: UnitData in unlocked:
		for t: TraitData in u.traits():
			n[t.id] = n.get(t.id, 0) + 1
			if u.cost <= 2:
				cheap[t.id] = cheap.get(t.id, 0) + 1
	var out: Dictionary[StringName, bool] = {}
	for tid: StringName in n:
		if n[tid] >= 4 and cheap.get(tid, 0) >= 2:
			out[tid] = true
	return out


static func pick(cfg: EconomyConfig, unlocked: Array[UnitData], partner: UnitData, buffed_trait: StringName, rng: Pcg32) -> Array[UnitData]:
	var want := PackedInt32Array(cfg.tonight_by_cost)
	if partner != null:
		want[partner.cost - 1] = maxi(0, want[partner.cost - 1] - 1)
	var pool: Array[UnitData] = []
	for u: UnitData in unlocked:
		if partner == null or u.id != partner.id:
			pool.append(u)
	var spare: Array[UnitData] = []   # units left out by tonight's traits (they only fill short tiers)
	var kept: Dictionary[StringName, bool] = tonight_trait_set(cfg, unlocked, partner, buffed_trait, rng)
	if not kept.is_empty():
		var inside: Array[UnitData] = []
		for u: UnitData in pool:
			var ok: bool = true
			for t: TraitData in u.traits():
				if not kept.has(t.id):
					ok = false
			if ok:
				inside.append(u)
			else:
				spare.append(u)
		pool = inside
	var picked: Array[UnitData] = []
	var active: Dictionary[StringName, bool] = active_traits(unlocked)
	# Guarantees 2-4 (Hang Out comes with the day in M3).
	var asks: Array[Array] = []   # [trait id, at least, at least cheap]
	if partner != null and partner.heart3_trait != null:
		asks.append([partner.heart3_trait.id, 3, 1])
	if buffed_trait != &"":
		asks.append([buffed_trait, 3, 2])
	if partner != null:
		for t: TraitData in partner.traits():
			asks.append([t.id, 2, 1])
	for ask: Array in asks:
		var tid: StringName = ask[0]
		if not active.has(tid):
			continue
		_fill(picked, pool, want, rng, tid, ask[2], true)
		_fill(picked, pool, want, rng, tid, ask[1], false)
	# Fill every cost tier at random.
	for c: int in 5:
		var room: int = want[c] - _count_cost(picked, c + 1)
		var cands: Array[UnitData] = []
		for u: UnitData in pool:
			if u.cost == c + 1 and not picked.has(u):
				cands.append(u)
		while room > 0 and not cands.is_empty():
			var k: int = rng.bounded(cands.size())
			picked.append(cands[k])
			cands.remove_at(k)
			room -= 1
		if room > 0:
			var extra: Array[UnitData] = spare.filter(func(u: UnitData) -> bool: return u.cost == c + 1)
			while room > 0 and not extra.is_empty():
				var k2: int = rng.bounded(extra.size())
				picked.append(extra[k2])
				extra.remove_at(k2)
				room -= 1
	picked.sort_custom(func(a: UnitData, b: UnitData) -> bool: return a.cost < b.cost or (a.cost == b.cost and String(a.id) < String(b.id)))
	return picked


## Tonight's traits, or empty when your units have cfg.tonight_traits traits or fewer (no random draw then,
## so a night with only the 18 starters plays exactly as before).
static func tonight_trait_set(cfg: EconomyConfig, unlocked: Array[UnitData], partner: UnitData, buffed_trait: StringName, rng: Pcg32) -> Dictionary[StringName, bool]:
	var all: Array[StringName] = []
	for u: UnitData in unlocked:
		for t: TraitData in u.traits():
			if not all.has(t.id):
				all.append(t.id)
	var kept: Dictionary[StringName, bool] = {}
	if cfg.tonight_traits <= 0 or all.size() <= cfg.tonight_traits:
		return kept
	if partner != null:
		for t: TraitData in partner.traits():
			kept[t.id] = true
		if partner.heart3_trait != null:
			kept[partner.heart3_trait.id] = true
	if buffed_trait != &"":
		kept[buffed_trait] = true
	all.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var rest: Array[StringName] = all.filter(func(t: StringName) -> bool: return not kept.has(t))
	while kept.size() < cfg.tonight_traits and not rest.is_empty():
		var k: int = rng.bounded(rest.size())
		kept[rest[k]] = true
		rest.remove_at(k)
	return kept


static func _fill(picked: Array[UnitData], pool: Array[UnitData], want: PackedInt32Array, rng: Pcg32, tid: StringName, at_least: int, cheap_only: bool) -> void:
	var have: int = 0
	for u: UnitData in picked:
		if u.has_trait(tid) and (not cheap_only or u.cost <= 2):
			have += 1
	var cands: Array[UnitData] = []
	for u: UnitData in pool:
		if u.has_trait(tid) and not picked.has(u) and (not cheap_only or u.cost <= 2):
			cands.append(u)
	while have < at_least and not cands.is_empty():
		var k: int = rng.bounded(cands.size())
		var u: UnitData = cands[k]
		cands.remove_at(k)
		if _count_cost(picked, u.cost) >= want[u.cost - 1]:
			continue
		picked.append(u)
		have += 1


static func _count_cost(list: Array[UnitData], cost: int) -> int:
	var n: int = 0
	for u: UnitData in list:
		if u.cost == cost:
			n += 1
	return n


static func counts_by_cost(list: Array[UnitData]) -> PackedInt32Array:
	var out := PackedInt32Array([0, 0, 0, 0, 0])
	for u: UnitData in list:
		out[u.cost - 1] += 1
	return out
