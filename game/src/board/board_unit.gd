## One unit standing on the board: soft shadow, ring, painted cut-out, and (in its Hud child, drawn
## above every unit) a health bar, a mana bar, the star mark and, on hover, the short name.
class_name BoardUnit
extends Node2D

const SPRITE_SCALE: float = 0.74
## Units on the wall bench stand smaller and a little darker, so the front hex row stays clear.
const BENCH_SCALE: float = 0.8
const BENCH_DARK: float = 0.16
## Bosses stand bigger (prep preview and fight). Their painted frames are the same size as a plain
## unit's, so the size comes from here.
const BOSS_SCALE: float = 1.4
## The board painting's four corner torches (painting pixels), lighting the units' normal maps.
const TORCHES: Array[Vector2] = [Vector2(524, 60), Vector2(1396, 66), Vector2(392, 644), Vector2(1530, 646)]
const SHADER: Shader = preload("res://src/board/unit_sprite.gdshader")

## What this stands for: OwnedUnit (prep), UnitPlacement (ghost) or CombatUnit (fight).
var source: Variant
var data: UnitData
var star: int = 1
var enemy: bool = false
var ghost: bool = false
var hovered: bool = false:
	set(v):
		hovered = v
		hud.queue_redraw()
		queue_redraw()
var held: bool = false
## Standing on the wall bench (smaller, darker).
var on_bench: bool = false
## Short push away from a hit (board pixels), fades out by itself.
var knock: Vector2 = Vector2.ZERO
## Seconds since the star-up pop started (stars pop in one by one), or -1.
var star_pop_t: float = -1.0
var hp_ratio: float = 1.0
var hp_shown: float = 1.0
var shield_ratio: float = 0.0
var mana_ratio: float = 0.0
var show_mana: bool = false
var dead: bool = false
var stun_left: float = 0.0
## Gear: the badge's pulse when the piece works in a fight (1 = just now, falls to 0).
var gear_pulse: float = 0.0
var depth: float = 1.0
## Damage / heal numbers over this unit that are still up (BoardView merges and stacks them).
var numbers: Array[FloatText] = []
## 0..1 while the sell button is held on this unit (drawn as a filling ring at the feet).
var sell_fill: float = 0.0:
	set(v):
		sell_fill = v
		if hud != null:
			hud.queue_redraw()

var body: Node2D       # lunges and shakes move this, not the unit
var sprite: Sprite2D
var hud: BoardUnitHud
var frames: UnitArt.UnitFrames
## &"back" on your side (looking up the board), &"front" for enemies; turns toward targets.
var facing: StringName = &"back"
var _pose: StringName = &"idle"
var _seq: Array[StringName] = []
var _seq_step: float = 0.0
var _mat: ShaderMaterial
var _pose_left: float = 0.0
var _flash: float = 0.0
var _shake: float = 0.0
var _time: float = 0.0
var _phase: float = 0.0
var _dark: float = -1.0
## Attack squash and stretch: < 0 squats (wind up), > 0 stretches tall (the blow). Eased by tweens.
var squash: float = 0.0
var _juice: Tween


func setup(p_source: Variant, p_data: UnitData, p_star: int, p_enemy: bool, p_ghost: bool = false) -> void:
	source = p_source
	data = p_data
	star = p_star
	enemy = p_enemy
	ghost = p_ghost
	frames = UnitArt.frames_for(data, enemy)
	body = Node2D.new()
	add_child(body)
	sprite = Sprite2D.new()
	sprite.centered = false
	facing = &"front" if enemy else &"back"
	_show(frames.idle)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	sprite.material = _mat
	body.add_child(sprite)
	hud = BoardUnitHud.new()
	hud.unit = self
	hud.z_index = 50
	add_child(hud)
	_phase = randf() * TAU
	if ghost:
		# Enemy previews: solid enough to count and read, but grey, cool and red-edged.
		modulate = Color(1, 1, 1, 0.9)
		_mat.set_shader_parameter(&"ghost", 0.62)
		_mat.set_shader_parameter(&"outline_color", Color(0.85, 0.22, 0.16, 0.85))
		_mat.set_shader_parameter(&"outline_px", 2.4)
	_mat.set_shader_parameter(&"rim_k", 0.4 if enemy else 0.22)
	_show(_pose)
	_update_scale()


