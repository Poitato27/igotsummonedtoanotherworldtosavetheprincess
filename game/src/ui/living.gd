## Small, slow life for drawn icons: flames that burn, sparkles on gold and ice, sparks that circle,
## rays that turn, cloth that sways. Every icon drawn with Heraldry.draw() gets its own effect, and
## widgets with their own icons (coin, renown, lock, night disc, building medallions...) call the
## helpers here. Rules (see the "Living UI elements" study, 19 Dec):
## - motion follows the material; gold and ice only sparkle, never a moving flash;
## - every icon runs on its own clock (phase), so nothing pulses in step;
## - an icon that is "off" (a trait not turned on, an empty heart) stays still;
## - Reduced motion slows everything to about a third instead of freezing it.
## A widget that draws something alive calls Living.watch(self) from _draw(); a shared ticker then
## redraws it about 30 times a second while it is visible, and forgets it once it stops asking.
class_name Living
extends RefCounted

## Turn all of it off (tests that compare drawings, screenshots that must not change).
static var enabled: bool = true
## Set from the Motion setting (Game.apply_settings).
static var reduced: bool = false

static var _ticker: _Ticker


## Seconds on the shared clock, slowed when Reduced motion is on.
static func now() -> float:
	return Time.get_ticks_msec() / 1000.0 * (0.35 if reduced else 1.0)


## The clock for one widget: the shared clock plus a fixed offset from the widget's id, so two
## copies of the same icon never move together.
static func clock(ci: Object) -> float:
	return now() + float(ci.get_instance_id() % 9973) * 0.731


## Ask to be redrawn while visible. Call from _draw() every time something alive was drawn.
static func watch(ci: CanvasItem) -> void:
	if not enabled or ci == null or Engine.is_editor_hint():
		return
	if _ticker == null or not is_instance_valid(_ticker):
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return
		_ticker = _Ticker.new()
		_ticker.name = "LivingTicker"
		tree.root.add_child.call_deferred(_ticker)
	_ticker.seen[ci.get_instance_id()] = [weakref(ci), Time.get_ticks_msec()]


## Number of widgets being redrawn right now (for tests).
static func watched() -> int:
	return 0 if _ticker == null or not is_instance_valid(_ticker) else _ticker.seen.size()


# ------------------------------------------------------------------ small drawing helpers

static func hash1(n: float) -> float:
	return fposmod(sin(n * 127.1 + 311.7) * 43758.5453, 1.0)


## A four-point star sparkle. k picks which sparkle (so several never line up), rate = sparkles a
## second, spread = how far from c it may appear (as a fraction of s). Shows for about 0.6 s.
static func sparkle(ci: CanvasItem, c: Vector2, s: float, t: float, k: float = 0.0, rate: float = 0.22, spread: float = 0.7, col: Color = Color(1, 1, 0.94)) -> void:
	var cyc: float = t * rate + k * 0.37
	var n: float = floorf(cyc)
	var f: float = cyc - n
	if f > 0.16:
		return
	var life: float = sin(f / 0.16 * PI)
	var at: Vector2 = c + Vector2(hash1(n + k * 13.0) - 0.5, hash1(n * 1.7 + k * 7.0 + 3.0) - 0.5) * 2.0 * s * spread
	star(ci, at, maxf(2.0, s * 0.34) * life, f * 6.0, Color(col, life))


## A thin four-point star of radius r, turned by a.
static func star(ci: CanvasItem, at: Vector2, r: float, a: float, col: Color) -> void:
	if r < 0.5:
		return
	var thin: float = r * 0.2
	for q: float in [0.0, PI * 0.5]:
		var d := Vector2.from_angle(a + q)
		var n := d.orthogonal()
		ci.draw_colored_polygon(PackedVector2Array([at + d * r, at + n * thin, at - d * r, at - n * thin]), col)


## Sparks that rise from `from` and fade (embers off a flame or hot iron).
static func sparks(ci: CanvasItem, from: Vector2, s: float, t: float, count: int = 2, col: Color = Color(1.0, 0.72, 0.3)) -> void:
	for i: int in count:
		var ph: float = fposmod(t * 0.45 + float(i) / count, 1.0)
		var p: Vector2 = from + Vector2(sin(ph * 7.0 + i * 2.0) * s * 0.18, -ph * s * 0.9)
		ci.draw_circle(p, maxf(0.8, s * 0.07) * (1.0 - ph * 0.5), Color(col, (1.0 - ph) * 0.9))


