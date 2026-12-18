## Fight and prep effects on the board, all drawn in code (no painted art): hit sparks, dust,
## arrows, bolts, fire, holy light, ice, leaves, shield bubbles, a dropped helmet, the star-up burst.
## look_for_attack() and look_for_spell() pick the look from the unit's effect kind (ATTACK_FX and
## HEAL_FX, keyed by unit id or enemy body art id) and, for units not listed, from its data (role,
## traits, ability effects) and the weapon its attack poses show (bow, crossbow, staff).
## Shots leave from the hand spot of the frame (frames.json `hand`; an animal's is its head).
class_name BoardFx
extends RefCounted

## What flies from a ranged attack or a spell.
enum Shot { NONE, ARROW, BOLT, FIRE_ARROW, FIRE, HOLY, ARCANE, THORN, ICE, ROCK }
## What shows where a spell lands.
enum Impact { RING, SPARK, FIRE, ICE, HOLY, NATURE, SHIELD, ARCANE }

const FIRE := Color(1.0, 0.55, 0.15)
const HOLY := Color(1.0, 0.9, 0.55)
const HOLY_BLUE := Color(0.62, 0.8, 1.0)
const ICE := Color(0.7, 0.9, 1.0)
const NATURE := Color(0.5, 0.88, 0.35)
const ARCANE := Color(0.62, 0.55, 1.0)
const ARCANE_FOE := Color(0.78, 0.35, 0.95)
const ROCK := Color(0.62, 0.58, 0.52)

## Effect kinds of basic attacks (and of spells that shoot): arrow, fire_arrow, bolt, fire, frost,
## holy, green, rock. Keyed by unit id, or by an enemy body's art id (RunContent.BODY_ART). Melee
## units with fire or frost cut with a fire or frost slash; ranged ones shoot it from the hand.
const ATTACK_FX: Dictionary = {
	&"wren": &"arrow", &"nell": &"arrow", &"lira": &"arrow", &"dario": &"arrow",
	&"kes": &"fire_arrow",
	&"raider_archer": &"arrow", &"ambusher_archer": &"arrow",
	&"greta": &"bolt",
	&"maren": &"fire", &"zara": &"fire", &"tilly": &"fire", &"celeste": &"fire",
	&"caster": &"fire", &"caster_staff": &"fire", &"sera": &"fire",
	&"astrid": &"frost",
	&"brute_thrower": &"rock",
}
## Heal looks: holy light or green (elven) light. Units not listed: green for elves, holy otherwise.
const HEAL_FX: Dictionary = {
	&"elodie": &"holy", &"agnes": &"holy", &"celeste": &"holy", &"thalia": &"green",
}


## How a unit's attack or spell looks.
class Look extends RefCounted:
	var shot: Shot = Shot.NONE
	var impact: Impact = Impact.SPARK
	var color: Color = Color.WHITE
	## Spell hits an area (AREA effect): radius in hexes.
	var area: int = 0
	## A melee spell swing (fire slash) instead of a projectile; for a basic attack, a melee unit's
	## fire or frost cut.
	var slash: bool = false
	## The effect kind it was made from (ATTACK_FX), or &"" when it came from the unit's data.
	var kind: StringName = &""


static func _has_trait(d: UnitData, id: StringName) -> bool:
	if d == null:
		return false
	for t: TraitData in d.traits:
		if t != null and t.id == id:
			return true
	return false


static func _kinds(d: UnitData) -> Array[int]:
	var out: Array[int] = []
	if d != null and d.ability != null:
		for e: EffectData in d.ability.effects:
			if e != null:
				out.append(e.kind)
	return out


static func _weapon(d: UnitData, frames: UnitArt.UnitFrames) -> StringName:
	if frames != null and frames.weapon != &"":
		return frames.weapon
	if d == null:
		return &"melee"
	match d.role:
		UnitData.Role.ARCHER:
			return &"bow"
		UnitData.Role.MAGE, UnitData.Role.CLERIC:
			return &"staff"
	return &"melee"


## A unit's effect kind for basic attacks (ATTACK_FX), or &"" when it isn't listed.
static func attack_kind(d: UnitData) -> StringName:
	return ATTACK_FX.get(UnitArt.look_id(d), &"")


