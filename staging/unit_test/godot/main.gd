extends Node2D
## Spell test (18 Dec 2026): Maren casts "Ember Lance" on the picked fight board. Only Maren's body changes
## between runs, so the two clips can be compared blind. Not part of the game.
##   godot --path . --write-movie out_A.avi --fixed-fps 30 -- set=old_17dec      (17 Dec klein poses)
##   godot --path . --write-movie out_B.avi --fixed-fps 30 -- set=guided         (3D-guided poses + normal map)
## Optional: board=<png/jpg path>. Frames come from ../court_mage/<set>/frames.json (made by tools/units/prep.py).

const ROOT := "res://.."
const UNIT_H := 120.0           # on-screen height of a standing unit at 1920x1080
const END_T := 9.0
const EMBER := Color(1.0, 0.55, 0.18)

var set_name := "guided"
var unit_id := "court_mage"
var board_path := ""
var t := 0.0
var hitstop := 0.0
var shake := 0.0
var events: Array = []
var fx: Node2D
var cam: Camera2D
var shader: Shader
var glow_tex: Texture2D
var rng := RandomNumberGenerator.new()
var units: Dictionary = {}
var torches: Array[PointLight2D] = []


class Unit extends Node2D:
	var spr: Sprite2D
	var mat: ShaderMaterial
	var frames: Dictionary = {}     # facing -> pose -> {tex, hand, foot, fig_h, flip}
	var facing := "front"
	var pose := "idle"
	var scale_f := 1.0
	var home: Vector2
	var team: Color
	var hp := 1.0
	var hp_shown := 1.0
	var dead := false
	var squash := Vector2.ONE
	var flip := false               # true = looks to screen left

	func show_pose(p: String) -> void:
		var fs: Dictionary = frames.get(facing, frames.values()[0])
		if not fs.has(p):
			p = "idle"
		pose = p
		var f: Dictionary = fs[p]
		spr.texture = f.tex
		spr.offset = -f.foot
		var fl: bool = f.flip != flip
		spr.scale = Vector2((-1.0 if fl else 1.0) * scale_f * squash.x, scale_f * squash.y)

	func has_pose(p: String) -> bool:
		return frames.get(facing, frames.values()[0]).has(p)

	func hand_pos() -> Vector2:
		var f: Dictionary = frames.get(facing, frames.values()[0])[pose]
		var v: Vector2 = (f.hand - f.foot) * scale_f
		if f.flip != flip:
			v.x = -v.x
		return position + v

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 34.0, Color(0, 0, 0, 0.32))
		draw_arc(Vector2.ZERO, 34.0, 0, TAU, 48, Color(team, 0.9), 3.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if dead:
			return
		var top := -UNIT_H - 22.0
		draw_rect(Rect2(-26, top, 52, 7), Color(0.05, 0.05, 0.05, 0.85))
		draw_rect(Rect2(-25, top + 1, 50 * hp_shown, 5), Color(0.95, 0.85, 0.6))
		draw_rect(Rect2(-25, top + 1, 50 * hp, 5), team.lightened(0.15))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("set="):
			set_name = a.substr(4)
		elif a.begins_with("unit="):
			unit_id = a.substr(5)
		elif a.begins_with("board="):
			board_path = a.substr(6)
	rng.seed = 18
	shader = load("res://unit.gdshader")
	glow_tex = _make_glow()
	var bg := Sprite2D.new()
	var bp := board_path if board_path != "" else ProjectSettings.globalize_path(ROOT + "/board.jpg")
	bg.texture = ImageTexture.create_from_image(Image.load_from_file(bp))
	bg.centered = false
	bg.position = Vector2(0, -4)
	add_child(bg)
	var dusk := CanvasModulate.new()
	dusk.color = Color(0.9, 0.86, 0.84)
	add_child(dusk)
	for p in [Vector2(527, 60), Vector2(1397, 66), Vector2(391, 642), Vector2(1531, 644)]:
		var l := _light(p, Color(1.0, 0.62, 0.3), 0.55, 3.2)
		torches.append(l)
	cam = Camera2D.new()
	cam.position = Vector2(960, 540)
	add_child(cam)
	cam.make_current()
	units["maren"] = _make_maren(Vector2(748, 668))   # the hero unit (Maren or Isolde)
	units["a"] = _make_raider(Vector2(1100, 300), 1.3)
	units["b"] = _make_raider(Vector2(1240, 470), 2.1)
	units["b"].visible = false
	fx = Node2D.new()
	fx.z_index = 1000
	add_child(fx)
	_script()


# ------------------------------------------------------------------ building

func _img(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(path))


func _light(p: Vector2, c: Color, energy: float, scl: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = glow_tex
	l.color = c
	l.energy = energy
	l.texture_scale = scl
	l.height = 60.0
	l.position = p
	add_child(l)
	return l


func _make_glow() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	return gt


func _new_unit(pos: Vector2, team: Color, phase: float) -> Unit:
	var u := Unit.new()
	u.team = team
	u.home = pos
	u.position = pos
	u.z_index = int(pos.y)
	u.spr = Sprite2D.new()
	u.spr.centered = false
	u.mat = ShaderMaterial.new()
	u.mat.shader = shader
	u.mat.set_shader_parameter("phase", phase)
	u.spr.material = u.mat
	u.add_child(u.spr)
	add_child(u)
	return u


func _make_maren(pos: Vector2) -> Unit:
	var u := _new_unit(pos, Color(0.35, 0.62, 1.0), 0.0)
	var dir := ROOT + "/" + unit_id + "/" + set_name
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(dir + "/frames.json")))
	for facing in cfg.facings:
		u.frames[facing] = {}
		for pose in cfg.facings[facing]:
			var f: Dictionary = cfg.facings[facing][pose]
			var tex: Texture2D = ImageTexture.create_from_image(_img(dir + "/" + f.img))
			if f.get("normal", "") != "":
				var ct := CanvasTexture.new()
				ct.diffuse_texture = tex
				ct.normal_texture = ImageTexture.create_from_image(_img(dir + "/" + f.normal))
				tex = ct
			u.frames[facing][pose] = {"tex": tex, "hand": Vector2(f.hand[0], f.hand[1]), "foot": Vector2(f.foot[0], f.foot[1]),
				"flip": bool(f.get("flip", false))}
	u.scale_f = UNIT_H / float(cfg.fig_h)
	u.show_pose("idle")
	return u


