## Brings a companion or unit portrait to life: blinks, breathes, switches expression and moves the mouth while
## a voice line plays. All frames come from tools/art/edit.py <portrait> expressions (same picture, one change),
## so swapping the whole frame looks like a facial animation. Presentation only (GDD §8): uses its own RNG.
##
## Wiring (editor): add a PortraitAnimator (a TextureRect) to the bark box or scene view. Set `expressions`
## to {"neutral": tex, "smile": tex, ...}, `eyes_closed` and `mouth_open` to the two helper frames made from the
## neutral portrait, and `voice_player` to an AudioStreamPlayer on the "Voice" bus. Then:
##   portrait.set_expression("smile")
##   portrait.speak(vo, VoLibrary.line_id("KNIGHT_COMMANDER", "heart_1"))
class_name PortraitAnimator
extends TextureRect

signal line_finished(id: String)

@export var expressions: Dictionary[String, Texture2D] = {}
@export var eyes_closed: Texture2D
@export var mouth_open: Texture2D
@export var voice_player: AudioStreamPlayer
@export var start_expression: String = "neutral"
@export_group("Motion")
@export var blink_interval: Vector2 = Vector2(2.5, 6.0)   # seconds between blinks, random in this range
@export var blink_length: float = 0.12
@export var breathe_amount: float = 0.006                  # fraction of height; 0 = off
@export var breathe_period: float = 4.2

var _rng := RandomNumberGenerator.new()
var _expression: String = ""
var _blink_left: float = 0.0
var _blinking: float = 0.0
var _mouth: PackedByteArray = PackedByteArray()
var _mouth_fps: float = 20.0
var _speaking_id: String = ""
var _t: float = 0.0
var _reduced_motion: bool = false


func _ready() -> void:
	_rng.randomize()
	_blink_left = _rng.randf_range(blink_interval.x, blink_interval.y)
	pivot_offset = Vector2(size.x * 0.5, size.y)
	set_expression(start_expression)
	if voice_player != null:
		voice_player.finished.connect(_on_voice_finished)


func set_expression(key: String) -> void:
	if not expressions.has(key):
		push_warning("PortraitAnimator: no expression '%s'" % key)
		return
	_expression = key
	_refresh()


## Plays a voice line and moves the mouth with it. Returns false when the line has no audio yet
## (show the text-only bark then).
func speak(vo: VoLibrary, id: String) -> bool:
	var s: AudioStream = vo.stream(id)
	if s == null or voice_player == null:
		return false
	_mouth = vo.mouth_track(id)
	_mouth_fps = vo.mouth_fps(id)
	_speaking_id = id
	voice_player.stream = s
	voice_player.play()
	return true


func stop_speaking() -> void:
	if voice_player != null:
		voice_player.stop()
	_end_line()


## Settings > Accessibility > Reduced motion: no breathing (blinks and lip flap stay; they are small and slow).
func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	scale = Vector2.ONE


func _process(delta: float) -> void:
	_t += delta
	if _blinking > 0.0:
		_blinking -= delta
		if _blinking <= 0.0:
			_blink_left = _rng.randf_range(blink_interval.x, blink_interval.y)
	else:
		_blink_left -= delta
		if _blink_left <= 0.0 and eyes_closed != null and _expression == "neutral":
			_blinking = blink_length
	if not _reduced_motion and breathe_amount > 0.0:
		var b: float = 1.0 + breathe_amount * sin(TAU * _t / breathe_period)
		scale = Vector2(1.0, b)
	_refresh()


func _refresh() -> void:
	var tex: Texture2D = expressions.get(_expression, null)
	if _speaking_id != "" and mouth_open != null and _expression == "neutral" and voice_player != null and voice_player.playing:
		var i: int = int(voice_player.get_playback_position() * _mouth_fps)
		if i >= 0 and i < _mouth.size() and _mouth[i] == 1:
			tex = mouth_open
	elif _blinking > 0.0:
		tex = eyes_closed
	if tex != null and texture != tex:
		texture = tex


func _on_voice_finished() -> void:
	_end_line()


func _end_line() -> void:
	var id: String = _speaking_id
	_speaking_id = ""
	_mouth = PackedByteArray()
	_refresh()
	if id != "":
		line_finished.emit(id)