## Look of one effect kind. Melee units get a slash for fire and frost and nothing for the rest.
static func look_for_kind(kind: StringName, melee: bool = false) -> Look:
	var lk := Look.new()
	lk.kind = kind
	lk.impact = Impact.SPARK
	match kind:
		&"arrow":
			lk.shot = Shot.ARROW
			lk.color = Color(0.95, 0.9, 0.75)
		&"fire_arrow":
			lk.shot = Shot.FIRE_ARROW
			lk.impact = Impact.FIRE
			lk.color = FIRE
		&"bolt":
			lk.shot = Shot.BOLT
			lk.color = Color(0.85, 0.85, 0.8)
		&"fire":
			lk.shot = Shot.FIRE
			lk.impact = Impact.FIRE
			lk.color = FIRE
		&"frost":
			lk.shot = Shot.ICE
			lk.impact = Impact.ICE
			lk.color = ICE
		&"holy":
			lk.shot = Shot.HOLY
			lk.impact = Impact.HOLY
			lk.color = HOLY
		&"green":
			lk.shot = Shot.THORN
			lk.impact = Impact.NATURE
			lk.color = NATURE
		&"rock":
			lk.shot = Shot.ROCK
			lk.color = ROCK
	if melee:
		lk.slash = kind in [&"fire", &"frost", &"fire_arrow"]
		lk.shot = Shot.NONE
		if not lk.slash:
			lk.impact = Impact.SPARK
	return lk


## The basic attack: the unit's ATTACK_FX kind when listed. Otherwise, for ranged units, arrows for
## bows, bolts for crossbows, fire for flame staffs, holy light for clerics, an arcane bolt for
## other staffs; melee units not listed just hit (no shot, no slash).
static func look_for_attack(d: UnitData, frames: UnitArt.UnitFrames, enemy: bool) -> Look:
	var kind: StringName = attack_kind(d)
	var melee: bool = d != null and not d.is_ranged()
	if kind != &"":
		return look_for_kind(kind, melee)
	var lk := Look.new()
	lk.impact = Impact.SPARK
	if melee:
		return lk
	var w: StringName = _weapon(d, frames)
	var flame: bool = _has_trait(d, &"order_of_the_flame")
	match w:
		&"crossbow":
			lk.shot = Shot.BOLT
			lk.color = Color(0.85, 0.85, 0.8)
		&"bow":
			lk.shot = Shot.FIRE_ARROW if flame else Shot.ARROW
			lk.color = FIRE if flame else Color(0.95, 0.9, 0.75)
		&"staff":
			if flame:
				lk.shot = Shot.FIRE
				lk.color = FIRE
			elif d != null and d.role == UnitData.Role.CLERIC:
				lk.shot = Shot.HOLY
				lk.color = HOLY
			elif _has_trait(d, &"elven"):
				lk.shot = Shot.THORN
				lk.color = NATURE
			else:
				lk.shot = Shot.ARCANE
				lk.color = ARCANE_FOE if enemy else ARCANE
		_:
			lk.shot = Shot.ARROW
			lk.color = Color(0.95, 0.9, 0.75)
	return lk


