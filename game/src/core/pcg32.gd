## Our own PCG32 (pcg32_random_r from pcg-random.org), so every PC gets the same numbers (GDD section 11).
## The sim only uses this, never Godot's RandomNumberGenerator or randi().
## A locked-output test (tests/unit/test_pcg32.gd) checks the first 1,000 numbers.
class_name Pcg32
extends RefCounted

const MULT: int = 6364136223846793005

var state: int = 0
var inc: int = 1


func _init(init_state: int = 0, init_seq: int = 0) -> void:
	reseed(init_state, init_seq)


## Same as pcg32_srandom_r(initstate, initseq).
func reseed(init_state: int, init_seq: int) -> void:
	state = 0
	inc = Int64.add(init_seq, init_seq) | 1
	next_u32()
	state = Int64.add(state, init_state)
	next_u32()


## Next 32-bit number, 0 .. 2^32-1.
func next_u32() -> int:
	var old: int = state
	state = Int64.add(Int64.mul(old, MULT), inc)
	var xorshifted: int = Int64.lsr(Int64.lsr(old, 18) ^ old, 27) & Int64.MASK32
	var rot: int = Int64.lsr(old, 59)
	return ((xorshifted >> rot) | (xorshifted << ((32 - rot) & 31))) & Int64.MASK32


## Uniform 0 .. bound-1 with no bias (pcg32_boundedrand_r). bound >= 1.
func bounded(bound: int) -> int:
	assert(bound >= 1 and bound <= Int64.MASK32)
	var threshold: int = (Int64.TWO32 - bound) % bound
	while true:
		var r: int = next_u32()
		if r >= threshold:
			return r % bound
	return 0


## Our randi_range: lo .. hi, both included.
func randi_range(lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	return lo + bounded(hi - lo + 1)


## Chance in per mille: true with chance_pm / 1000.
func roll_pm(chance_pm: int) -> bool:
	return bounded(1000) < chance_pm


## Saved stream state, so loading gives the same shop (GDD section 11).
func save_state() -> PackedInt64Array:
	return PackedInt64Array([state, inc])


func load_state(s: PackedInt64Array) -> void:
	state = s[0]
	inc = s[1]