func _make_raider(pos: Vector2, phase: float) -> Unit:
	var u := _new_unit(pos, Color(1.0, 0.32, 0.26), phase)
	u.frames["front"] = {}
	var fig_h := 0.0
	for p in [["idle", "idle_0"], ["windup", "windup_2"], ["strike", "strike_0"], ["hurt", "hurt_2"]]:
		var img := _img(ROOT + "/raider/" + p[1] + ".png")
		var used := img.get_used_rect()
		if p[0] == "idle":
			fig_h = used.size.y
		u.frames["front"][p[0]] = {"tex": ImageTexture.create_from_image(img), "hand": Vector2(img.get_width() * 0.5, 0),
			"foot": Vector2(img.get_width() * 0.5, used.end.y), "flip": false}
	u.scale_f = UNIT_H * 1.05 / fig_h
	u.flip = true
	u.show_pose("idle")
	return u


# ------------------------------------------------------------------ the scripted fight

func at(time: float, f: Callable) -> void:
	events.append([time, f])


func _script() -> void:
	if unit_id == "isolde":
		_script_sword()
		return
	var M: Unit = units["maren"]
	var A: Unit = units["a"]
	var B: Unit = units["b"]
	at(0.7, func(): ember_lance(M, A, 0.38))
	at(2.3, func():
		B.visible = true
		hop(B, Vector2(1052, 560), 0.4))
	at(2.85, func(): hop(B, Vector2(870, 668), 0.4))
	at(3.6, func(): melee(B, M, 0.22))
	at(4.6, func(): ember_lance(M, B, 1.0))
	at(6.6, func(): ember_lance(M, A, 0.7))


func _script_sword() -> void:
	var I: Unit = units["maren"]
	var A: Unit = units["a"]
	var B: Unit = units["b"]
	B.position = Vector2(1380, 640)
	B.home = B.position
	at(0.5, func(): hop(I, Vector2(866, 560), 0.4))
	at(1.0, func(): hop(I, Vector2(985, 455), 0.4))
	at(1.7, func(): melee(I, A, 0.35))
	at(2.6, func(): melee(A, I, 0.15))
	at(3.4, func(): melee(I, A, 0.7))
	at(4.0, func():
		B.visible = true
		hop(B, Vector2(1230, 590), 0.4))
	at(4.5, func(): hop(B, Vector2(1100, 560), 0.4))
	at(5.2, func(): melee(I, B, 0.4))
	at(6.1, func(): melee(B, I, 0.15))
	at(6.9, func(): melee(I, B, 0.7))