## A unit's spell, from its ability's effects: heals are holy light (leaves for elves, blue light for
## mages), shields a bubble, fire for the Order of the Flame and burns, ice for a mage's stun on the
## ground, arrows, bolts and thorns when the spell shoots. Buffs and taunts keep the flat ring.
static func look_for_spell(d: UnitData, frames: UnitArt.UnitFrames, enemy: bool) -> Look:
	var lk := Look.new()
	var k: Array[int] = _kinds(d)
	var w: StringName = _weapon(d, frames)
	var flame: bool = _has_trait(d, &"order_of_the_flame") or k.has(EffectData.Kind.BURN)
	var mage: bool = _has_trait(d, &"mage")
	var elven: bool = _has_trait(d, &"elven")
	if d != null and d.ability != null:
		for e: EffectData in d.ability.effects:
			if e != null and e.kind == EffectData.Kind.AREA:
				lk.area = maxi(1, e.radius)
	lk.impact = Impact.RING
	lk.color = Color(1.0, 0.85, 0.5)
	if k.has(EffectData.Kind.HEAL):
		var heal: StringName = HEAL_FX.get(UnitArt.look_id(d), &"")
		var green: bool = heal == &"green" or (heal == &"" and elven)
		lk.impact = Impact.NATURE if green else Impact.HOLY
		lk.color = NATURE if green else (HOLY_BLUE if mage and heal == &"" else HOLY)
		return lk
	if k.has(EffectData.Kind.SHIELD):
		lk.impact = Impact.SHIELD
		lk.color = Color(0.75, 0.88, 1.0)
		return lk
	var kind: StringName = attack_kind(d)
	if k.has(EffectData.Kind.PROJECTILE) and kind != &"" and kind != &"holy":
		# A spell that shoots: the same thing the unit shoots, with its own landing.
		var shot: Look = look_for_kind(&"fire_arrow" if kind == &"arrow" and flame else kind)
		lk.shot = shot.shot
		lk.impact = shot.impact if shot.impact != Impact.SPARK else (Impact.ICE if k.has(EffectData.Kind.STUN) and mage else Impact.SPARK)
		lk.color = shot.color if kind != &"arrow" else Color(1.0, 0.85, 0.35)
		lk.kind = kind
		return lk
	if k.has(EffectData.Kind.PROJECTILE):
		if flame:
			lk.shot = Shot.FIRE_ARROW if w == &"bow" else Shot.FIRE
			lk.impact = Impact.FIRE
			lk.color = FIRE
		elif w == &"crossbow":
			lk.shot = Shot.BOLT
			lk.impact = Impact.SPARK
			lk.color = Color(1.0, 0.9, 0.6)
		elif elven:
			lk.shot = Shot.THORN
			lk.impact = Impact.NATURE
			lk.color = NATURE
		elif mage:
			lk.shot = Shot.ARCANE
			lk.impact = Impact.ICE if k.has(EffectData.Kind.STUN) else Impact.ARCANE
			lk.color = ICE if k.has(EffectData.Kind.STUN) else ARCANE
		else:
			lk.shot = Shot.ARROW
			lk.impact = Impact.SPARK
			lk.color = Color(1.0, 0.85, 0.35)
		return lk
	if flame and (k.has(EffectData.Kind.DAMAGE) or k.has(EffectData.Kind.BURN)):
		lk.impact = Impact.FIRE
		lk.color = FIRE
		lk.slash = w == &"melee" or w == &""
		if not lk.slash:
			lk.shot = Shot.FIRE
		return lk
	if mage and k.has(EffectData.Kind.STUN):
		lk.impact = Impact.ICE
		lk.color = ICE
		return lk
	if k.has(EffectData.Kind.DAMAGE) or k.has(EffectData.Kind.STUN):
		lk.impact = Impact.ARCANE if mage else Impact.SPARK
		lk.color = (ARCANE_FOE if enemy else ARCANE) if mage else Color(1.0, 0.92, 0.7)
		if w != &"melee" and w != &"":
			lk.shot = Shot.ARCANE if mage else Shot.ARROW
		else:
			lk.slash = true
		return lk
	return lk


## Draws a filled polygon, skipping shapes too thin to fill (they happen at the first and last frames).
static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3 or col.a <= 0.0 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	ci.draw_colored_polygon(pts, col)


# ---------------------------------------------------------------- effect nodes

## Base: lives `life` seconds, redraws each frame, k = 0..1 over its life.
class Fx extends Node2D:
	var life: float = 0.5
	var color: Color = Color.WHITE
	var size: float = 1.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		queue_redraw()

	func k() -> float:
		return clampf(_t / maxf(life, 0.001), 0.0, 1.0)


## A hit: a white-hot star of short streaks pointing away from the blow, and a bright core.
class Spark extends Fx:
	var dir: Vector2 = Vector2.RIGHT
	var _rays: Array[Vector3] = []   # angle, length, width

	func _ready() -> void:
		var base: float = dir.angle()
		for i: int in 7:
			var a: float = base + randf_range(-1.2, 1.2) if i < 5 else randf() * TAU
			_rays.append(Vector3(a, randf_range(0.6, 1.0), randf_range(0.6, 1.0)))

	func _draw() -> void:
		var t: float = k()
		var r: float = 30.0 * size
		var fade: float = 1.0 - t
		draw_circle(Vector2.ZERO, r * 0.55 * (1.0 - t * 0.6), Color(color, 0.35 * fade))
		for ray: Vector3 in _rays:
			var v := Vector2.from_angle(ray.x)
			var a: Vector2 = v * r * (0.15 + t * 0.6)
			var b: Vector2 = v * r * (0.5 + t * 0.9) * ray.y
			draw_line(a, b, Color(color, fade), 4.0 * size * ray.z * fade + 1.0, true)
			draw_line(a, a.lerp(b, 0.5), Color(1, 1, 0.95, fade), 2.0 * size * fade + 0.5, true)
		draw_circle(Vector2.ZERO, r * 0.22 * fade, Color(1, 1, 0.96, fade))


## A curved sword cut across the target (melee spells).
class Slash extends Fx:
	var dir: Vector2 = Vector2.RIGHT

	func _draw() -> void:
		var t: float = k()
		var r: float = 46.0 * size
		var a0: float = dir.angle() - PI * 0.5
		var sweep: float = PI * 0.9 * minf(t * 3.0, 1.0)
		var fade: float = 1.0 - maxf(0.0, t - 0.3) / 0.7
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.7))
		draw_arc(Vector2.ZERO, r, a0, a0 + sweep, 24, Color(color, 0.45 * fade), 14.0 * size, true)
		draw_arc(Vector2.ZERO, r, a0, a0 + sweep, 24, Color(1, 0.97, 0.85, fade), 4.0 * size, true)
		draw_set_transform(Vector2.ZERO)