func is_boss() -> bool:
	return enemy and data != null and data.threat >= 4


func _update_scale() -> void:
	depth = BoardGeometry.depth_scale(position)
	var s: float = SPRITE_SCALE * depth * size_factor() * UnitArt.STAND_IN_FIG_H / frames.fig_h
	sprite.scale = Vector2(s, s)
	var dk: float = BENCH_DARK if on_bench and not held else 0.0
	if _mat != null and dk != _dark:
		_dark = dk
		_mat.set_shader_parameter(&"dark", dk)


## Size against a plain unit on the board: held, bench and boss sizes.
func size_factor() -> float:
	var k: float = 1.12 if held else 1.0
	if on_bench and not held:
		k *= BENCH_SCALE * BoardGeometry.bench_squeeze()
	if is_boss():
		k *= BOSS_SCALE
	return k


func _show(pose: StringName) -> void:
	_pose = pose
	var t: Texture2D = frames.get_tex(facing, pose)
	sprite.texture = t
	var ft: Vector2 = frames.get_foot(facing, pose)
	sprite.offset = Vector2(-(t.get_width() - ft.x) if sprite.flip_h else -ft.x, -ft.y)
	if _mat != null:
		var n: Texture2D = frames.get_normal(facing, pose)
		_mat.set_shader_parameter(&"has_normal", n != null)
		if n != null:
			_mat.set_shader_parameter(&"normal_tex", n)
		_mat.set_shader_parameter(&"flip_x", -1.0 if sprite.flip_h else 1.0)


## Where the weapon or spell hand is now, in this node's space (start of arrows and spells).
func hand_point() -> Vector2:
	var hp: Vector2 = frames.get_hand(facing, _pose)
	if hp.x < 0.0 or sprite == null or sprite.texture == null:
		return body.position + Vector2(0, head_y() * 0.55)
	var x: float = hp.x if not sprite.flip_h else sprite.texture.get_width() - hp.x
	# Through the sprite's and the body's own moves (lunge, lean, squash), so the shot leaves the hand.
	return body.transform * (sprite.transform * (sprite.offset + Vector2(x, hp.y)))


## The pose shown now.
func pose() -> StringName:
	return _pose


