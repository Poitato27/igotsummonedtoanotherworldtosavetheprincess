## A framed panel: material inside, dark oak rim, soft shadow, optional cloth ribbon title over the top
## edge. It is a MarginContainer, so put the content in it as a child.
@tool
class_name PeriodPanel
extends MarginContainer

enum Shape { ROUNDED, ARCH, CARD, SQUARE }

@export var shape: Shape = Shape.ROUNDED:
	set(v):
		shape = v
		_relayout()
@export var material_kind: Period.Mat = Period.Mat.PARCH:
	set(v):
		material_kind = v
		queue_redraw()
@export var title: String = "":
	set(v):
		title = v
		_relayout()
@export var ribbon_blue: bool = false:
	set(v):
		ribbon_blue = v
		queue_redraw()
@export var radius: float = 22.0
@export var arch_height: float = 90.0
@export var pad: Vector4 = Vector4(26, 22, 26, 22):   # left, top, right, bottom
	set(v):
		pad = v
		_relayout()
@export var rim: bool = true
@export var drop_shadow: bool = true
@export var title_size: int = 34


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_relayout()
	resized.connect(queue_redraw)


func _relayout() -> void:
	var top: float = pad.y
	if shape == Shape.ARCH:
		top += arch_height * 0.55
	if title != "":
		top += title_size * 0.9
	add_theme_constant_override("margin_left", int(pad.x))
	add_theme_constant_override("margin_top", int(top))
	add_theme_constant_override("margin_right", int(pad.z))
	add_theme_constant_override("margin_bottom", int(pad.w))
	queue_redraw()


func body_poly() -> PackedVector2Array:
	var r := Rect2(Vector2.ZERO, size)
	match shape:
		Shape.ARCH:
			var a := Vector2(minf(size.x * 0.3, 260.0), arch_height)
			var b := Vector2(radius, radius)
			return Period.rounded_poly(r, a, a, b, b, 18)
		Shape.CARD:
			var a := Vector2(size.x * 0.5, minf(size.x * 0.45, size.y * 0.4))
			var b := Vector2(radius, radius)
			return Period.rounded_poly(r, a, a, b, b, 20)
		Shape.SQUARE:
			return Period.round_rect(r, 4.0)
	return Period.round_rect(r, radius)


func _draw() -> void:
	if size.x < 4 or size.y < 4:
		return
	var pts: PackedVector2Array = body_poly()
	if drop_shadow:
		Period.shadow(self, pts, Vector2(0, 10), 16.0, 0.7)
	if rim:
		Period.fill(self, Period.grow(pts, 5.0), Period.Mat.WOOD, 1.0, Color(0.55, 0.42, 0.34))
	Period.fill(self, pts, material_kind)
	if material_kind == Period.Mat.PARCH:
		Period.inner_shade(self, pts, Color("7a4a1e"), minf(26.0, minf(size.x, size.y) * 0.12))
	else:
		Period.inner_shade(self, pts, Color(0, 0, 0, 0.8), minf(18.0, minf(size.x, size.y) * 0.12))
	if rim:
		Period.outline(self, Period.grow(pts, 5.5), Period.OAK_DARK, 2.0)
		Period.outline(self, pts, Color(0.1, 0.06, 0.03, 0.9), 1.5)
	if title != "":
		var w: float = Period.TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x + 110.0
		var cy: float = 6.0 if shape != Shape.ARCH else 0.0
		Ribbon.paint(self, Vector2(size.x * 0.5, cy), w, title_size * 1.7, title, title_size, ribbon_blue)