## A puff of dust at the feet (deaths, landings).
class Dust extends Fx:
	var _puffs: Array[Vector4] = []   # x, y, r, speed

	func _ready() -> void:
		for i: int in 9:
			var a: float = TAU * i / 9.0 + randf_range(-0.3, 0.3)
			_puffs.append(Vector4(cos(a), sin(a) * 0.4, randf_range(9.0, 16.0), randf_range(0.7, 1.2)))

	func _draw() -> void:
		var t: float = k()
		var ease_t: float = 1.0 - pow(1.0 - t, 2.5)
		for p: Vector4 in _puffs:
			var c := Vector2(p.x, p.y) * 46.0 * size * ease_t * p.w + Vector2(0, -12.0 * size * t)
			var col := Color(0.62, 0.53, 0.42, 0.55 * (1.0 - t))
			draw_circle(c, p.z * size * (0.6 + t), col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 50.0 * size * ease_t, 0.0, TAU, 32, Color(0.7, 0.62, 0.5, 0.5 * (1.0 - t)), 3.0, true)
		draw_set_transform(Vector2.ZERO)


## An enemy's helmet knocked off at a death: flies up, lands, rolls and fades.
class Helmet extends Fx:
	var dir: float = 1.0
	var ground: float = 0.0   # y of the feet, relative to start

	func _draw() -> void:
		var t: float = k()
		var fly: float = minf(t / 0.45, 1.0)
		var x: float = dir * (34.0 * fly + 10.0 * maxf(0.0, t - 0.45)) * size
		var arc: float = -60.0 * size * 4.0 * fly * (1.0 - fly)
		var y: float = lerpf(0.0, ground, fly) + arc
		var rot: float = dir * (fly * 2.4 + maxf(0.0, t - 0.45) * 1.5)
		var fade: float = 1.0 - maxf(0.0, t - 0.65) / 0.35
		draw_set_transform(Vector2(x, y), rot, Vector2(size, size))
		var dome := PackedVector2Array()
		for i: int in 13:
			var a: float = PI + PI * i / 12.0
			dome.append(Vector2(cos(a) * 13.0, sin(a) * 12.0))
		BoardFx.poly(self, dome, Color(0.22, 0.2, 0.2, fade))
		var inner := PackedVector2Array()
		for p: Vector2 in dome:
			inner.append(p * 0.8 + Vector2(0, -1))
		BoardFx.poly(self, inner, Color(0.55, 0.55, 0.58, fade))
		draw_rect(Rect2(-15, -2, 30, 4), Color(0.35, 0.32, 0.3, fade))
		draw_line(Vector2(0, -11), Vector2(0, -17), Color(0.7, 0.18, 0.12, fade), 4.0)
		draw_set_transform(Vector2.ZERO)


