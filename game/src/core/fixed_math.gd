## Whole-number helpers for the sim (GDD section 11). Use floor_div for every division that can see a
## negative number; a lint test bans the plain "/" operator in scripts/combat and scripts/night.
class_name FixedMath
extends RefCounted


## Rounds toward minus infinity (GDScript's "/" on ints rounds toward zero).
static func floor_div(a: int, b: int) -> int:
	assert(b != 0)
	var q: int = a / b
	if (a % b != 0) and ((a < 0) != (b < 0)):
		q -= 1
	return q


## value * per_mille / 1000, rounded down.
static func apply_pm(value: int, per_mille: int) -> int:
	return floor_div(value * per_mille, 1000)


## value * per_mille / 1000, rounded half up (budget numbers, GDD section 5).
static func apply_pm_round(value: int, per_mille: int) -> int:
	return floor_div(value * per_mille + 500, 1000)


## Whole-number square root, rounded down (n >= 0).
static func isqrt(n: int) -> int:
	if n < 2:
		return maxi(n, 0)
	var x: int = n
	var y: int = (x + 1) >> 1
	while y < x:
		x = y
		y = (x + floor_div(n, x)) >> 1
	return x
