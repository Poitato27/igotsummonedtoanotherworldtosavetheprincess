extends Node2D
## Fight animation test: 2 heroines vs 1 raider on the round 3 field, 10 s, scripted (no game rules).
## Run:  godot --path . --write-movie out_juice.avi --fixed-fps 30 -- mode=juice
##       godot --path . --write-movie out_plain.avi --fixed-fps 30 -- mode=plain
## mode=juice: key poses + puppet idle + code effects. mode=plain: same fight with one still sprite each,
## sliding, a dot for the spell, numbers only (the "no extra work" baseline).

const FRAMES := "res://../frames"
const UNIT_H := 112.0          # on-screen height of the idle body in px (1280x800)
const FPS := 30.0
const END_T := 10.0

var juice: bool = true
var t: float = 0.0             # fight clock (stops during hit stop)
var real_t: float = 0.0
var hitstop: float = 0.0
var shake: float = 0.0
var picks: Dictionary = {}
var units: Dictionary = {}
var events: Array = []         # [time, Callable], sorted
var fx_layer: Node2D
var cam: Camera2D
var shader: Shader
var rng := RandomNumberGenerator.new()


class Unit extends Node2D:
	var id: String
	var spr: Sprite2D
	var mat: ShaderMaterial
	var tex: Dictionary = {}        # pose -> Texture2D
	var foot_off: Dictionary = {}   # pose -> Vector2 (sprite offset so the feet sit on the node origin)
	var home: Vector2
	var pose: String = "idle"
	var pose_until: float = -1.0
	var flash_t: float = 0.0
	var hp: float = 1.0
	var hp_shown: float = 1.0
	var team: Color
	var dead: bool = false
	var dissolve: float = 0.0
	var squash: Vector2 = Vector2.ONE
	var facing: float = 1.0

	func set_pose(p: String, until: float = -1.0) -> void:
		if not tex.has(p):
			p = "idle"
		pose = p
		pose_until = until
		spr.texture = tex[p]
		spr.offset = foot_off[p]

	func _draw() -> void:
		# shadow + team ring at the feet, health bar over the head
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.38))
		draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.35))
		draw_arc(Vector2.ZERO, 30.0, 0, TAU, 48, Color(team, 0.85), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if dead:
			return
		var top := -UNIT_H - 16.0
		draw_rect(Rect2(-22, top, 44, 6), Color(0.05, 0.05, 0.05, 0.85))
		draw_rect(Rect2(-21, top + 1, 42 * hp_shown, 4), Color(0.95, 0.85, 0.6))
		draw_rect(Rect2(-21, top + 1, 42 * hp, 4), team.lightened(0.2))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "mode=plain":
			juice = false
	rng.seed = 7
	shader = load("res://unit.gdshader")
	var pj := FileAccess.get_file_as_string(ProjectSettings.globalize_path(FRAMES + "/picks.json"))
	picks = JSON.parse_string(pj) if pj != "" else {}
	var bg := Sprite2D.new()
	bg.texture = ImageTexture.create_from_image(_load(FRAMES + "/field.png"))
	bg.centered = false
	add_child(bg)
	cam = Camera2D.new()
	cam.position = Vector2(640, 400)
	add_child(cam)
	cam.make_current()
	units["maren"] = _make_unit("maren", Vector2(452, 548), Color(0.35, 0.6, 1.0), 0.0)
	units["isolde"] = _make_unit("isolde", Vector2(600, 470), Color(0.35, 0.6, 1.0), 1.7)
	units["raider"] = _make_unit("raider", Vector2(700, 210), Color(1.0, 0.3, 0.25), 3.1)
	fx_layer = Node2D.new()
	fx_layer.z_index = 1000
	add_child(fx_layer)
	_script_fight()


func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return img


func _make_unit(id: String, pos: Vector2, team: Color, phase: float) -> Unit:
	var u := Unit.new()
	u.id = id
	u.team = team
	u.home = pos
	u.position = pos
	u.spr = Sprite2D.new()
	u.spr.centered = false
	u.mat = ShaderMaterial.new()
	u.mat.shader = shader
	u.mat.set_shader_parameter("phase", phase)
	u.mat.set_shader_parameter("idle_on", juice)
	u.mat.set_shader_parameter("outline_px", 1.5 if juice else 0.0)
	u.spr.material = u.mat
	u.add_child(u.spr)
	add_child(u)
	var scale_f := -1.0
	var poses := ["idle"]
	if juice:
		poses += ["windup", "strike", "cast", "hurt"]
	for p in poses:
		var file := "%s/%s/%s_%d.png" % [FRAMES, id, p, int(picks.get(id, {}).get(p, 0))]
		if p == "idle":
			file = "%s/%s/idle_0.png" % [FRAMES, id]
		if not FileAccess.file_exists(ProjectSettings.globalize_path(file)):
			continue
		var img := _load(file)
		var used := img.get_used_rect()
		img = img.get_region(used)
		if scale_f < 0.0:
			scale_f = UNIT_H / float(used.size.y)
		var w := maxi(1, roundi(img.get_width() * scale_f))
		var h := maxi(1, roundi(img.get_height() * scale_f))
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
		var pad := 6
		var big := Image.create(w + pad * 2, h + pad * 2, false, Image.FORMAT_RGBA8)
		big.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(pad, pad))
		u.tex[p] = ImageTexture.create_from_image(big)
		u.foot_off[p] = Vector2(-(w * 0.5 + pad), -(h + pad))
	u.set_pose("idle")
	return u


