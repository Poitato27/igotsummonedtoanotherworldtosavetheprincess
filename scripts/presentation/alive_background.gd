## A painted background that changes with the time of day and moves a little (banners, torches, water).
## Presentation only: nothing here touches the combat sim, so seeds and replays are unaffected (GDD §8, §10).
##
## Wiring (editor): add an AliveBackground node (it is a TextureRect), set `times` to the backgrounds made by
## tools/art/edit.py <background> time_of_day (e.g. {"dawn": tex, "day": tex, "dusk": tex, "night": tex}),
## set `motion_mask` to the hand-painted mask (docs/pipelines/ambience.md) and `start_time` to the first key.
## Call set_time_of_day("night", 2.0) when the day phase ends. Call set_reduced_motion(true) from Settings.
class_name AliveBackground
extends TextureRect

const SHADER: Shader = preload("res://art/shaders/alive_background.gdshader")
const NIGHT_KEYS: PackedStringArray = ["night", "siege_night", "dusk"]

@export var times: Dictionary[String, Texture2D] = {}
@export var motion_mask: Texture2D
@export var start_time: String = "day"
@export_range(0.0, 1.0) var motion_amount: float = 1.0

var _material: ShaderMaterial
var _current: String = ""
var _tween: Tween
var _reduced_motion: bool = false


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_ensure_material()
	if _current == "" and times.has(start_time):
		_show_now(start_time)


## Crossfades to another time of day over `seconds` (0 = cut). Unknown keys are ignored with a warning.
func set_time_of_day(key: String, seconds: float = 2.0) -> void:
	_ensure_material()
	if not times.has(key):
		push_warning("AliveBackground: no texture for time '%s'" % key)
		return
	if key == _current:
		return
	if _current == "" or seconds <= 0.0 or not is_inside_tree():
		_show_now(key)
		return
	if _tween != null and _tween.is_running():
		_tween.kill()
		_material.set_shader_parameter("from_tex", _material.get_shader_parameter("to_tex"))
	else:
		_material.set_shader_parameter("from_tex", times[_current])
	_material.set_shader_parameter("to_tex", times[key])
	_material.set_shader_parameter("blend", 0.0)
	var night_to: float = 1.0 if key in NIGHT_KEYS else 0.0
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_set_blend, 0.0, 1.0, seconds)
	_tween.tween_method(_set_night, float(_material.get_shader_parameter("night")), night_to, seconds)
	_current = key
	texture = times[key]   # keeps the TextureRect's size and aspect logic correct


func current_time_of_day() -> String:
	return _current


## Settings > Accessibility > Reduced motion (GDD §10): no sway, flicker or shimmer.
func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	_apply_motion()


func _ensure_material() -> void:
	if _material != null:
		return
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("time_offset", randf() * 100.0)
	if motion_mask != null:
		_material.set_shader_parameter("mask_tex", motion_mask)
	material = _material
	_apply_motion()


func _show_now(key: String) -> void:
	_current = key
	texture = times[key]
	_material.set_shader_parameter("from_tex", times[key])
	_material.set_shader_parameter("to_tex", times[key])
	_material.set_shader_parameter("blend", 0.0)
	_material.set_shader_parameter("night", 1.0 if key in NIGHT_KEYS else 0.0)


func _apply_motion() -> void:
	if _material != null:
		_material.set_shader_parameter("motion", 0.0 if _reduced_motion else motion_amount)


func _set_blend(v: float) -> void:
	_material.set_shader_parameter("blend", v)


func _set_night(v: float) -> void:
	_material.set_shader_parameter("night", v)
