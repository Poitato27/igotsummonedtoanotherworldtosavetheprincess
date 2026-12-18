## A floating number over the board (damage white/orange, heals green). Crisp: dark outline, no glow.
class_name FloatText
extends Node2D

var text: String = ""
var color: Color = Color.WHITE
var size: int = 30
var life: float = 0.9
var rise: float = 46.0
var _t: float = 0.0
var _start: Vector2

static var _font: FontVariation


const NUMBER_FONT: String = "res://art/ui/fonts/AlegreyaSans-ExtraBold.ttf"
const NAME_FONT: String = "res://art/ui/fonts/AlegreyaSans-Bold.ttf"
static var _name_font: Font


## Numbers: the UI kit's extra bold font (falls back to the engine font, made bold).
static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		if ResourceLoader.exists(NUMBER_FONT):
			_font.base_font = load(NUMBER_FONT)
		else:
			_font.base_font = ThemeDB.fallback_font
			_font.variation_embolden = 0.9
	return _font


static func name_font() -> Font:
	if _name_font == null:
		_name_font = load(NAME_FONT) if ResourceLoader.exists(NAME_FONT) else ThemeDB.fallback_font
	return _name_font


func _ready() -> void:
	_start = position


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	var k: float = _t / life
	position = _start + Vector2(0, -rise * (1.0 - pow(1.0 - k, 2.0)))
	modulate.a = 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
	var pop: float = 1.0 + 0.35 * maxf(0.0, 1.0 - _t * 8.0)
	scale = Vector2(pop, pop)
	queue_redraw()


func _draw() -> void:
	var f: Font = font()
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(-tw * 0.5, 0)
	draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0.09, 0.05, 0.03))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## A short ring burst (cast flash).
class Burst extends Node2D:
	var color: Color = Color.WHITE
	var radius: float = 60.0
	var life: float = 0.4
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(_t / life, 0.0, 1.0)
		var c := Color(color, 1.0 - k)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, radius * (0.4 + k), 0.0, TAU, 40, c, 6.0 * (1.0 - k) + 1.0, true)
		draw_circle(Vector2.ZERO, radius * 0.5 * (1.0 - k), Color(color, 0.35 * (1.0 - k)))