## Soft rays turning slowly behind something (holy light, the sun).
static func rays(ci: CanvasItem, c: Vector2, r: float, t: float, col: Color, count: int = 9) -> void:
	for i: int in count:
		var a: float = TAU * i / count + t * 0.18
		var glow: float = 0.5 + 0.5 * sin(t * 0.7 + i * 1.9)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal() * r * 0.07
		ci.draw_colored_polygon(PackedVector2Array([c + d * r * 0.25, c + d * r + n, c + d * r - n]), Color(col, col.a * (0.35 + 0.65 * glow)))


## A breathing soft halo of a few rings.
static func halo(ci: CanvasItem, c: Vector2, r: float, t: float, col: Color) -> void:
	var b: float = 0.75 + 0.25 * sin(t * 0.8)
	for i: int in 4:
		ci.draw_circle(c, r * (1.0 + i * 0.16) * b, Color(col, col.a * 0.32 / (i + 1)))


## Pose for an icon that sways or turns: a transform for draw_set_transform_matrix.
static func pivot(at: Vector2, angle: float, scale: float = 1.0, shift: Vector2 = Vector2.ZERO) -> Transform2D:
	return Transform2D(0.0, at + shift) * Transform2D(angle, Vector2(scale, scale), 0.0, Vector2.ZERO) * Transform2D(0.0, -at)


# ------------------------------------------------------------------ per heraldry charge

## How the charge itself moves (sway, turn, breathe). Identity for charges that hold still.
static func charge_pose(charge: StringName, c: Vector2, s: float, t: float) -> Transform2D:
	match charge:
		&"leaf":
			return pivot(c + Vector2(0, s * 0.9), sin(t * 0.9) * 0.08)
		&"club":
			return pivot(c + Vector2(-s * 0.8, s * 0.85), sin(t * 0.7) * 0.06)
		&"ladder":
			return pivot(c + Vector2(0, s * 0.95), sin(t * 0.8) * 0.04)
		&"paw":
			return pivot(c, 0.0, 1.0 + 0.035 * sin(t * 1.6))
		&"snowflake":
			return pivot(c, t * 0.22)
		&"sun":
			return pivot(c, t * 0.12)
		&"drop":
			return pivot(c, 0.0, 1.0, Vector2(0, sin(t * 1.4) * s * 0.05))
		&"banner":
			return pivot(c + Vector2(-s * 0.7, -s * 0.9), sin(t * 0.9) * 0.025)
		&"crown", &"horned_helm":
			return pivot(c, 0.0, 1.0, Vector2(0, sin(t * 1.1) * s * 0.025))
	return Transform2D.IDENTITY


## Drawn before the charge (rays, halos, ripples).
static func charge_under(ci: CanvasItem, charge: StringName, c: Vector2, s: float, col: Color, t: float) -> void:
	match charge:
		&"chalice":
			rays(ci, c + Vector2(0, -s * 0.35), s * 1.1, t, Color(1.0, 0.95, 0.75, 0.2), 12)
		&"cross":
			rays(ci, c + Vector2(0, -s * 0.2), s * 1.15, t, Color(1.0, 0.97, 0.82, 0.2), 10)
		&"sun":
			halo(ci, c, s * 0.6, t, Color(1.0, 0.85, 0.4, 0.8))
		&"moon":
			halo(ci, c, s * 0.85, t, Color(0.75, 0.82, 1.0, 0.7))
		&"orb":
			halo(ci, c + Vector2(0, -s * 0.15), s * 0.7, t * 1.6, Color(col.lightened(0.3), 0.6))
		&"drop":
			var f: float = fposmod(t * 0.45, 1.0)
			var rr: float = s * (0.25 + f * 0.75)
			ci.draw_set_transform(Vector2(c.x, c.y + s * 0.95), 0.0, Vector2(1.0, 0.35))
			ci.draw_arc(Vector2.ZERO, rr, 0.0, TAU, 24, Color(col.lightened(0.4), (1.0 - f) * 0.7), maxf(1.0, s * 0.08), true)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Drawn after the charge (sparkles, sparks, orbiting lights, drifting bits).