func _tween() -> Tween:
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	return tw


func face(u: Unit, target: Vector2) -> void:
	var d := target - u.position
	u.flip = d.x < 0.0
	if u.frames.has("back"):
		u.facing = "front" if d.y > 60.0 else "back"


func hop(u: Unit, to: Vector2, dur: float) -> void:
	var from := u.position
	u.home = to
	face(u, to)
	var tw := _tween()
	tw.tween_method(func(k: float):
		u.position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * 26.0)
		u.squash = Vector2(0.94, 1.08) if k < 0.85 else Vector2(1.1, 0.9)
		u.z_index = int(u.position.y)
		u.show_pose("idle"), 0.0, 1.0, dur)
	tw.tween_callback(func():
		_puff(u.position, Color(0.55, 0.45, 0.32, 0.6), 10)
		u.squash = Vector2.ONE
		u.show_pose("idle"))


func melee(a: Unit, b: Unit, dmg: float) -> void:
	face(a, b.position)
	var dir := (b.position - a.position).normalized()
	a.show_pose("windup")
	var tw := _tween()
	tw.tween_property(a, "position", a.home - dir * 8.0, 0.22).set_ease(Tween.EASE_OUT)
	if a.has_pose("swing"):   # half-lunge in-between: the drop into the lunge reads as motion, not a size pop
		tw.tween_callback(func(): a.show_pose("swing"))
		tw.tween_property(a, "position", a.home + dir * 4.0, 0.05)
	tw.tween_callback(func():
		a.show_pose("strike")
		_smear(a.position + Vector2(0, -60), b.position + Vector2(0, -60)))
	tw.tween_property(a, "position", a.home + dir * 18.0, 0.06)
	tw.tween_callback(func(): _hit(b, dmg, dir, false))
	tw.tween_interval(0.25)
	if a.has_pose("swing"):
		tw.tween_property(a, "position", a.home + dir * 8.0, 0.08)
		tw.tween_callback(func(): a.show_pose("swing"))
	tw.tween_property(a, "position", a.home, 0.14)
	tw.tween_callback(func(): a.show_pose("idle"))


func ember_lance(m: Unit, target: Unit, dmg: float) -> void:
	if m.dead or target.dead:
		return
	face(m, target.position)
	m.show_pose("charge")
	var hand := m.hand_pos()
	# charge: glow at the hand, a light that ramps up, embers pulled in, the target hex marked
	var orb := Sprite2D.new()
	orb.texture = glow_tex
	orb.modulate = Color(1.0, 0.7, 0.3, 0.0)
	orb.scale = Vector2.ONE * 0.05
	orb.position = hand
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	orb.material = add
	fx.add_child(orb)
	var core := Sprite2D.new()
	core.texture = glow_tex
	core.material = add
	core.modulate = Color(1, 0.95, 0.8, 0.0)
	core.scale = Vector2.ONE * 0.02
	orb.add_child(core)
	var light := _light(hand, EMBER, 0.0, 1.2)
	_mark_hex(target.position, 0.75)
	var pull := _embers(hand, true)
	var charge := 0.6
	var tw := _tween()
	tw.tween_property(orb, "modulate:a", 0.9, charge)
	tw.parallel().tween_property(orb, "scale", Vector2.ONE * 0.55, charge).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(core, "modulate:a", 1.0, charge)
	tw.parallel().tween_property(core, "scale", Vector2.ONE * 0.4, charge)
	tw.parallel().tween_property(light, "energy", 1.6, charge)
	tw.parallel().tween_property(m, "squash", Vector2(1.04, 0.97), charge)
	tw.tween_callback(func():
		pull.emitting = false
		m.show_pose("release")
		m.squash = Vector2(0.95, 1.05)
		var from := m.hand_pos()
		orb.position = from
		light.position = from
		_lance(from, target, dmg, orb, light))
	tw.tween_interval(0.45)
	tw.tween_property(m, "squash", Vector2.ONE, 0.1)
	tw.tween_callback(func(): m.show_pose("idle"))