## Attack juice over `seconds`: squats and leans back on the wind up, stretches and swings forward
## on the blow (dir_x: +1 hitting to the right, -1 to the left), then settles.
func attack_juice(dir_x: float, seconds: float) -> void:
	if dead:
		return
	_kill_juice()
	var lean: float = 0.07 if dir_x >= 0.0 else -0.07
	var wind: float = seconds * 0.62
	_juice = create_tween()
	_juice.tween_property(self, "squash", -0.09, wind).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_juice.parallel().tween_property(body, "rotation", -lean, wind).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_juice.tween_property(self, "squash", 0.1, seconds * 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_juice.parallel().tween_property(body, "rotation", lean * 1.6, seconds * 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_juice.tween_property(self, "squash", 0.0, seconds * 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_juice.parallel().tween_property(body, "rotation", 0.0, seconds * 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## The winners' cheer when a fight is won: after `delay` seconds, two short hops with a little
## sway (no new art: the idle pose hops).
func cheer(delay: float = 0.0) -> void:
	if dead:
		return
	_kill_juice()
	var side: float = 1.0 if randf() < 0.5 else -1.0
	var h: float = 30.0 * maxf(depth, 0.4)
	_juice = create_tween()
	if delay > 0.0:
		_juice.tween_interval(delay)
	for i: int in 2:
		var tilt: float = 0.12 * side * (1.0 if i == 0 else -1.0)
		_juice.tween_property(self, "squash", -0.08, 0.08).set_ease(Tween.EASE_OUT)
		_juice.tween_property(self, "squash", 0.08, 0.08).set_ease(Tween.EASE_OUT)
		_juice.parallel().tween_property(body, "position:y", -h * (1.0 if i == 0 else 0.7), 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_juice.parallel().tween_property(body, "rotation", tilt, 0.17).set_ease(Tween.EASE_OUT)
		_juice.tween_property(body, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		_juice.parallel().tween_property(body, "rotation", 0.0, 0.15).set_ease(Tween.EASE_IN)
		_juice.parallel().tween_property(self, "squash", 0.0, 0.15)
	_juice.tween_property(self, "squash", -0.06, 0.06)
	_juice.tween_property(self, "squash", 0.0, 0.1)


func _kill_juice() -> void:
	if _juice != null and _juice.is_valid():
		_juice.kill()
	_juice = null
	squash = 0.0

## Holds one pose for a while, then goes back to idle.
func set_pose(pose: StringName, seconds: float) -> void:
	_seq.clear()
	_show(pose)
	_pose_left = seconds


## Plays poses in order (attack: wind up, swing, hit) over the given time.
func play_sequence(poses: Array[StringName], seconds: float) -> void:
	if poses.is_empty():
		return
	_seq = poses.duplicate()
	_seq_step = seconds / poses.size()
	_show(_seq.pop_front())
	_pose_left = _seq_step


## Turns toward a direction (dx, dy in board pixels): mirror left/right, back view when it is up the board.
func face(dx: float, dy: float = 0.0) -> void:
	if absf(dx) > 2.0:
		sprite.flip_h = dx < 0.0
	if absf(dy) > 2.0 and frames.has_facing(&"front") and frames.has_facing(&"back"):
		facing = &"back" if dy < 0.0 else &"front"
	_show(_pose)


func flash(strength: float = 1.0) -> void:
	_flash = maxf(_flash, strength)


func shake(amount: float = 1.0) -> void:
	_shake = maxf(_shake, amount)


## Top of the head, in this node's space (for bars and numbers).
func head_y() -> float:
	return -205.0 * SPRITE_SCALE * depth * size_factor()


## Middle of the body, in this node's space (where hits land).
func chest() -> Vector2:
	return Vector2(0, head_y() * 0.55)


## A fall: holds the hurt pose, tips away from the blow, slides back a little and fades.
## Returns the seconds it takes.
func fall(away: Vector2, seconds: float) -> float:
	dead = true
	_kill_juice()
	_seq.clear()
	_show(frames.hurt)
	_pose_left = 1000.0
	_shake = 0.0
	var dir: float = 1.0 if away.x >= 0.0 else -1.0
	var back: Vector2 = away.normalized() * 22.0 * depth if away.length() > 0.1 else Vector2(0, -10.0 * depth)
	var tw: Tween = create_tween()
	tw.tween_property(self, "position", position + back, seconds * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(body, "rotation", dir * 1.25, seconds * 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(seconds * 0.12)
	tw.parallel().tween_property(body, "position:y", 6.0 * depth, seconds * 0.55).set_delay(seconds * 0.12)
	tw.tween_property(self, "modulate:a", 0.0, seconds * 0.4)
	queue_redraw()
	return seconds


## Star-up moment: a hop and the stars popping in one by one.
func star_up() -> void:
	star_pop_t = 0.0
	flash(1.0)
	if frames.cast.size() > 0:
		play_sequence(frames.cast, 0.6)
	var tw: Tween = create_tween()
	tw.tween_property(body, "position:y", -36.0 * depth, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(body, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(body, "position:y", -12.0 * depth, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)


func _update_light() -> void:
	if _mat == null or frames == null:
		return
	var p: Vector2 = position + Vector2(0, head_y() * 0.5)
	var best: Array[Vector2] = []
	var dist: Array[float] = []
	for t: Vector2 in TORCHES:
		var d: float = p.distance_to(t)
		var at: int = 0
		while at < dist.size() and dist[at] < d:
			at += 1
		dist.insert(at, d)
		best.insert(at, t)
	for i: int in 2:
		var v: Vector2 = best[i] - p
		var dir := Vector2(v.x, -v.y).normalized()
		var k: float = clampf(1.15 - dist[i] / 1000.0, 0.2, 1.0)
		_mat.set_shader_parameter(&"light_a" if i == 0 else &"light_b", dir)
		_mat.set_shader_parameter(&"light_a_k" if i == 0 else &"light_b_k", k)


func _process(delta: float) -> void:
	_time += delta
	_update_scale()
	if star_pop_t >= 0.0:
		star_pop_t += delta
		if star_pop_t > 2.0:
			star_pop_t = -1.0
	if _pose_left > 0.0 and not dead:
		_pose_left -= delta
		if _pose_left <= 0.0:
			if not _seq.is_empty():
				_show(_seq.pop_front())
				_pose_left = _seq_step
			else:
				_show(frames.idle)
	_flash = maxf(0.0, _flash - delta * 7.0)
	_mat.set_shader_parameter(&"flash", _flash * 0.85)
	knock = knock.move_toward(Vector2.ZERO, delta * 90.0 * maxf(depth, 0.3))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 6.0)
		sprite.position = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * 5.0 * _shake * depth + knock
	else:
		sprite.position = knock
	if Engine.get_process_frames() % 4 == 0 or _time <= delta:
		_update_light()
	# Idle breathing: a tiny squash; attacks and cheers add a bigger one (feet stay put).
	var b: float = 1.0 + 0.012 * sin(_time * 2.3 + _phase)
	body.scale = Vector2((2.0 - b) * (1.0 - squash * 0.6), b * (1.0 + squash))
	if gear_pulse > 0.0:
		gear_pulse = maxf(0.0, gear_pulse - delta * 1.6)
	if stun_left > 0.0:
		stun_left -= delta
	hp_shown = move_toward(hp_shown, hp_ratio, delta * 1.2)
	hud.queue_redraw()


func _draw() -> void:
	var w: float = 44.0 * depth * (BOSS_SCALE if is_boss() else 1.0)
	# Soft shadow.
	for i: int in 4:
		var k: float = 1.0 - i * 0.18
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, w * k, Color(0, 0, 0, 0.13))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	var ring: Color = UnitArt.ring_color(data, enemy)
	if hovered or held:
		ring = ring.lightened(0.35)
	if ghost:
		var n: int = 16
		var gw: float = w
		draw_circle(Vector2.ZERO, gw, Color(0.55, 0.08, 0.05, 0.22))
		for i: int in n:
			var a0: float = TAU * i / n
			draw_arc(Vector2.ZERO, gw, a0, a0 + TAU / n * 0.55, 6, Color(0.1, 0.03, 0.02, 0.7), 6.0, true)
			draw_arc(Vector2.ZERO, gw, a0, a0 + TAU / n * 0.55, 6, ring.lightened(0.15), 3.4, true)
	elif not dead:
		draw_arc(Vector2.ZERO, w, 0.0, TAU, 48, ring.darkened(0.45), 5.0, true)
		draw_arc(Vector2.ZERO, w, 0.0, TAU, 48, ring, 2.6, true)
	draw_set_transform(Vector2.ZERO)


## Ends any lunge or shake and puts the body back.
func settle() -> void:
	_kill_juice()
	body.position = Vector2.ZERO
	body.rotation = 0.0
	knock = Vector2.ZERO
	_seq.clear()
	_show(frames.idle)


## Ready to stand again in a new prep refresh (BoardView reuses units that are still there):
## same unit, maybe a new place, star or bench state; drops hover, hold and sell fill.
func reuse(p_star: int, p_on_bench: bool) -> void:
	star = p_star
	on_bench = p_on_bench
	held = false
	z_index = 0
	sell_fill = 0.0
	hovered = false
	_update_scale()