# ------------------------------------------------------------------ the scripted fight

func at(time: float, f: Callable) -> void:
	events.append([time, f])


func _script_fight() -> void:
	var I: Unit = units["isolde"]
	var M: Unit = units["maren"]
	var R: Unit = units["raider"]
	# raider walks in: two hex hops
	at(1.0, func(): hop(R, Vector2(672, 300), 0.45))
	at(1.6, func(): hop(R, Vector2(640, 385), 0.45))
	at(2.4, func(): melee(I, R, 0.12, false))
	at(3.1, func(): spell(M, R, 0.14))
	at(3.9, func(): melee(R, I, 0.10, false))
	at(4.9, func(): melee(I, R, 0.12, false))
	at(5.7, func(): melee(R, I, 0.09, false))
	at(6.5, func(): spell(M, R, 0.16))
	at(7.4, func(): melee(I, R, 0.5, true))   # crit, kills
	at(8.4, func(): if juice: hop(I, I.home + Vector2(0, -6), 0.35))


func hop(u: Unit, to: Vector2, dur: float) -> void:
	var from := u.position
	u.home = to
	var tw := _tween()
	if juice:
		tw.tween_method(func(k: float):
			u.position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * 22.0)
			u.squash = Vector2(0.94, 1.08) if k < 0.85 else Vector2(1.12, 0.88), 0.0, 1.0, dur)
		tw.tween_callback(func(): _land_puff(u.position))
		tw.tween_property(u, "squash", Vector2.ONE, 0.12)
	else:
		tw.tween_property(u, "position", to, dur)


func melee(a: Unit, b: Unit, dmg: float, crit: bool) -> void:
	if a.dead or b.dead:
		return
	var dir := (b.position - a.position).normalized()
	a.facing = signf(dir.x) if absf(dir.x) > 0.05 else a.facing
	var tw := _tween()
	if juice:
		var wind := 0.16 if not crit else 0.26
		a.set_pose("windup")
		tw.tween_property(a, "position", a.home - dir * 6.0, wind).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(a, "squash", Vector2(1.06, 0.95), wind)
		tw.tween_callback(func():
			a.set_pose("strike", t + 0.35)
			a.squash = Vector2(0.92, 1.08)
			_smear(a, b, crit))
		tw.tween_property(a, "position", a.home + dir * 16.0, 0.06).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _hit(b, dmg, crit, dir))
		tw.tween_interval(0.12)
		tw.tween_property(a, "position", a.home, 0.18).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(a, "squash", Vector2.ONE, 0.18)
	else:
		tw.tween_interval(0.16)
		tw.tween_property(a, "position", a.home + dir * 10.0, 0.08)
		tw.tween_callback(func(): _hit(b, dmg, false, dir))
		tw.tween_property(a, "position", a.home, 0.12)


func spell(a: Unit, b: Unit, dmg: float) -> void:
	if a.dead or b.dead:
		return
	var tw := _tween()
	var src := a.position + Vector2(18, -UNIT_H * 0.62)
	var dst := b.position + Vector2(0, -UNIT_H * 0.5)
	if juice:
		a.set_pose("windup")
		var glow := _glow(src + Vector2(-14, -30), Color(1.0, 0.55, 0.15), 6.0)
		tw.tween_property(glow, "scale", Vector2(3.0, 3.0), 0.32).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			glow.queue_free()
			a.set_pose("cast", t + 0.4)
			a.squash = Vector2(1.08, 0.94)
			_fireball(src, dst, b, dmg))
		tw.tween_property(a, "squash", Vector2.ONE, 0.15)
	else:
		tw.tween_interval(0.3)
		tw.tween_callback(func():
			var dot := _glow(src, Color(1.0, 0.6, 0.2), 6.0)
			var t2 := _tween()
			t2.tween_property(dot, "position", dst, 0.35)
			t2.tween_callback(func():
				dot.queue_free()
				_hit(b, dmg, false, (dst - src).normalized())))


