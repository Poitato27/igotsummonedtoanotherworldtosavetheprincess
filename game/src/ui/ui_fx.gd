## Short answers to the player (the "UI that feels alive" study, 19 Dec): things lift on hover, press
## down and spring back, pop when they change, shake when hit, coins fly to where gold goes, and screens
## open piece by piece. Timings: hover 0.12 s in, 0.3 s back with a small overshoot; press 0.06 s; big
## moments stay under about 0.7 s. Reduced motion keeps the answers but drops shakes and screen
## entrances and runs a little faster. Living.enabled = false turns all of it off (tests, shots).
class_name UiFx
extends RefCounted


static func on() -> bool:
	return Living.enabled and DisplayServer.get_name() != "headless"


static func dur(seconds: float) -> float:
	return seconds * (0.6 if Living.reduced else 1.0)


static func _kill(n: Node, key: StringName) -> void:
	if n.has_meta(key):
		var old: Variant = n.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()


static func _tween(n: Node, key: StringName) -> Tween:
	_kill(n, key)
	var tw: Tween = n.create_tween()
	n.set_meta(key, tw)
	return tw


## Scales c to `to` around its pivot (pivot_y: 0.5 middle, 1.0 bottom edge).
static func scale_to(c: Control, to: float, seconds: float, springy: bool = true, pivot_y: float = 0.5) -> void:
	if not on() or not c.is_inside_tree():
		c.scale = Vector2.ONE
		return
	c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y * pivot_y)
	var tw: Tween = _tween(c, &"_fx_scale")
	tw.tween_property(c, "scale", Vector2(to, to), dur(seconds)).set_trans(Tween.TRANS_BACK if springy else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## A quick pop: grows to k and settles back.
static func pop(c: Control, k: float = 1.15, seconds: float = 0.28) -> void:
	if not on() or not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	var tw: Tween = _tween(c, &"_fx_scale")
	tw.tween_property(c, "scale", Vector2(k, k), dur(seconds * 0.35)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, dur(seconds * 0.65)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A short shake that dies down (skipped on Reduced motion).
static func shake(c: Control, px: float = 5.0, seconds: float = 0.34) -> void:
	if not on() or Living.reduced or not c.is_inside_tree():
		return
	var base: Vector2 = c.get_meta(&"_fx_home") if c.has_meta(&"_fx_home") else c.position
	c.set_meta(&"_fx_home", base)
	var tw: Tween = _tween(c, &"_fx_shake")
	var steps: int = 8
	for i: int in steps:
		var k: float = px * (1.0 - float(i) / steps)
		tw.tween_property(c, "position", base + Vector2(k if i % 2 == 0 else -k, randf_range(-k, k) * 0.4), seconds / steps)
	tw.tween_property(c, "position", base, seconds / steps)
	tw.finished.connect(func() -> void: c.remove_meta(&"_fx_home"))


## Calls set_value(v) with whole numbers from `from` to `to` (a number that counts up or down).
static func roll(host: Node, from: int, to: int, set_value: Callable, seconds: float = 0.45) -> void:
	if not on() or from == to or not host.is_inside_tree():
		set_value.call(to)
		return
	var tw: Tween = _tween(host, &"_fx_roll")
	tw.tween_method(func(v: float) -> void: set_value.call(roundi(v)), float(from), float(to), dur(seconds)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Sends a node along an arc from `from` to `to` (positions in host's space), then frees it.
static func fly(host: Control, node: Control, from: Vector2, to: Vector2, seconds: float = 0.5, lift: float = 110.0, delay: float = 0.0, shrink: float = 1.0, arrive: Callable = Callable()) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.z_index = 50
	host.add_child(node)
	var half: Vector2 = node.size * 0.5
	node.pivot_offset = half
	node.position = from - half
	node.visible = delay <= 0.0
	var tw: Tween = node.create_tween()
	if delay > 0.0:
		tw.tween_interval(dur(delay))
		tw.tween_callback(func() -> void: node.visible = true)
	tw.tween_method(func(t: float) -> void:
		var p: Vector2 = from.lerp(to, t) - Vector2(0, lift * 4.0 * t * (1.0 - t))
		node.position = p - half
		node.scale = Vector2.ONE * lerpf(1.0, shrink, t)
		, 0.0, 1.0, dur(seconds)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if arrive.is_valid():
			arrive.call()
		node.queue_free())


## n small gold coins flying from `from` to `to` one after another; arrive() runs as each lands.
static func coins(host: Control, from: Vector2, to: Vector2, n: int, seconds: float = 0.5, arrive: Callable = Callable(), spread: float = 0.0) -> void:
	if not on() or n <= 0:
		return
	for i: int in n:
		var c := _CoinDot.new()
		var start: Vector2 = from + Vector2(randf_range(-spread, spread), randf_range(-spread, spread) * 0.5)
		fly(host, c, start, to, seconds, 90.0 + randf() * 60.0, i * 0.08, 0.8, arrive)


## Pieces of a screen arrive from where they live: each entry is [Control, offset it comes from].
## Positions return exactly to where the layout put them. Skipped on Reduced motion.
static func enter(pieces: Array, stagger: float = 0.06, seconds: float = 0.42) -> void:
	if not on() or Living.reduced:
		return
	var i: int = 0
	for e: Array in pieces:
		var c: Control = e[0]
		if c == null or not c.is_inside_tree() or not c.visible:
			continue
		var home: Vector2 = c.position
		var off: Vector2 = e[1]
		c.position = home + off
		c.modulate.a = 0.0
		var tw: Tween = _tween(c, &"_fx_enter")
		tw.tween_interval(i * stagger)
		tw.tween_property(c, "modulate:a", 1.0, 0.12)
		tw.parallel().tween_property(c, "position", home, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


## A wax seal or stamp lands: comes in big and settles with a squash.
static func stamp(c: Control, delay: float = 0.0) -> void:
	if not on() or Living.reduced or not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(1.6, 1.6)
	c.modulate.a = 0.0
	var tw: Tween = _tween(c, &"_fx_scale")
	tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(c, "scale", Vector2(0.88, 0.84), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


class _CoinDot extends Control:
	func _init() -> void:
		size = Vector2(26, 26)

	func _draw() -> void:
		Coin.paint(self, size * 0.5, 11.0, "", false)