static func charge_over(ci: CanvasItem, charge: StringName, c: Vector2, s: float, col: Color, t: float) -> void:
	match charge:
		&"helm":
			sparkle(ci, c + Vector2(-s * 0.25, -s * 0.5), s, t, 1.0, 0.18, 0.25)
		&"crown":
			var tips: Array[Vector2] = [Vector2(-0.95, -0.55), Vector2(0, -0.82), Vector2(0.95, -0.55)]
			var i: int = int(floorf(t * 0.2)) % 3
			sparkle(ci, c + tips[i] * s, s, t, 2.0, 0.2, 0.05)
		&"bow":
			sparkle(ci, c + Vector2(s * 0.95, 0), s, t, 3.0, 0.15, 0.08)
		&"star":
			for i: int in 3:
				var a: float = t * 0.9 + i * TAU / 3.0
				var at: Vector2 = c + Vector2(cos(a) * s * 1.0, sin(a) * s * 0.35)
				var front: float = 0.55 + 0.45 * sin(a)
				for k: int in 3:
					var a2: float = a - (k + 1) * 0.14
					ci.draw_circle(c + Vector2(cos(a2) * s * 1.0, sin(a2) * s * 0.35), maxf(0.7, s * 0.06) * (1.0 - k * 0.25), Color(col.lightened(0.5), 0.45 * (1.0 - k * 0.3) * front))
				star(ci, at, maxf(2.0, s * 0.24) * (0.7 + 0.3 * front), t, Color(1, 1, 1, 0.6 + 0.4 * front))
		&"chalice":
			sparkle(ci, c + Vector2(0, -s * 0.8), s, t, 4.0, 0.2, 0.5)
		&"flame":
			sparks(ci, c + Vector2(0, -s * 0.5), s, t, 2)
		&"leaf":
			var f: float = fposmod(t * 0.12, 1.0)
			var at: Vector2 = c + Vector2(s * (0.6 + f * 0.6), -s * 0.6 + f * s * 1.4 + sin(f * 9.0) * s * 0.1)
			ci.draw_circle(at, maxf(0.8, s * 0.07), Color(col.lightened(0.3), sin(f * PI) * 0.8))
		&"dagger":
			sparkle(ci, c + Vector2(0, -s * 0.5), s, t, 5.0, 0.2, 0.25)
		&"horned_helm":
			sparks(ci, c + Vector2(-s * 0.9, -s * 0.8), s * 0.7, t, 1, Color(1.0, 0.55, 0.25))
			sparks(ci, c + Vector2(s * 0.9, -s * 0.8), s * 0.7, t + 0.5, 1, Color(1.0, 0.55, 0.25))
		&"club":
			if fposmod(t * 0.25, 1.0) < 0.08:
				var f: float = fposmod(t * 0.25, 1.0) / 0.08
				for k: int in 3:
					ci.draw_circle(c + Vector2(-s * 0.8 + (k - 1) * s * 0.3 * f, s * 0.95 - f * s * 0.2), maxf(0.8, s * 0.08), Color(0.8, 0.7, 0.55, 0.6 * (1.0 - f)))
		&"orb":
			var oc: Vector2 = c + Vector2(0, -s * 0.15)
			for i: int in 2:
				var a: float = t * (1.1 if i == 0 else -0.8) + i * PI
				ci.draw_arc(oc, s * (0.42 - i * 0.14), a, a + 1.6, 12, Color(1, 1, 1, 0.45), maxf(1.0, s * 0.07), true)
		&"paw":
			sparkle(ci, c + Vector2(0, -s * 0.5), s, t, 6.0, 0.12, 0.5)
		&"fog":
			pass   # its lines drift (Heraldry draws them with the clock)
		&"moon":
			var f: float = fposmod(t * 0.09, 1.0)
			var x: float = lerpf(-1.3, 1.3, f)
			var a: float = clampf(1.0 - absf(x) / 1.1, 0.0, 1.0) * 0.55
			for k: int in 3:
				ci.draw_circle(c + Vector2((x + (k - 1) * 0.22) * s, s * (0.15 - absf(k - 1) * 0.05)), s * (0.2 - absf(k - 1) * 0.05), Color(0.85, 0.88, 1.0, a))
		&"snowflake":
			sparkle(ci, c, s, t, 7.0, 0.22, 0.6, Color(0.9, 0.97, 1.0))
			for k: int in 3:
				var f: float = fposmod(t * 0.2 + k * 0.33, 1.0)
				ci.draw_circle(c + Vector2((hash1(k + 1.0) - 0.5) * s * 2.0 + sin(f * 6.0 + k) * s * 0.1, -s + f * s * 2.0), maxf(0.8, s * 0.06), Color(1, 1, 1, sin(f * PI) * 0.85))
		&"ladder":
			pass   # it sways
		&"sun":
			sparkle(ci, c, s, t, 8.0, 0.15, 0.3)
		&"cross":
			sparkle(ci, c + Vector2(0, -s * 0.6), s, t, 9.0, 0.18, 0.2)
		&"coins", &"banner":
			sparkle(ci, c, s, t, 10.0, 0.22, 0.6)


