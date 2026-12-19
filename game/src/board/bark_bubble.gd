## A short spoken line over a unit on the board (a fight bark, GDD section 8): a small parchment bubble with a
## tail pointing down at her head. It follows the unit, stays up for `life` seconds and fades out.
class_name BarkBubble
extends Node2D

const PAD := Vector2(14, 8)
const MAX_W: float = 340.0
const TAIL: float = 12.0
const FADE: float = 0.35

var text: String = ""
var target: BoardUnit
var life: float = 2.6
var _t: float = 0.0
var _lines: PackedStringArray = []
var _box: Vector2 = Vector2.ZERO
var _font: Font
var _fs: int = 20


func _ready() -> void:
	z_index = 50
	# The board stage is scaled to fit the screen; undo that so the text is always full UI size.
	var parent := get_parent() as Node2D
	if parent != null:
		var k: Vector2 = parent.get_global_transform().get_scale()
		if k.x > 0.01 and k.y > 0.01:
			scale = Vector2(1.0 / k.x, 1.0 / k.y)
	_font = Period.BOLD_FONT
	_fs = Period.size(Period.SMALL)
	_lines = _wrap(text)
	var w: float = 0.0
	for l: String in _lines:
		w = maxf(w, _font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x)
	_box = Vector2(w, _lines.size() * _font.get_height(_fs)) + PAD * 2.0
	_follow()


## Wraps into as few lines as fit MAX_W, with the lines about even (no lone word on the last line).
func _wrap(s: String) -> PackedStringArray:
	var out := PackedStringArray()
	var full: float = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x
	var n: int = maxi(1, ceili(full / MAX_W))
	var limit: float = minf(MAX_W, full / n + 40.0)
	var line := ""
	for word: String in s.split(" ", false):
		var t: String = word if line == "" else line + " " + word
		if line != "" and _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x > limit:
			out.append(line)
			line = word
		else:
			line = t
	if line != "":
		out.append(line)
	return out


func _follow() -> void:
	if target != null and is_instance_valid(target):
		position = target.position + Vector2(0, target.head_y() - 34.0 * target.depth)   # above her health bar


func _process(delta: float) -> void:
	_t += delta
	_follow()
	modulate.a = clampf((life - _t) / FADE, 0.0, 1.0)
	if _t >= life:
		queue_free()


func _draw() -> void:
	var r := Rect2(Vector2(-_box.x * 0.5, -_box.y - TAIL), _box)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Period.CREAM
	sb.border_color = Period.OAK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	draw_style_box(sb, r)
	var tail := PackedVector2Array([Vector2(-9, -TAIL - 1), Vector2(9, -TAIL - 1), Vector2(0, 0)])
	draw_colored_polygon(tail, Period.CREAM)
	draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), Period.OAK, 2.0, true)
	var y: float = r.position.y + PAD.y + _font.get_ascent(_fs)
	for l: String in _lines:
		var w: float = _font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x
		draw_string(_font, Vector2(-w * 0.5, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, Period.INK)
		y += _font.get_height(_fs)