func _hit(b: Unit, dmg: float, crit: bool, dir: Vector2) -> void:
	if b.dead:
		return
	b.hp = maxf(0.0, b.hp - dmg)
	_number(b.position + Vector2(rng.randf_range(-12, 12), -UNIT_H - 22), dmg, crit)
	if juice:
		b.flash_t = 0.09
		b.set_pose("hurt", t + 0.28)
		var kb := _tween()
		kb.tween_property(b, "position", b.home + dir * (14.0 if crit else 7.0), 0.05)
		kb.tween_property(b, "position", b.home, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_sparks(b.position + Vector2(0, -UNIT_H * 0.5) - dir * 10.0, dir, crit)
		if crit:
			hitstop = 0.11
			shake = 7.0
	if b.hp <= 0.0:
		_die(b)


func _die(b: Unit) -> void:
	b.dead = true
	var tw := _tween()
	if juice:
		b.set_pose("hurt", 99.0)
		tw.tween_interval(0.25)
		tw.tween_callback(func(): _embers(b.position + Vector2(0, -UNIT_H * 0.45)))
		tw.tween_property(b, "dissolve", 1.0, 0.7)
		tw.parallel().tween_property(b, "modulate:a", 0.0, 0.9)
	else:
		tw.tween_property(b, "modulate:a", 0.0, 0.5)


# ------------------------------------------------------------------ effects (all code, no art)

func _tween() -> Tween:
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)  # stepped by our own clock, see _step
	tw.pause()
	_tweens.append(tw)
	return tw

var _tweens: Array[Tween] = []


func _glow(pos: Vector2, col: Color, r: float) -> Node2D:
	var n := Glow.new()
	n.col = col
	n.r = r
	n.position = pos
	fx_layer.add_child(n)
	return n


class Glow extends Node2D:
	var col: Color
	var r: float
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	func _draw() -> void:
		for i in 6:
			var k := 1.0 - i / 6.0
			draw_circle(Vector2.ZERO, r * (0.4 + i * 0.35), Color(col, 0.35 * k))
		draw_circle(Vector2.ZERO, r * 0.45, Color(1, 0.95, 0.8, 0.95))


class Arc extends Node2D:
	var life: float = 0.14
	var age: float = 0.0
	var rad: float = 38.0
	var span: float = 2.2
	var width: float = 10.0
	var col: Color = Color(1, 0.97, 0.85)
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	func step(dt: float) -> void:
		age += dt
		queue_redraw()
		if age >= life:
			queue_free()
	func _draw() -> void:
		var k := age / life
		var a0 := -span * 0.5
		var pts := PackedVector2Array()
		var n := 18
		var sweep := lerpf(0.35, 1.0, minf(1.0, k * 2.5))
		for i in n + 1:
			var a := a0 + span * sweep * i / n
			pts.append(Vector2(cos(a), sin(a)) * rad)
		for i in range(n, -1, -1):
			var a := a0 + span * sweep * i / n
			var w := width * sin(PI * i / n) * (1.0 - k)
			pts.append(Vector2(cos(a), sin(a)) * (rad - w))
		draw_colored_polygon(pts, Color(col, 1.0 - k * k))


func _smear(a: Unit, b: Unit, crit: bool) -> void:
	var arc := Arc.new()
	var mid := a.position.lerp(b.position, 0.55) + Vector2(0, -UNIT_H * 0.5)
	arc.position = mid
	arc.rotation = (b.position - a.position).angle()
	arc.rad = 44.0 if crit else 36.0
	arc.width = 14.0 if crit else 10.0
	if a.team.r > 0.8:
		arc.col = Color(1.0, 0.75, 0.6)
	fx_layer.add_child(arc)


func _particles(pos: Vector2, amount: int, life: float, col: Color, speed: Vector2, dir: Vector2, spread: float, grav: Vector2, size: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = grav
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col, 0.0))
	p.color_ramp = g
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	p.emitting = true
	p.seed = rng.randi()
	p.use_fixed_seed = true
	fx_layer.add_child(p)
	return p


func _sparks(pos: Vector2, dir: Vector2, crit: bool) -> void:
	_particles(pos, 22 if crit else 12, 0.35, Color(1.0, 0.9, 0.55), Vector2(160, 380), dir, 55.0, Vector2(0, 600), Vector2(2.0, 3.5))
	var ring := Ring.new()
	ring.position = pos
	ring.max_r = 34.0 if crit else 22.0
	fx_layer.add_child(ring)


class Ring extends Node2D:
	var age := 0.0
	var life := 0.18
	var max_r := 22.0
	var col := Color(1, 1, 0.9)
	func step(dt: float) -> void:
		age += dt
		queue_redraw()
		if age >= life:
			queue_free()
	func _draw() -> void:
		var k := age / life
		draw_arc(Vector2.ZERO, max_r * (0.3 + 0.7 * k), 0, TAU, 32, Color(col, 1.0 - k), 4.0 * (1.0 - k) + 1.0, true)