## Something flying from a to b: arrow, bolt, fireball, holy mote, arcane bolt, thorn, ice shard.
## Calls `on_hit` when it lands.
class Projectile extends Fx:
	var shot: Shot = Shot.ARROW
	var from: Vector2
	var to: Vector2
	var arc_h: float = 0.0
	var on_hit: Callable
	var _trail: Array[Vector2] = []
	var _dir: Vector2 = Vector2.RIGHT

	func _ready() -> void:
		position = from
		match shot:
			Shot.ARROW, Shot.FIRE_ARROW, Shot.THORN:
				arc_h = clampf(from.distance_to(to) * 0.12, 6.0, 40.0)
			Shot.ROCK:
				arc_h = clampf(from.distance_to(to) * 0.3, 24.0, 90.0)
			_:
				arc_h = 0.0

	func _process(delta: float) -> void:
		_t += delta
		var t: float = k()
		var p: Vector2 = from.lerp(to, t) + Vector2(0, -arc_h * 4.0 * t * (1.0 - t))
		if p.distance_squared_to(position) > 0.01:
			_dir = (p - position).normalized()
		position = p
		_trail.push_front(p)
		if _trail.size() > 7:
			_trail.pop_back()
		if _t >= life:
			if on_hit.is_valid():
				on_hit.call()
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var s: float = size
		match shot:
			Shot.ARROW, Shot.FIRE_ARROW, Shot.THORN:
				_arrow(s)
			Shot.BOLT:
				_bolt(s)
			Shot.FIRE:
				_orb(s, FIRE, Color(1.0, 0.95, 0.6), true)
			Shot.HOLY:
				_orb(s, HOLY, Color(1, 1, 0.92), false)
				_rays(s, HOLY)
			Shot.ARCANE:
				_orb(s, color, Color(0.95, 0.95, 1.0), false)
			Shot.ICE:
				_shard(s)
			Shot.ROCK:
				_rock(s)

	## A thrown rock: a lumpy grey stone tumbling end over end, with a faint dust trail.
	func _rock(s: float) -> void:
		_trail_draw(Color(0.7, 0.64, 0.55), 6.0 * s)
		var rot: float = _t * 14.0
		var pts := PackedVector2Array()
		for i: int in 9:
			var a: float = TAU * i / 9.0
			var r: float = 11.0 * s * (0.8 + 0.2 * sin(i * 2.7))
			pts.append(Vector2.from_angle(a + rot) * r)
		BoardFx.poly(self, pts, Color(0.12, 0.1, 0.09))
		var inner := PackedVector2Array()
		for p: Vector2 in pts:
			inner.append(p * 0.84)
		BoardFx.poly(self, inner, BoardFx.ROCK)
		draw_circle(Vector2.from_angle(rot + 2.2) * 3.5 * s, 3.0 * s, Color(0.8, 0.77, 0.7, 0.8))

	func _trail_draw(col: Color, w: float) -> void:
		for i: int in range(1, _trail.size()):
			var a: Vector2 = _trail[i - 1] - position
			var b: Vector2 = _trail[i] - position
			var f: float = 1.0 - float(i) / _trail.size()
			draw_line(a, b, Color(col, 0.5 * f), w * f + 0.5, true)

	func _arrow(s: float) -> void:
		var d: Vector2 = _dir
		var n := Vector2(-d.y, d.x)
		var ln: float = 40.0 * s
		var tip: Vector2 = d * ln * 0.5
		var tail: Vector2 = -d * ln * 0.5
		if shot == Shot.FIRE_ARROW:
			_trail_draw(FIRE, 9.0 * s)
		else:
			_trail_draw(Color(1, 1, 1), 2.0 * s)
		var shaft := Color(0.45, 0.3, 0.16) if shot != Shot.THORN else Color(0.3, 0.42, 0.16)
		draw_line(tail, tip, Color(0.08, 0.05, 0.03), 5.0 * s, true)
		draw_line(tail, tip, shaft, 3.0 * s, true)
		var head := PackedVector2Array([tip + d * 10.0 * s, tip + n * 5.0 * s, tip - n * 5.0 * s])
		var head_col := Color(0.8, 0.82, 0.85) if shot == Shot.ARROW else (FIRE if shot == Shot.FIRE_ARROW else NATURE)
		BoardFx.poly(self, head, head_col)
		draw_polyline(PackedVector2Array([head[0], head[1], head[2], head[0]]), Color(0.08, 0.05, 0.03), 1.5 * s, true)
		var fl: Color = Color(0.9, 0.85, 0.75) if shot != Shot.THORN else Color(0.55, 0.8, 0.3)
		for j: int in 2:
			var b: Vector2 = tail + d * (4.0 + j * 5.0) * s
			draw_line(b, b - d * 6.0 * s + n * 5.0 * s, fl, 2.0 * s, true)
			draw_line(b, b - d * 6.0 * s - n * 5.0 * s, fl, 2.0 * s, true)
		if shot == Shot.FIRE_ARROW:
			var flick: float = 1.0 + 0.25 * sin(_t * 50.0)
			draw_circle(tip, 8.0 * s * flick, Color(FIRE, 0.55))
			draw_circle(tip, 4.5 * s, Color(1, 0.92, 0.55, 0.9))

	func _bolt(s: float) -> void:
		var d: Vector2 = _dir
		var n := Vector2(-d.y, d.x)
		var ln: float = 28.0 * s
		var tip: Vector2 = d * ln * 0.5
		var tail: Vector2 = -d * ln * 0.5
		_trail_draw(Color(1, 1, 1), 3.0 * s)
		draw_line(tail, tip, Color(0.08, 0.05, 0.03), 7.0 * s, true)
		draw_line(tail, tip, Color(0.35, 0.24, 0.14), 4.5 * s, true)
		var head := PackedVector2Array([tip + d * 9.0 * s, tip + n * 4.5 * s, tip - d * 2.0 * s, tip - n * 4.5 * s])
		BoardFx.poly(self, head, Color(0.62, 0.64, 0.68))
		draw_line(tail, tail + n * 4.0 * s, Color(0.75, 0.2, 0.15), 3.0 * s)
		draw_line(tail, tail - n * 4.0 * s, Color(0.75, 0.2, 0.15), 3.0 * s)

	func _orb(s: float, glow: Color, core: Color, flames: bool) -> void:
		_trail_draw(glow, 14.0 * s)
		var flick: float = 1.0 + 0.15 * sin(_t * 40.0)
		if flames:
			# a teardrop of flame trailing behind
			var d: Vector2 = _dir
			var n := Vector2(-d.y, d.x)
			var pts := PackedVector2Array()
			for i: int in 12:
				var a: float = -PI * 0.5 + PI * i / 11.0
				pts.append(d * cos(a) * 11.0 * s * flick + n * sin(a) * 11.0 * s)
			pts.append(-d * 30.0 * s * flick)
			BoardFx.poly(self, pts, Color(0.95, 0.35, 0.08, 0.85))
		draw_circle(Vector2.ZERO, 13.0 * s * flick, Color(glow, 0.45))
		draw_circle(Vector2.ZERO, 8.0 * s, Color(glow, 0.9))
		draw_circle(Vector2.ZERO, 4.5 * s, core)

	func _rays(s: float, col: Color) -> void:
		for i: int in 4:
			var a: float = _t * 3.0 + TAU * i / 4.0
			draw_line(Vector2.ZERO, Vector2.from_angle(a) * 20.0 * s, Color(col, 0.6), 2.0 * s, true)

	func _shard(s: float) -> void:
		_trail_draw(ICE, 8.0 * s)
		var d: Vector2 = _dir
		var n := Vector2(-d.y, d.x)
		var pts := PackedVector2Array([d * 16.0 * s, n * 6.0 * s, -d * 14.0 * s, -n * 6.0 * s])
		BoardFx.poly(self, pts, Color(0.75, 0.92, 1.0, 0.95))
		draw_line(-d * 14.0 * s, d * 16.0 * s, Color(1, 1, 1, 0.9), 1.5 * s, true)


