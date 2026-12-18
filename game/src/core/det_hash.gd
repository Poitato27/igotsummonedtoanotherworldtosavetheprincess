## Our own hash (SplitMix64 finalizer), used for seeds and for event-log hashes (GDD section 11).
## Every random stream is seeded with hash(run_seed, stream_id, night, fight, retry_index).
class_name DetHash
extends RefCounted

const GOLDEN: int = -7046029254386353131   # 0x9E3779B97F4A7C15
const M1: int = -4658895280553007687       # 0xBF58476D1CE4E5B9
const M2: int = -7723592293110705685       # 0x94D049BB133111EB


static func mix64(x: int) -> int:
	var z: int = x
	z = Int64.mul(z ^ Int64.lsr(z, 30), M1)
	z = Int64.mul(z ^ Int64.lsr(z, 27), M2)
	return z ^ Int64.lsr(z, 31)


## Folds one value into a running hash.
static func fold(h: int, v: int) -> int:
	return mix64(Int64.add(h, GOLDEN) ^ v)


static func hash_ints(values: Array[int]) -> int:
	var h: int = 0
	for v: int in values:
		h = fold(h, v)
	return h


static func hash_packed(values: PackedInt32Array, start_hash: int = 0) -> int:
	var h: int = start_hash
	for v: int in values:
		h = fold(h, v)
	return h
