## Round iron-rimmed chip with a picture (a Heraldry charge) or a glyph, and a caption under it (enemy
## type and night modifiers).
@tool
class_name RoundChip
extends Control

@export var glyph: String = "":
	set(v):
		glyph = v
		queue_redraw()
## Heraldry charge drawn instead of the glyph (&"" = the glyph).
@export var charge: StringName = &"":
	set(v):
		charge = v
		queue_redraw()
@export var caption: String = "":
	set(v):
		caption = v
		queue_redraw()
@export var chip_color: Color = Color("8e2a22"):
	set(v):
		chip_color = v
		queue_redraw()
@export var radius: float = 28.0
@export var dark_caption: bool = false
## Smaller disc, and a two-word caption on two lines: for a crowded top bar (keep_left_of).
@export var compact: bool = false:
	set(v):
		if compact == v:
			return
		compact = v
		_fit()

const COMPACT_RADIUS: float = 20.0
const LINE_H: float = 19.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_fit()


func _r() -> float:
	return minf(radius, COMPACT_RADIUS) if compact else radius


## The caption's lines: one, or two (split at the middle space) when compact.
func caption_lines() -> PackedStringArray:
	if not compact or not caption.contains(" "):
		return PackedStringArray([caption])
	var best: int = -1
	var mid: float = caption.length() * 0.5
	for i: int in caption.length():
		if caption[i] == " " and (best < 0 or absf(i - mid) < absf(best - mid)):
			best = i
	return PackedStringArray([caption.substr(0, best), caption.substr(best + 1)])


func _fit() -> void:
	var tw: float = 0.0
	var lines: PackedStringArray = caption_lines()
	for l: String in lines:
		tw = maxf(tw, Period.XBOLD_FONT.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION).x)
	var r: float = _r()
	var cap_h: float = (12.0 + LINE_H * lines.size()) if caption != "" else 8.0
	custom_minimum_size = Vector2(maxf(r * 2.0 + 12.0, tw + 8.0), r * 2.0 + cap_h)
	queue_redraw()


## Keeps a row of chips left of x = limit.call() (global): when the row would reach past it (a hard
## night with three chips next to the unit sheet's seal), every chip in it goes compact.
static func keep_left_of(row: Container, limit: Callable) -> void:
	row.set_meta(&"chip_limit", limit)
	if row.has_meta(&"chip_fit_on"):
		_fit_row(row)
		return
	row.set_meta(&"chip_fit_on", true)
	row.sort_children.connect(func() -> void: _fit_row(row))
	row.item_rect_changed.connect(func() -> void: _fit_row(row))
	_fit_row(row)


static func _fit_row(row: Container) -> void:
	if not is_instance_valid(row) or not row.has_meta(&"chip_limit"):
		return
	var limit: Callable = row.get_meta(&"chip_limit")
	if not limit.is_valid():
		return
	var right: float = row.global_position.x + row.get_combined_minimum_size().x
	if right <= float(limit.call()):
		return
	for c: Node in row.get_children():
		var chip: RoundChip = c as RoundChip
		if chip != null:
			chip.compact = true
	if row is BoxContainer and row.global_position.x + row.get_combined_minimum_size().x > float(limit.call()):
		row.add_theme_constant_override("separation", 0)


func _draw() -> void:
	var rad: float = _r()
	var c := Vector2(size.x * 0.5, rad + 4.0)
	for i: int in 3:
		draw_circle(c + Vector2(0, 3), rad + 4.0 - i, Color(0, 0, 0, 0.15))
	draw_circle(c, rad + 2.5, Color("1a1214"))
	draw_circle(c, rad + 1.0, Color("c9b08a"))
	for i: int in 8:
		var t: float = float(i) / 8.0
		draw_circle(c + Vector2(-4, -5) * t, (rad - 2.0) * (1.0 - t * 0.8), chip_color.darkened(0.3).lerp(chip_color.lightened(0.2), t))
	if Heraldry.has(charge):
		Heraldry.draw(self, charge, c, rad * 0.58, Color("fbf3e0"))
	else:
		Period.text_centered(self, Period.XBOLD_FONT, int(rad * 0.95), glyph, c, Color("fbf3e0"), Color(0, 0, 0, 0.5))
	if caption != "":
		var col: Color = Period.INK if dark_caption else Period.CREAM
		var lines: PackedStringArray = caption_lines()
		for i: int in lines.size():
			Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION, lines[i], Vector2(c.x, c.y + rad + 14.0 + LINE_H * i), col, Color(0, 0, 0, 0.0) if dark_caption else Color(0, 0, 0, 0.85))