## Where a spell lands (radius in board pixels): flames, frost, a pillar of light, leaves,
## a shield bubble, an arcane circle, or a plain ring for buffs.
class Land extends Fx:
	var kind: Impact = Impact.RING
	var radius: float = 60.0
	var height: float = 120.0   # unit height, for pillars and bubbles
	var _bits: Array[Vector4] = []

	func _ready() -> void:
		for i: int in 14:
			_bits.append(Vector4(randf_range(-1, 1), randf_range(-1, 1), randf_range(0.5, 1.0), randf() * TAU))

	func _draw() -> void:
		var t: float = k()
		match kind:
			Impact.FIRE:
				_fire(t)
			Impact.ICE:
				_ice(t)
			Impact.HOLY:
				_holy(t)
			Impact.NATURE:
				_nature(t)
			Impact.SHIELD:
				_shield(t)
			Impact.ARCANE:
				_arcane(t)
			Impact.SPARK:
				_ring(t, 0.7)
			_:
				_ring(t, 1.0)

	func _ring(t: float, w: float) -> void:
		var c := Color(color, 1.0 - t)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, radius * (0.4 + t), 0.0, TAU, 40, c, 6.0 * w * (1.0 - t) + 1.0, true)
		draw_circle(Vector2.ZERO, radius * 0.5 * (1.0 - t), Color(color, 0.35 * (1.0 - t)))
		draw_set_transform(Vector2.ZERO)

	func _fire(t: float) -> void:
		var fade: float = 1.0 - t
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, radius * (0.6 + 0.5 * t), Color(0.9, 0.3, 0.05, 0.35 * fade))
		draw_set_transform(Vector2.ZERO)
		for b: Vector4 in _bits:
			var base := Vector2(b.x * radius * 0.8, b.y * radius * 0.35)
			var h: float = 50.0 * b.z * (radius / 60.0) * sin(minf(t * 1.4, 1.0) * PI)
			var w: float = 9.0 * b.z * (radius / 60.0)
			var sway: float = sin(_t * 14.0 + b.w) * 4.0
			var pts := PackedVector2Array([base + Vector2(-w, 0), base + Vector2(sway, -h), base + Vector2(w, 0)])
			BoardFx.poly(self, pts, Color(1.0, 0.45 + 0.3 * b.z, 0.1, 0.8 * fade))
			var core := PackedVector2Array([base + Vector2(-w * 0.45, 0), base + Vector2(sway * 0.6, -h * 0.55), base + Vector2(w * 0.45, 0)])
			BoardFx.poly(self, core, Color(1.0, 0.92, 0.55, 0.9 * fade))
			# embers rising
			var e: Vector2 = base + Vector2(sway * 2.0, -h - 40.0 * t * b.z)
			draw_circle(e, 2.0, Color(1.0, 0.7, 0.3, fade))

	func _ice(t: float) -> void:
		var grow: float = minf(t * 4.0, 1.0)
		var fade: float = 1.0 - maxf(0.0, t - 0.55) / 0.45
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, radius * grow, Color(0.75, 0.9, 1.0, 0.35 * fade))
		draw_arc(Vector2.ZERO, radius * grow, 0.0, TAU, 40, Color(0.92, 0.98, 1.0, 0.8 * fade), 3.0, true)
		draw_set_transform(Vector2.ZERO)
		for b: Vector4 in _bits:
			var base := Vector2(b.x * radius * 0.75 * grow, b.y * radius * 0.3 * grow)
			var h: float = 26.0 * b.z * grow * (radius / 60.0)
			var w: float = 6.0 * b.z * (radius / 60.0)
			var lean: float = b.x * 6.0
			var pts := PackedVector2Array([base + Vector2(-w, 0), base + Vector2(lean, -h), base + Vector2(w, 0)])
			BoardFx.poly(self, pts, Color(0.78, 0.93, 1.0, 0.9 * fade))
			draw_line(base, base + Vector2(lean, -h), Color(1, 1, 1, 0.8 * fade), 1.2, true)

	func _holy(t: float) -> void:
		var fade: float = sin(minf(t, 1.0) * PI)
		var w: float = radius * 0.55
		# a soft column of light from above
		for i: int in 6:
			var f: float = 1.0 - float(i) / 6.0
			draw_rect(Rect2(-w * f, -height * 1.25, w * 2.0 * f, height * 1.25), Color(color, 0.07 * fade))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, radius * 0.9, Color(color, 0.3 * fade))
		draw_arc(Vector2.ZERO, radius * (0.6 + 0.4 * t), 0.0, TAU, 40, Color(1, 1, 0.9, 0.8 * fade), 2.5, true)
		draw_set_transform(Vector2.ZERO)
		for b: Vector4 in _bits:
			var p := Vector2(b.x * w * 0.9, -height * (0.1 + 0.9 * fmod(t * b.z * 1.4 + b.w, 1.0)))
			_plus(p, 4.0 * b.z + 2.0, Color(1, 1, 0.92, fade))

	func _plus(p: Vector2, r: float, c: Color) -> void:
		draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), c, 1.8, true)
		draw_line(p + Vector2(0, -r), p + Vector2(0, r), c, 1.8, true)

	func _nature(t: float) -> void:
		var fade: float = sin(minf(t, 1.0) * PI)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, radius * 0.85, Color(0.35, 0.7, 0.25, 0.28 * fade))
		draw_set_transform(Vector2.ZERO)
		for b: Vector4 in _bits:
			var a: float = b.w + t * 4.0 * b.z
			var r: float = radius * (0.3 + 0.6 * b.z)
			var p := Vector2(cos(a) * r, sin(a) * r * 0.4 - height * 0.6 * t * b.z)
			var leaf := PackedVector2Array()
			var d := Vector2.from_angle(a + PI * 0.5)
			var n := Vector2(-d.y, d.x)
			leaf.append(p - d * 7.0)
			leaf.append(p + n * 3.5)
			leaf.append(p + d * 7.0)
			leaf.append(p - n * 3.5)
			BoardFx.poly(self, leaf, Color(0.45 + 0.3 * b.z, 0.85, 0.3, fade))

	func _shield(t: float) -> void:
		var grow: float = 1.0 - pow(1.0 - minf(t * 3.0, 1.0), 2.0)
		var fade: float = 1.0 - maxf(0.0, t - 0.5) / 0.5
		var rx: float = radius * 0.85 * grow
		var ry: float = height * 0.62 * grow
		var c := Vector2(0, -ry * 0.75)
		var pts := PackedVector2Array()
		for i: int in 33:
			var a: float = PI + PI * i / 32.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		pts.append(c + Vector2(rx, ry * 0.75))
		pts.append(c + Vector2(-rx, ry * 0.75))
		BoardFx.poly(self, pts, Color(color, 0.18 * fade))
		draw_polyline(pts.slice(0, 33), Color(1, 1, 1, 0.8 * fade), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, rx, 0.0, TAU, 40, Color(color, 0.7 * fade), 2.5, true)
		draw_set_transform(Vector2.ZERO)
		# a glint sliding over the dome
		var ga: float = PI + PI * clampf(t * 1.6, 0.0, 1.0)
		draw_circle(c + Vector2(cos(ga) * rx, sin(ga) * ry), 5.0, Color(1, 1, 1, 0.9 * fade))

	func _arcane(t: float) -> void:
		var fade: float = 1.0 - t
		draw_set_transform(Vector2.ZERO, _t * 2.0, Vector2(1.0, 1.0))
		var pts := PackedVector2Array()
		var r: float = radius * (0.5 + 0.4 * t)
		for i: int in 7:
			var a: float = TAU * float(i * 2 % 5) / 5.0 - PI * 0.5
			pts.append(Vector2(cos(a), sin(a) * 0.45) * r)
		draw_set_transform(Vector2.ZERO)
		draw_polyline(pts, Color(color, 0.9 * fade), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color, 0.8 * fade), 3.0, true)
		draw_circle(Vector2.ZERO, r * 0.6, Color(color, 0.2 * fade))
		draw_set_transform(Vector2.ZERO)


