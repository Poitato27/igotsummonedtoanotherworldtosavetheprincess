class_name HeroinePuppet
extends Node2D
## Her talk puppet (GDD §9a): moves full-canvas layers made by tools/puppet/prep_layers.py.
## Breathing, head tilt, hair sway (shader), blinks and mouth steps. Ported from tools/puppet/ (the
## puppet test); layers live in art/puppets/<unit id>/ with a puppet.json. Heroines without layers yet
## use their painting in the talk scene (ChatView), until the PC pipeline makes theirs.

const SWAY_SHADER: Shader = preload("res://art/shaders/hair_sway.gdshader")
const DIR: String = "res://art/puppets/"

@export_dir var folder: String = ""
@export var reduced_motion: bool = false

@export_group("Breathing")
@export var breath_period: float = 3.8
@export var breath_amount: float = 0.010   ## chest stretch, share of height
@export_group("Head")
@export var tilt_degrees: float = 1.6
@export var tilt_period: float = 7.5
@export_group("Hair")
@export var sway_amount: float = 0.0035    ## share of canvas width
@export var sway_speed: float = 1.4
@export_group("Blink")
@export var blink_min: float = 2.0
@export var blink_max: float = 6.0
@export var blink_time: float = 0.14
@export_group("Mouth")
@export var mouth_open_scale: float = 1.9  ## used when there is no open-mouth layer
@export var flap_hold: float = 0.133        ## min time per mouth frame (about 2 frames)
@export var close_delay: float = 0.05      ## keep the mouth open this long after sound stops
@export var half_level: float = 0.15      ## loudness for the half-open mouth
@export var open_level: float = 0.75      ## loudness for the open mouth

## Set from outside: 0..1 voice loudness. Ignored while talk_fake is on.
var talk_level: float = 0.0
## True: make a fake talking pattern (no voice file yet).
var talk_fake: bool = false
## Set from outside: mouth step picked from a lip-sync cue (-1 = use talk_level).
var cue_frame: int = -1

var canvas_size: Vector2 = Vector2.ZERO
var _layers: Array[Dictionary] = []   # {sprite, part, center, box}
var _pivots: Dictionary = {}
var _t: float = 0.0
var _next_blink: float = 1.5
var _blink_start: float = -10.0
var _mouth_open: bool = false
var _mouth_since: float = 0.0
var _flap_since: float = 0.0
var _mouth_frame: int = 0          # 0 closed, 1 half, 2 open
var _last_sound: float = -10.0
var _has_frames: bool = false
var _mouth_sprites: Array[Sprite2D] = []   # closed ... most open, in file order
var _mouth_alpha: PackedFloat32Array = []
@export var mouth_fade: float = 0.0         ## crossfade time between mouth steps
var _rng := RandomNumberGenerator.new()


## True when a heroine has puppet layers (art/puppets/<id>/puppet.json).
static func has_puppet(unit_id: StringName) -> bool:
	return FileAccess.file_exists(DIR + String(unit_id) + "/puppet.json")


func _ready() -> void:
	_rng.seed = 7
	if folder != "":
		load_folder(folder)


func load_folder(path: String) -> void:
	for c in get_children():
		c.queue_free()
	_layers.clear()
	_mouth_sprites.clear()
	_mouth_alpha = PackedFloat32Array()
	_has_frames = false
	folder = path
	var text := FileAccess.get_file_as_string(path.path_join("puppet.json"))
	var data: Dictionary = JSON.parse_string(text) if text != "" else {}
	if data.is_empty():
		push_warning("No puppet at " + path)
		return
	var c: Array = data["canvas"]
	canvas_size = Vector2(float(c[0]), float(c[1]))
	_pivots = data["pivots"]
	var root_uv: float = float(_pivots["hair_root_y"]) / canvas_size.y
	var i := 0
	for e: Dictionary in data["layers"]:
		var tex := load(path.path_join(e["file"])) as Texture2D
		if tex == null:
			push_warning("Missing layer " + str(e["file"]))
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.name = str(e["file"]).get_basename()
		var part: String = e["part"]
		if part == "hair_back" or part == "hair_front":
			var m := ShaderMaterial.new()
			m.shader = SWAY_SHADER
			m.set_shader_parameter("root_y", root_uv)
			m.set_shader_parameter("amp", sway_amount * (1.3 if part == "hair_back" else 0.7))
			m.set_shader_parameter("speed", sway_speed)
			m.set_shader_parameter("phase", float(i) * 0.7)
			s.material = m
		if part == "hidden":
			s.visible = false
		if part.begins_with("mouth_"):
			_has_frames = true
			_mouth_sprites.append(s)
			_mouth_alpha.append(1.0 if _mouth_sprites.size() == 1 else 0.0)
		add_child(s)
		var b: Array = e["box"]
		_layers.append({
			"sprite": s, "part": part,
			"center": Vector2((b[0] + b[2]) * 0.5, (b[1] + b[3]) * 0.5),
			"box": Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]),
		})
		i += 1