## A bar of liquid (castle health, boss health): the front edge ripples, lighter streaks drift inside,
## and a soft wavy glow runs along the filled part. Below 30 % the glow beats faster.
static func liquid_bar(ci: CanvasItem, r: Rect2, fill: float, col: Color, t: float, glow: bool = true) -> void:
	var w: float = r.size.x * clampf(fill, 0.0, 1.0)
	if w < 1.0:
		return
	var low: bool = fill < 0.3
	if glow:
		var segs: int = maxi(4, int(w / 8.0))
		for i: int in segs:
			var x0: float = r.position.x + w * i / segs
			var sw: float = w / segs + 0.5
			var a: float = 0.5 + 0.5 * sin((x0 - r.position.x) * 0.06 - t * 2.0) * sin(x0 * 0.023 + t * 1.1)
			if low:
				a *= 0.55 + 0.45 * sin(t * 6.0)
			for k: int in 3:
				var g: float = 3.0 + k * 2.0
				var gc := Color(col.lightened(0.3), (0.13 - k * 0.04) * (0.3 + a))
				ci.draw_rect(Rect2(x0, r.position.y - g - 2.0, sw, 2.0), gc)
				ci.draw_rect(Rect2(x0, r.end.y + g, sw, 2.0), gc)
	var front := PackedVector2Array()
	for i: int in 6:
		var y: float = r.position.y + r.size.y * i / 5.0
		var x: float = r.position.x + w + sin(y * 0.8 + t * 4.0) * 1.3 + sin(y * 1.6 - t * 6.0) * 0.6
		front.append(Vector2(clampf(x, r.position.x, r.end.x), y))
	var body := PackedVector2Array([r.position])
	body.append_array(front)
	body.append(Vector2(r.position.x, r.end.y))
	ci.draw_colored_polygon(body, col)
	for i: int in 3:
		var ln: float = r.size.x * 0.22
		var x: float = r.position.x + fposmod(t * (16.0 + i * 7.0) + i * 61.0, w + ln) - ln
		var x1: float = minf(x + ln, r.position.x + w - 2.0)
		x = maxf(x, r.position.x)
		if x1 > x:
			var y: float = r.position.y + r.size.y * (0.3 + 0.25 * i)
			ci.draw_rect(Rect2(x, y, x1 - x, maxf(1.0, r.size.y * 0.16)), Color(col.lightened(0.45), 0.22))
	ci.draw_line(r.position + Vector2(0, 1), Vector2(r.position.x + w - 1.0, r.position.y + 1), Color(1, 1, 1, 0.25), 1.5)
	ci.draw_polyline(front, Color(col.lightened(0.55), 0.7), 1.5, true)


## A small cloth pennant flying from `top` (a pole top), length L, waving on clock t.
static func pennant(ci: CanvasItem, top: Vector2, L: float, h: float, col: Color, t: float) -> PackedVector2Array:
	var p := PackedVector2Array([top])
	for i: int in 5:
		var k: float = float(i + 1) / 5.0
		p.append(top + Vector2(L * k, sin(t * 3.0 - k * 2.6) * h * 0.22 * k))
	p.append(top + Vector2(L * 0.7, h * 0.5 + sin(t * 3.0 - 1.8) * h * 0.15))
	for i: int in 5:
		var k: float = 1.0 - float(i) / 5.0
		p.append(top + Vector2(L * k, h + sin(t * 3.0 - k * 2.6) * h * 0.22 * k))
	p.append(top + Vector2(0, h))
	ci.draw_colored_polygon(p, col)
	return p


class _Ticker:
	extends Node
	## instance id -> [WeakRef, last msec it asked]
	var seen: Dictionary = {}
	var _acc: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		_acc += delta
		if _acc < 1.0 / 30.0:
			return
		_acc = 0.0
		var now: int = Time.get_ticks_msec()
		for id: int in seen.keys():
			var e: Array = seen[id]
			var ci := (e[0] as WeakRef).get_ref() as CanvasItem
			if ci == null or now - int(e[1]) > 600:
				seen.erase(id)
			elif ci.is_visible_in_tree():
				ci.queue_redraw()