## A frost road from caster to target (ice spells), drawn on the ground.
class FrostRoad extends Fx:
	var to: Vector2

	func _draw() -> void:
		var t: float = k()
		var grow: float = minf(t * 3.0, 1.0)
		var fade: float = 1.0 - maxf(0.0, t - 0.5) / 0.5
		var end: Vector2 = to * grow
		draw_line(Vector2.ZERO, end, Color(0.75, 0.9, 1.0, 0.35 * fade), 26.0 * size, true)
		draw_line(Vector2.ZERO, end, Color(0.92, 0.98, 1.0, 0.7 * fade), 4.0 * size, true)
		var n: int = 7
		for i: int in n:
			var p: Vector2 = end * (float(i) + 0.5) / n
			var h: float = 12.0 * size * (0.6 + 0.4 * sin(i * 2.3))
			BoardFx.poly(self, PackedVector2Array([p + Vector2(-4, 0) * size, p + Vector2(0, -h), p + Vector2(4, 0) * size]), Color(0.85, 0.95, 1.0, 0.9 * fade))


## Star-up: a gold flash, a big star stamped down on the unit, and small stars rising.
class StarBurst extends Fx:
	var stars: int = 2
	var height: float = 120.0

	func _draw() -> void:
		var t: float = k()
		var fade: float = 1.0 - maxf(0.0, t - 0.6) / 0.4
		var flash: float = maxf(0.0, 1.0 - t * 3.0)
		draw_circle(Vector2(0, -height * 0.5), height * (0.5 + t * 0.6), Color(1.0, 0.85, 0.35, 0.55 * flash))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, height * 0.4 * (0.5 + t * 1.2), 0.0, TAU, 40, Color(1.0, 0.85, 0.35, 0.9 * fade), 5.0 * (1.0 - t) + 1.0, true)
		draw_set_transform(Vector2.ZERO)
		# the stamp: one big star that drops onto the unit and shrinks into place
		var st: float = minf(t / 0.3, 1.0)
		var sr: float = lerpf(height * 0.55, height * 0.2, st)
		var sy: float = -height * 1.2 * (1.0 - st * 0.15)
		if t < 0.55:
			_star(Vector2(0, sy), sr, Color(1.0, 0.84, 0.3, minf(1.0, (0.55 - t) * 5.0)))
		# rising sparkles
		for i: int in 10:
			var a: float = TAU * i / 10.0
			var r: float = height * 0.45 * t
			var p := Vector2(cos(a) * r, -height * 0.4 - height * 0.8 * t + sin(a) * r * 0.3)
			_star(p, 6.0 * (1.0 - t * 0.5), Color(1.0, 0.92, 0.5, fade))

	func _star(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i: int in 10:
			var a: float = -PI / 2.0 + PI * i / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
		BoardFx.poly(self, pts, Color(0.3, 0.17, 0.02, col.a))
		var inner := PackedVector2Array()
		for p: Vector2 in pts:
			inner.append(c + (p - c) * 0.8)
		BoardFx.poly(self, inner, col)


## A copy flying into the kept unit at a star-up: a gold streak with a glowing head.
class Merge extends Fx:
	var from: Vector2
	var to: Vector2

	func _process(delta: float) -> void:
		super._process(delta)
		position = from.lerp(to, 1.0 - pow(1.0 - k(), 2.0)) + Vector2(0, -60.0 * sin(k() * PI))

	func _draw() -> void:
		var t: float = k()
		var back: Vector2 = (from - to).normalized() * 34.0
		draw_line(Vector2.ZERO, back, Color(1.0, 0.85, 0.35, 0.5 * (1.0 - t)), 12.0, true)
		draw_circle(Vector2.ZERO, 14.0, Color(1.0, 0.85, 0.35, 0.45))
		draw_circle(Vector2.ZERO, 7.0, Color(1, 0.97, 0.8))