func _lance(from: Vector2, target: Unit, dmg: float, orb: Sprite2D, light: PointLight2D) -> void:
	var to := target.position + Vector2(0, -UNIT_H * 0.5)
	var dir := (to - from).normalized()
	var trail := Line2D.new()
	trail.width = 22.0
	var wc := Curve.new()
	wc.add_point(Vector2(0, 0.1))
	wc.add_point(Vector2(1, 1))
	trail.width_curve = wc
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.3, 0.05, 0.0))
	grad.set_color(1, Color(1.0, 0.92, 0.7, 1.0))
	trail.gradient = grad
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	trail.material = add
	fx.add_child(trail)
	var fly := 0.16
	var tw := _tween()
	tw.tween_method(func(k: float):
		var head := from.lerp(to, k)
		orb.position = head
		light.position = head
		trail.clear_points()
		trail.add_point(from.lerp(to, maxf(0.0, k - 0.55)))
		trail.add_point(head), 0.0, 1.0, fly)
	tw.tween_callback(func():
		orb.queue_free()
		_hit(target, dmg, dir, true)
		_burst(to)
		_scorch(target.position)
		light.energy = 3.2
		light.texture_scale = 2.6)
	tw.tween_property(trail, "modulate:a", 0.0, 0.18)
	tw.parallel().tween_property(light, "energy", 0.0, 0.45)
	tw.tween_callback(func():
		trail.queue_free()
		light.queue_free())


# ------------------------------------------------------------------ effects

func _hit(u: Unit, dmg: float, dir: Vector2, big: bool) -> void:
	if u.dead:
		return
	u.hp = maxf(0.0, u.hp - dmg)
	u.show_pose("hurt")
	u.mat.set_shader_parameter("flash", 1.0)
	var tw := _tween()
	tw.tween_method(func(v: float): u.mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.16)
	tw.parallel().tween_property(u, "position", u.home + dir * 10.0, 0.05)
	tw.tween_property(u, "position", u.home, 0.16)
	tw.tween_property(u, "hp_shown", u.hp, 0.3)
	tw.tween_callback(func():
		if u.hp <= 0.0:
			_die(u)
		else:
			u.show_pose("idle"))
	hitstop = 0.07 if big else 0.03
	shake = 7.0 if big else 3.0
	_number(u.position + Vector2(0, -UNIT_H - 30), str(int(dmg * 900)), big)


func _die(u: Unit) -> void:
	u.dead = true
	u.queue_redraw()
	_puff(u.position + Vector2(0, -50), Color(0.3, 0.25, 0.22, 0.7), 24)
	var tw := _tween()
	tw.tween_property(u, "modulate", Color(1, 0.5, 0.3, 0.0), 0.5)
	tw.parallel().tween_property(u, "position", u.position + Vector2(0, 10), 0.5)


func _mark_hex(p: Vector2, dur: float) -> void:
	var n := Node2D.new()
	n.position = p
	n.z_index = -1
	var k := {"v": 0.0}
	n.draw.connect(func():
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
		var pts := PackedVector2Array()
		for i in 7:
			var ang := deg_to_rad(60.0 * i + 30.0)
			pts.append(Vector2(cos(ang), sin(ang)) * 58.0)
		n.draw_colored_polygon(pts.slice(0, 6), Color(1.0, 0.45, 0.15, 0.18 * k.v))
		n.draw_polyline(pts, Color(1.0, 0.6, 0.25, 0.9 * k.v), 3.0, true))
	add_child(n)
	var tw := _tween()
	tw.tween_method(func(v: float):
		k.v = v
		n.queue_redraw(), 0.0, 1.0, 0.2)
	tw.tween_interval(dur)
	tw.tween_method(func(v: float):
		k.v = v
		n.queue_redraw(), 1.0, 0.0, 0.3)
	tw.tween_callback(n.queue_free)


func _embers(p: Vector2, inward: bool) -> CPUParticles2D:
	var e := CPUParticles2D.new()
	e.position = p
	e.amount = 26
	e.lifetime = 0.45
	e.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = 40.0 if inward else 4.0
	e.radial_accel_min = -260.0 if inward else 40.0
	e.radial_accel_max = -200.0 if inward else 120.0
	e.gravity = Vector2(0, -40)
	e.scale_amount_min = 2.0
	e.scale_amount_max = 4.0
	e.color = Color(1.0, 0.7, 0.3)
	var cr := Gradient.new()
	cr.set_color(0, Color(1, 0.9, 0.5, 1))
	cr.set_color(1, Color(1, 0.3, 0.05, 0))
	e.color_ramp = cr
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	e.material = add
	fx.add_child(e)
	e.emitting = true
	get_tree().create_timer(2.0).timeout.connect(e.queue_free)
	return e