func _land_puff(pos: Vector2) -> void:
	_particles(pos, 8, 0.4, Color(0.75, 0.8, 0.7, 0.5), Vector2(30, 70), Vector2(0, -1), 80.0, Vector2(0, 40), Vector2(3, 6))


func _embers(pos: Vector2) -> void:
	_particles(pos, 40, 1.1, Color(1.0, 0.55, 0.15), Vector2(30, 120), Vector2(0, -1), 70.0, Vector2(0, -60), Vector2(1.5, 3.0))


func _fireball(src: Vector2, dst: Vector2, b: Unit, dmg: float) -> void:
	var fb := _glow(src, Color(1.0, 0.5, 0.1), 8.0)
	var trail := CPUParticles2D.new()
	trail.amount = 30
	trail.lifetime = 0.3
	trail.gravity = Vector2(0, -80)
	trail.initial_velocity_max = 20
	trail.scale_amount_min = 2.0
	trail.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.7, 0.2))
	g.set_color(1, Color(0.8, 0.1, 0.0, 0.0))
	trail.color_ramp = g
	trail.local_coords = false
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	trail.material = m
	fb.add_child(trail)
	var tw := _tween()
	tw.tween_method(func(k: float): fb.position = src.lerp(dst, k) + Vector2(0, -sin(k * PI) * 40.0), 0.0, 1.0, 0.32)
	tw.tween_callback(func():
		fb.queue_free()
		_particles(dst, 26, 0.45, Color(1.0, 0.55, 0.15), Vector2(80, 260), Vector2(0, -1), 180.0, Vector2(0, 200), Vector2(2.5, 5.0))
		var r := Ring.new()
		r.position = dst
		r.max_r = 40.0
		r.col = Color(1.0, 0.6, 0.2)
		fx_layer.add_child(r)
		shake = maxf(shake, 3.0)
		_hit(b, dmg, false, (dst - src).normalized()))


class Num extends Label:
	var vel: Vector2
	var age := 0.0
	func step(dt: float) -> void:
		age += dt
		vel.y += 600.0 * dt
		position += vel * dt
		if age > 0.5:
			modulate.a = maxf(0.0, 1.0 - (age - 0.5) / 0.3)
		if age > 0.8:
			queue_free()


func _number(pos: Vector2, dmg: float, crit: bool) -> void:
	var n := Num.new()
	n.text = str(roundi(dmg * 600.0)) + ("!" if crit else "")
	n.add_theme_font_size_override("font_size", 26 if crit else 18)
	n.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if crit else Color.WHITE)
	n.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.05))
	n.add_theme_constant_override("outline_size", 5)
	n.position = pos - Vector2(16, 0)
	n.vel = Vector2(rng.randf_range(-40, 40), -220 if juice else -120)
	if not juice:
		n.vel.y = -60
	fx_layer.add_child(n)


# ------------------------------------------------------------------ clock

func _process(_d: float) -> void:
	var dt := 1.0 / FPS
	real_t += dt
	if hitstop > 0.0:
		hitstop -= dt
		_draw_units(0.0)
		_apply_shake(dt)
		return
	t += dt
	events.sort_custom(func(x, y): return x[0] < y[0])
	while events.size() > 0 and events[0][0] <= t:
		var e = events.pop_front()
		(e[1] as Callable).call()
	for tw in _tweens.duplicate():
		if not tw.is_valid():
			_tweens.erase(tw)
			continue
		if not tw.custom_step(dt):
			_tweens.erase(tw)
	for c in fx_layer.get_children():
		if c.has_method("step"):
			c.step(dt)
	_draw_units(dt)
	_apply_shake(dt)
	if real_t >= END_T:
		get_tree().quit()


func _apply_shake(dt: float) -> void:
	if shake > 0.1:
		cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake
		shake *= pow(0.0008, dt)
	else:
		cam.offset = Vector2.ZERO


func _draw_units(dt: float) -> void:
	for u: Unit in units.values():
		u.mat.set_shader_parameter("time_s", real_t)
		if u.pose != "idle" and u.pose_until >= 0.0 and t >= u.pose_until and not u.dead:
			u.set_pose("idle")
		u.flash_t = maxf(0.0, u.flash_t - dt)
		u.mat.set_shader_parameter("flash", 1.0 if u.flash_t > 0.0 else 0.0)
		u.mat.set_shader_parameter("dissolve", u.dissolve)
		u.hp_shown = move_toward(u.hp_shown, u.hp, dt * 0.8)
		u.spr.scale = Vector2(u.squash.x * u.facing, u.squash.y)
		u.z_index = int(u.position.y)
		u.queue_redraw()
