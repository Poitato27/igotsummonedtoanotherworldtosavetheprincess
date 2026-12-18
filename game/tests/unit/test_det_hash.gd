## One seed formula for every stream (GDD section 11) and whole-number helpers (GDD section 11).
extends GutTest


func test_hash_matches_reference() -> void:
	# Values from an independent Python implementation.
	assert_eq(DetHash.hash_ints([1, 2, 3]), -1532074704679183783)
	assert_eq(DetHash.hash_ints([123456789, 9, 1, 1, 0]), -5588330238141390135)


func test_stream_seed_is_the_hash_of_its_parts() -> void:
	assert_eq(RngStreams.stream_seed(123456789, RngStreams.Stream.COMBAT, 1, 1, 0), -5588330238141390135)


func test_streams_differ() -> void:
	var a: int = RngStreams.stream_seed(1, RngStreams.Stream.SHOP, 1, 1)
	var b: int = RngStreams.stream_seed(1, RngStreams.Stream.WAVES, 1, 1)
	var c: int = RngStreams.stream_seed(1, RngStreams.Stream.SHOP, 1, 2)
	var d: int = RngStreams.stream_seed(1, RngStreams.Stream.SHOP, 1, 1, 1)
	assert_ne(a, b)
	assert_ne(a, c)
	assert_ne(a, d)


func test_floor_div_rounds_down() -> void:
	assert_eq(FixedMath.floor_div(7, 2), 3)
	assert_eq(FixedMath.floor_div(-7, 2), -4)
	assert_eq(FixedMath.floor_div(7, -2), -4)
	assert_eq(FixedMath.floor_div(-8, 2), -4)
	assert_eq(FixedMath.floor_div(0, 5), 0)


func test_per_mille() -> void:
	assert_eq(FixedMath.apply_pm(550, 1800), 990)
	assert_eq(FixedMath.apply_pm(45, 1500), 67)
	assert_eq(FixedMath.apply_pm_round(26, 1400), 36)   # 36.4 -> 36
	assert_eq(FixedMath.apply_pm_round(25, 1500), 38)   # 37.5 -> 38 (half up)