func _process(delta: float) -> void:
	if _layers.is_empty() or not visible:
		return
	_t += delta
	var motion := 0.0 if reduced_motion else 1.0
	for l in _layers:
		var s: Sprite2D = l["sprite"]
		if s.material:
			(s.material as ShaderMaterial).set_shader_parameter("enabled", motion)

	# Breathing: stretch the body up from the hips, a touch wider too.
	var breath := (sin(TAU * _t / breath_period) * 0.5 + 0.5) * motion
	var hips := _v(_pivots["hips"])
	var body := _around(hips, Transform2D(0.0, Vector2(1.0 + breath * breath_amount * 0.3,
			1.0 + breath * breath_amount), 0.0, Vector2.ZERO))

	# Head: slow uneven tilt around the neck, riding on the breathing body.
	var neck := body * _v(_pivots["neck"])
	var tilt := deg_to_rad(tilt_degrees) * motion * (
			sin(TAU * _t / tilt_period) * 0.7 + sin(TAU * _t / (tilt_period * 0.43) + 1.0) * 0.3)
	var head := _around(neck, Transform2D(tilt, Vector2.ZERO)) * body

	# Blink.
	if _t >= _next_blink:
		_blink_start = _t
		_next_blink = _t + _rng.randf_range(blink_min, blink_max)
	var bp := (_t - _blink_start) / blink_time
	var shut := 0.0
	if bp >= 0.0 and bp <= 1.0:
		shut = 1.0 - absf(bp * 2.0 - 1.0)  # 0 -> 1 -> 0

	# Mouth: 2-frame flap with a short hold so it never flickers.
	var level := _fake_level() if talk_fake else talk_level
	var want_open := level > 0.35
	if want_open != _mouth_open and _t - _flap_since >= flap_hold:
		_mouth_open = want_open
		_flap_since = _t
	# N-step mouth: pick a step by loudness, hold each step at least flap_hold,
	# move one step at a time when closing, crossfade between steps.
	var n := _mouth_sprites.size()
	if n > 1 and cue_frame >= 0:
		_mouth_frame = clampi(cue_frame, 0, n - 1)
		for k in n:
			_mouth_alpha[k] = 1.0 if k == _mouth_frame else 0.0
	elif n > 1:
		var want := 0
		if level >= half_level:
			_last_sound = _t
			want = clampi(1 + int((level - half_level) / maxf(open_level - half_level, 0.01) * float(n - 2) + 0.5), 1, n - 1)
		elif _t - _last_sound < close_delay:
			want = mini(_mouth_frame, 1)
		# Walk one step at a time (no jumps from closed to wide open).
		if want != _mouth_frame and _t - _mouth_since >= flap_hold:
			if want > _mouth_frame:
				_mouth_frame = mini(want, _mouth_frame + 3)  # open fast
			else:
				_mouth_frame = maxi(want, _mouth_frame - 2)  # close through the steps
			_mouth_since = _t
		var step := delta / maxf(mouth_fade, 0.001)
		for k in n:
			var target := 1.0 if k == _mouth_frame else 0.0
			_mouth_alpha[k] = move_toward(_mouth_alpha[k], target, step)

	for l in _layers:
		var s: Sprite2D = l["sprite"]
		var ctr: Vector2 = l["center"]
		var box: Rect2 = l["box"]
		match l["part"]:
			"body":
				s.transform = body
			"eye":
				s.transform = head * _around(ctr, Transform2D(0.0, Vector2(1.0, maxf(1.0 - shut, 0.05)), 0.0, Vector2.ZERO))
			"lash":
				# Lashes drop to the eye middle and flatten.
				var lash := Transform2D(0.0, Vector2(1.0, 1.0 - shut * 0.6), 0.0, Vector2(0.0, shut * box.size.y * 0.9))
				s.transform = head * _around(ctr, lash)
			"brow":
				s.transform = head * Transform2D(0.0, Vector2(0.0, shut * box.size.y * 0.3))
			var p when p.begins_with("mouth_"):
				var k := _mouth_sprites.find(s)
				# Closed mouth stays solid underneath; open steps fade in on top.
				s.modulate.a = 1.0 if k == 0 else _mouth_alpha[k]
				s.visible = s.modulate.a > 0.001
				s.transform = head
			"hidden":
				pass
			"mouth":
				var top := Vector2(ctr.x, box.position.y)
				var sy := mouth_open_scale if _mouth_open else 1.0
				s.transform = head * _around(top, Transform2D(0.0, Vector2(1.0, sy), 0.0, Vector2.ZERO))
			_:
				s.transform = head


func _fake_level() -> float:
	var n := sin(_t * 21.0) * 0.5 + sin(_t * 33.7 + 1.3) * 0.35 + sin(_t * 7.1) * 0.25
	return clampf(n * 0.5 + 0.5, 0.0, 1.0)


static func _v(a: Variant) -> Vector2:
	var arr: Array = a
	return Vector2(float(arr[0]), float(arr[1]))


## Apply xf around point p.
static func _around(p: Vector2, xf: Transform2D) -> Transform2D:
	return Transform2D(0.0, p) * xf * Transform2D(0.0, -p)
