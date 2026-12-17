## Shop odds (GDD §4): the % per cost for your level, with the short-tier rule.
## If a cost tier has fewer units tonight than in your company (your partner is one short), its odds shrink by the same share
## (odds x units tonight / normal), and the rest is shared over the other cost tiers in line with
## their odds. Weights are whole numbers (per 100,000), so the sim stays integer-only.
class_name ShopOdds
extends RefCounted

const SCALE: int = 1000   # % x 1000 = per 100,000


## tonight_counts[c] = units of cost c+1 in tonight's shop list; normal[c] = units of that cost in the company.
static func weights(cfg: EconomyConfig, level: int, tonight_counts: PackedInt32Array, normal_counts: PackedInt32Array) -> PackedInt32Array:
	var row: PackedInt32Array = cfg.odds_row(level)
	var w := PackedInt32Array()
	w.resize(5)
	var freed: int = 0
	var short := PackedByteArray()
	short.resize(5)
	for c: int in 5:
		w[c] = row[c] * SCALE
		var normal: int = normal_counts[c] if c < normal_counts.size() else 0
		var n: int = tonight_counts[c] if c < tonight_counts.size() else 0
		if n < normal and normal > 0:
			var keep: int = FixedMath.floor_div(w[c] * n, normal)
			freed += w[c] - keep
			w[c] = keep
			short[c] = 1
	if freed == 0:
		return w
	var share_base: int = 0
	for c: int in 5:
		if short[c] == 0:
			share_base += row[c] * SCALE
	if share_base == 0:
		return w
	var given: int = 0
	var biggest: int = -1
	for c: int in 5:
		if short[c] == 0 and row[c] > 0:
			var add: int = FixedMath.floor_div(freed * row[c] * SCALE, share_base)
			w[c] += add
			given += add
			if biggest < 0 or row[c] > row[biggest]:
				biggest = c
	# Rounding left-overs go to the tier with the highest odds (lowest cost on a tie).
	w[biggest] += freed - given
	return w
