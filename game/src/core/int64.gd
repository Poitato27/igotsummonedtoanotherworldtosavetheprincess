## Wrap-around 64-bit math for the deterministic RNG and hash (GDD section 11).
## GDScript ints are signed 64-bit, and signed overflow is not something we want to rely on across
## compilers and CPUs. Everything here works on 16- and 32-bit pieces, so no step can overflow.
class_name Int64
extends RefCounted

const MASK32: int = 0xFFFFFFFF
const MASK16: int = 0xFFFF
const TWO32: int = 0x100000000
const TWO48: int = 0x1000000000000


## (a + b) mod 2^64, as a signed int.
static func add(a: int, b: int) -> int:
	var lo: int = (a & MASK32) + (b & MASK32)
	var hi: int = ((a >> 32) & MASK32) + ((b >> 32) & MASK32) + (lo >> 32)
	hi &= MASK32
	if hi >= 0x80000000:
		hi -= TWO32
	return hi * TWO32 + (lo & MASK32)


## (a * b) mod 2^64, as a signed int.
static func mul(a: int, b: int) -> int:
	var a0: int = a & MASK16
	var a1: int = (a >> 16) & MASK16
	var a2: int = (a >> 32) & MASK16
	var a3: int = (a >> 48) & MASK16
	var b0: int = b & MASK16
	var b1: int = (b >> 16) & MASK16
	var b2: int = (b >> 32) & MASK16
	var b3: int = (b >> 48) & MASK16
	var t: int = a0 * b0
	var r0: int = t & MASK16
	t = (t >> 16) + a1 * b0 + a0 * b1
	var r1: int = t & MASK16
	t = (t >> 16) + a2 * b0 + a1 * b1 + a0 * b2
	var r2: int = t & MASK16
	t = (t >> 16) + a3 * b0 + a2 * b1 + a1 * b2 + a0 * b3
	var r3: int = t & MASK16
	if r3 >= 0x8000:
		r3 -= 0x10000
	return r3 * TWO48 + (r2 << 32) + (r1 << 16) + r0


## Logical (unsigned) right shift, 1 <= n <= 63.
static func lsr(x: int, n: int) -> int:
	return (x >> n) & (0x7FFFFFFFFFFFFFFF >> (n - 1))
