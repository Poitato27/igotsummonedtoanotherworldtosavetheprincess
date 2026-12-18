## A floating number over the board (damage white/orange, heals green). Crisp: dark outline, no glow.
class_name FloatText
extends Node2D

var text: String = ""
var color: Color = Color.WHITE
var size: int = 30
## Seconds it stays up (fades over the last 40%). bump() keeps it up longer.
var life: float = 0.9
var rise: float = 46.0
## What it shows, for merging fast hits on one unit: &"damage", &"heal", &"blocked".
var kind: StringName = &""
var value: int = 0
## Hits merged into it so far (each one pops it a little bigger).
var hits: int = 1
## Time.get_ticks_msec() / 1000 of the last hit merged in.
var last_hit_at: float = 0.0
var _t: float = 0.0
var _pop_t: float = 0.0
var _rise_time: float = 0.9
var _fade: float = 0.36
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


## Biggest scale it reaches (the pop of a number with many merged hits).
const MAX_SCALE: float = 1.4


func _ready() -> void:
	_start = position
	_rise_time = life
	_fade = life * 0.4
	_apply()


## Merges another hit in: new text, a little bigger, and up a bit longer.
func bump(new_text: String, now: float) -> void:
	text = new_text
	hits += 1
	last_hit_at = now
	_pop_t = 0.0
	life = maxf(life, _t + _rise_time * 0.75)
	queue_redraw()


## Moves the start point (the spot it rises from), keeping how far it has risen.
func set_start(p: Vector2) -> void:
	_start = p
	_apply()


func _process(delta: float) -> void:
	_t += delta
	_pop_t += delta
	if _t >= life:
		queue_free()
		return
	_apply()
	queue_redraw()


func _apply() -> void:
	var k: float = minf(_t / maxf(_rise_time, 0.01), 1.0)
	position = _start + Vector2(0, -rise * (1.0 - pow(1.0 - k, 2.0)))
	modulate.a = clampf((life - _t) / maxf(_fade, 0.01), 0.0, 1.0)
	var base: float = minf(1.0 + 0.07 * (hits - 1), MAX_SCALE - 0.2)
	var pop: float = base + 0.2 * maxf(0.0, 1.0 - _pop_t * 8.0)
	scale = Vector2(pop, pop)


## Height of the text at its biggest, in this node's parent space.
func max_height() -> float:
	return float(size) * 0.78 * MAX_SCALE


## The box the text fills at its biggest (pop included), in the parent's space, at its start point.
func start_rect() -> Rect2:
	var w: float = font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * MAX_SCALE
	var h: float = max_height()
	return Rect2(_start.x - w * 0.5, _start.y - h, w, h)


## The same box where the text is now (it rises), in the parent's space.
func rect_now() -> Rect2:
	var r: Rect2 = start_rect()
	r.position += position - _start
	return r


## The box a number of this text would fill at its biggest, with its feet at p.
func rect_at(p: Vector2) -> Rect2:
	var w: float = font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * MAX_SCALE
	var h: float = max_height()
	return Rect2(p.x - w * 0.5, p.y - h, w, h)


func _draw() -> void:
	var f: Font = font()
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(-tw * 0.5, 0)
	var outline: int = maxi(8, int(size * 0.34))
	draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.05, 0.03, 0.02))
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
