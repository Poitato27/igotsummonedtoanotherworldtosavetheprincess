## Renders a small picture of each unit's 3D model (real or stand-in) for shop cards and the unit card,
## once per unit, in its own little world. Until a picture is ready, callers draw a plain color.
## On the headless test runner nothing renders, so pictures simply never arrive.
class_name PortraitCache
extends Node

signal portrait_ready(unit_id: StringName)

const SIZE: Vector2i = Vector2i(320, 208)

var _cache: Dictionary[StringName, Texture2D] = {}
var _queue: Array[UnitData] = []
var _busy: bool = false
var _vp: SubViewport
var _stage: Node3D


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0.0, 1.9, 4.4)
	_vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0.0, 1.5, 0.0), Vector3.UP)
	cam.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	key.light_energy = 1.2
	_vp.add_child(key)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.7)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)


func get_portrait(data: UnitData) -> Texture2D:
	if data == null:
		return null
	if _cache.has(data.id):
		return _cache[data.id]
	if not _queue.has(data) and DisplayServer.get_name() != "headless":
		_queue.append(data)
		if not _busy:
			_next()
	return null


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var data: UnitData = _queue.pop_front()
	for c: Node in _stage.get_children():
		c.queue_free()
	var m := UnitModel.new()
	_stage.add_child(m)
	m.setup(data, 1, data.is_enemy, Color(0.8, 0.2, 0.2))
	m.face(Vector3(0.45, 0, 1), true)
	m.set_process(false)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	if img != null and not img.is_empty():
		_cache[data.id] = ImageTexture.create_from_image(img)
		portrait_ready.emit(data.id)
	_next()
