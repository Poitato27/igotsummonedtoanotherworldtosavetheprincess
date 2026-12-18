## D17: our own PCG32 gives the same numbers everywhere (locked-output test, GDD section 11).
extends GutTest


func test_matches_reference_first_numbers() -> void:
	# pcg32-demo with seed 42, sequence 54 (pcg-random.org reference output).
	var r := Pcg32.new(42, 54)
	var want: Array[int] = [0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e]
	for w: int in want:
		assert_eq(r.next_u32(), w)


func test_first_1000_locked() -> void:
	# Numbers from an independent Python implementation with real unsigned 64-bit math.
	var r := Pcg32.new(42, 54)
	var total: int = 0
	var last: int = 0
	for i: int in 1000:
		last = r.next_u32()
		total += last
	assert_eq(total, 2170611965151)
	assert_eq(last, 172475254)


func test_negative_seed_works_like_unsigned() -> void:
	var r := Pcg32.new(-12345, 9)
	assert_eq(r.next_u32(), 1832501676)
	assert_eq(r.next_u32(), 109854632)
	assert_eq(r.next_u32(), 4200587765)


func test_bounded_stays_in_range_and_hits_every_value() -> void:
	var r := Pcg32.new(7, 1)
	var seen: Dictionary[int, bool] = {}
	for i: int in 2000:
		var v: int = r.randi_range(3, 9)
		assert_between(v, 3, 9)
		seen[v] = true
	assert_eq(seen.size(), 7)


func test_save_and_load_state_repeats() -> void:
	var r := Pcg32.new(5, 5)
	r.next_u32()
	var saved: PackedInt64Array = r.save_state()
	var a: int = r.next_u32()
	r.load_state(saved)
	assert_eq(r.next_u32(), a)


func test_int64_math_wraps() -> void:
	assert_eq(Int64.add(0x7FFFFFFFFFFFFFFF, 1), -0x7FFFFFFFFFFFFFFF - 1)
	assert_eq(Int64.mul(-1, -1), 1)
	assert_eq(Int64.mul(0x100000000, 0x100000000), 0)
	assert_eq(Int64.lsr(-1, 60), 15)
