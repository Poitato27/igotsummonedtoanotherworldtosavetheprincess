## One unit standing on the board: soft shadow, ring, painted cut-out, and (in its Hud child, drawn
## above every unit) a health bar, a mana bar, the star mark and, on hover, the short name.
class_name BoardUnit
extends Node2D

const SPRITE_SCALE: float = 0.74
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
var hp_ratio: float = 1.0
var hp_shown: float = 1.0
var shield_ratio: float = 0.0
var mana_ratio: float = 0.0
var show_mana: bool = false
var dead: bool = false
var stun_left: float = 0.0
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
		modulate = Color(1, 1, 1, 0.42)
	_update_scale()


func _update_scale() -> void:
	depth = BoardGeometry.depth_scale(position)
	var s: float = SPRITE_SCALE * depth * (1.12 if held else 1.0) * UnitArt.STAND_IN_FIG_H / frames.fig_h
	sprite.scale = Vector2(s, s)


func _show(pose: StringName) -> void:
	_pose = pose
	var t: Texture2D = frames.get_tex(facing, pose)
	sprite.texture = t
	var ft: Vector2 = frames.get_foot(facing, pose)
	sprite.offset = Vector2(-(t.get_width() - ft.x) if sprite.flip_h else -ft.x, -ft.y)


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
	return -205.0 * SPRITE_SCALE * depth


func _process(delta: float) -> void:
	_time += delta
	_update_scale()
	if _pose_left > 0.0:
		_pose_left -= delta
		if _pose_left <= 0.0:
			if not _seq.is_empty():
				_show(_seq.pop_front())
				_pose_left = _seq_step
			else:
				_show(frames.idle)
	_flash = maxf(0.0, _flash - delta * 7.0)
	_mat.set_shader_parameter(&"flash", _flash * 0.85)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 6.0)
		sprite.position = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * 5.0 * _shake * depth
	else:
		sprite.position = Vector2.ZERO
	# Idle breathing: a tiny squash.
	var b: float = 1.0 + 0.012 * sin(_time * 2.3 + _phase)
	body.scale = Vector2(2.0 - b, b)
	if stun_left > 0.0:
		stun_left -= delta
	hp_shown = move_toward(hp_shown, hp_ratio, delta * 1.2)
	hud.queue_redraw()


func _draw() -> void:
	var w: float = 44.0 * depth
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
		for i: int in n:
			var a0: float = TAU * i / n
			draw_arc(Vector2.ZERO, w, a0, a0 + TAU / n * 0.55, 6, ring, 3.0, true)
	elif not dead:
		draw_arc(Vector2.ZERO, w, 0.0, TAU, 48, ring.darkened(0.45), 5.0, true)
		draw_arc(Vector2.ZERO, w, 0.0, TAU, 48, ring, 2.6, true)
	draw_set_transform(Vector2.ZERO)


## Ends any lunge or shake and puts the body back.
func settle() -> void:
	body.position = Vector2.ZERO
	_seq.clear()
	_show(frames.idle)