func _burst(p: Vector2) -> void:
	var e := CPUParticles2D.new()
	e.position = p
	e.amount = 46
	e.one_shot = true
	e.explosiveness = 0.95
	e.lifetime = 0.6
	e.direction = Vector2(0, -1)
	e.spread = 180.0
	e.initial_velocity_min = 120.0
	e.initial_velocity_max = 320.0
	e.damping_min = 200.0
	e.damping_max = 320.0
	e.gravity = Vector2(0, 120)
	e.scale_amount_min = 2.5
	e.scale_amount_max = 6.0
	var cr := Gradient.new()
	cr.set_color(0, Color(1, 0.95, 0.7, 1))
	cr.set_color(1, Color(1, 0.25, 0.02, 0))
	e.color_ramp = cr
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	e.material = add
	fx.add_child(e)
	e.emitting = true
	var ring := Sprite2D.new()
	ring.texture = glow_tex
	ring.material = add
	ring.position = p
	ring.modulate = Color(1, 0.75, 0.4, 0.95)
	ring.scale = Vector2.ONE * 0.3
	fx.add_child(ring)
	var tw := _tween()
	tw.tween_property(ring, "scale", Vector2.ONE * 1.6, 0.25).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.25)
	tw.tween_callback(ring.queue_free)
	get_tree().create_timer(1.5).timeout.connect(e.queue_free)


func _scorch(p: Vector2) -> void:
	var n := Node2D.new()
	n.position = p
	n.z_index = 1
	n.draw.connect(func():
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		n.draw_circle(Vector2.ZERO, 40.0, Color(0.1, 0.05, 0.03, 0.45))
		n.draw_circle(Vector2.ZERO, 26.0, Color(0.05, 0.02, 0.01, 0.4)))
	add_child(n)
	var tw := _tween()
	tw.tween_interval(1.2)
	tw.tween_property(n, "modulate:a", 0.0, 1.0)
	tw.tween_callback(n.queue_free)


func _puff(p: Vector2, c: Color, n: int) -> void:
	var e := CPUParticles2D.new()
	e.position = p
	e.amount = n
	e.one_shot = true
	e.explosiveness = 1.0
	e.lifetime = 0.5
	e.direction = Vector2(0, -1)
	e.spread = 80.0
	e.initial_velocity_min = 30.0
	e.initial_velocity_max = 90.0
	e.scale_amount_min = 3.0
	e.scale_amount_max = 7.0
	e.color = c
	fx.add_child(e)
	e.emitting = true
	get_tree().create_timer(1.2).timeout.connect(e.queue_free)


func _smear(a: Vector2, b: Vector2) -> void:
	var l := Line2D.new()
	var mid := (a + b) * 0.5 + Vector2(0, -30)
	for i in 9:
		var k := i / 8.0
		l.add_point(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
	l.width = 14.0
	l.default_color = Color(1, 1, 0.95, 0.8)
	var wc := Curve.new()
	wc.add_point(Vector2(0, 0))
	wc.add_point(Vector2(0.5, 1))
	wc.add_point(Vector2(1, 0))
	l.width_curve = wc
	fx.add_child(l)
	var tw := _tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.18)
	tw.tween_callback(l.queue_free)


func _number(p: Vector2, s: String, big: bool) -> void:
	var lb := Label.new()
	lb.text = s
	lb.add_theme_font_size_override("font_size", 34 if big else 26)
	lb.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35) if big else Color(1, 1, 1))
	lb.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.0))
	lb.add_theme_constant_override("outline_size", 8)
	lb.position = p - Vector2(30, 0)
	fx.add_child(lb)
	var tw := _tween()
	tw.tween_property(lb, "position", lb.position + Vector2(0, -40), 0.7).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, 0.7).set_delay(0.35)
	tw.tween_callback(lb.queue_free)


# ------------------------------------------------------------------ clock

func _process(delta: float) -> void:
	for u in units.values():
		u.mat.set_shader_parameter("time_s", t)
		u.show_pose(u.pose)
		u.queue_redraw()
	for i in torches.size():
		torches[i].energy = 0.55 + 0.08 * sin(t * 9.0 + i * 1.7) + 0.05 * sin(t * 23.0 + i)
	if shake > 0.0:
		cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake
		shake = maxf(0.0, shake - delta * 40.0)
	else:
		cam.offset = Vector2.ZERO
	if hitstop > 0.0:
		hitstop -= 1.0 / 30.0
		get_tree().paused = false
		Engine.time_scale = 0.05
		return
	Engine.time_scale = 1.0
	t += delta
	while events.size() > 0 and events[0][0] <= t:
		var e = events.pop_front()
		e[1].call()
	if t >= END_T:
		get_tree().quit()
