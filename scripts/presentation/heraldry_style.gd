## Heraldry shapes as StyleBoxes (docs/look/ui-style.md, GDD §9a): a banner that hangs from a rod with a
## swallow-tail, a pennant (buttons, replies, menu rows) with a notched right end, and a red wax seal for the
## one main action on a screen. Flat heraldic colors, square corners, a hard sable shadow, no glow.
## Focus is the same everywhere: a 3 px gold stitch inside a 2 px sable keyline (never a gold fill).
class_name HeraldryStyle
extends StyleBox

enum Shape { BANNER, PENNANT, SEAL, SHEET }

var shape: Shape = Shape.PENNANT
var field: Color = UiTheme.PARCH
var edge: Color = UiTheme.INK
## Draw the gold focus stitch.
var focused: bool = false
## Banner: hang from a rod (false = no rod, for banners inside other panels).
var rod: bool = true

const ROD_H: float = 10.0
const TAIL: float = 22.0
const NOTCH: float = 12.0
const SHADOW: Vector2 = Vector2(5, 5)


static func banner(color: Color, with_rod: bool = true) -> HeraldryStyle:
	var s := HeraldryStyle.new()
	s.shape = Shape.BANNER
	s.field = color
	s.edge = UiTheme.PARCH
	s.rod = with_rod
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = (ROD_H if with_rod else 0.0) + 20.0
	s.content_margin_bottom = TAIL + 16.0
	return s


static func pennant(color: Color = UiTheme.PARCH, is_focused: bool = false, pad: float = 8.0) -> HeraldryStyle:
	var s := HeraldryStyle.new()
	s.shape = Shape.PENNANT
	s.field = color
	s.edge = UiTheme.INK
	s.focused = is_focused
	s.content_margin_left = pad + 4.0
	s.content_margin_right = pad + NOTCH
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


## A plain sheet (hub rows, text panels) in any field color, with the same focus stitch.
static func sheet(color: Color, is_focused: bool = false, pad: float = 8.0, keyline: Color = UiTheme.GOLD_DIM) -> HeraldryStyle:
	var s := HeraldryStyle.new()
	s.shape = Shape.SHEET
	s.field = color
	s.edge = keyline
	s.focused = is_focused
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


static func seal(is_focused: bool = false) -> HeraldryStyle:
	var s := HeraldryStyle.new()
	s.shape = Shape.SEAL
	s.field = UiTheme.RED
	s.edge = Color("6e1419")
	s.focused = is_focused
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _outline(r: Rect2) -> PackedVector2Array:
	match shape:
		Shape.BANNER:
			var top: float = r.position.y + (ROD_H * 0.5 if rod else 0.0)
			var bottom: float = r.end.y
			return PackedVector2Array([Vector2(r.position.x, top), Vector2(r.end.x, top), Vector2(r.end.x, bottom),
				Vector2(r.position.x + r.size.x * 0.5, bottom - TAIL), Vector2(r.position.x, bottom)])
		Shape.PENNANT:
			var n: float = minf(NOTCH, r.size.y * 0.45)
			return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - n, r.position.y + r.size.y * 0.5),
				Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
		Shape.SHEET:
			return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		_:
			# Seal: a rect with cut corners (a pressed wax plate).
			var c: float = minf(10.0, r.size.y * 0.3)
			return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
				Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
				Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)])


func _shrink(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p
	c /= float(pts.size())
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		var d: Vector2 = c - p
		out.append(p + Vector2(signf(d.x), signf(d.y)) * by)
	return out


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	out.append(pts[0])
	return out


func _draw(ci: RID, rect: Rect2) -> void:
	var pts: PackedVector2Array = _outline(rect)
	var shadow := PackedVector2Array()
	for p: Vector2 in pts:
		shadow.append(p + SHADOW)
	RenderingServer.canvas_item_add_polygon(ci, shadow, PackedColorArray([Color(0.03, 0.02, 0.04, 0.85)]))
	if shape == Shape.BANNER and rod:
		# The rod: a dark wooden pole a little wider than the banner, with linen finials.
		var rr := Rect2(rect.position + Vector2(-14, 0), Vector2(rect.size.x + 28, ROD_H))
		RenderingServer.canvas_item_add_rect(ci, Rect2(rr.position + Vector2(3, 3), rr.size), Color(0.03, 0.02, 0.04, 0.7))
		RenderingServer.canvas_item_add_rect(ci, rr, Color("3b2b22"))
		RenderingServer.canvas_item_add_circle(ci, rr.position + Vector2(0, ROD_H * 0.5), 7.0, UiTheme.PARCH)
		RenderingServer.canvas_item_add_circle(ci, Vector2(rr.end.x, rr.position.y + ROD_H * 0.5), 7.0, UiTheme.PARCH)
	RenderingServer.canvas_item_add_polygon(ci, pts, PackedColorArray([field]))
	if shape == Shape.BANNER:
		# Fine cloth weave: faint vertical threads (one pattern only).
		var x: float = rect.position.x + 4.0
		var top: float = rect.position.y + (ROD_H if rod else 0.0)
		while x < rect.end.x - 2.0:
			var t: float = absf(x - (rect.position.x + rect.size.x * 0.5)) / (rect.size.x * 0.5)
			RenderingServer.canvas_item_add_line(ci, Vector2(x, top), Vector2(x, rect.end.y - TAIL * (1.0 - t) - 2.0), Color(0, 0, 0, 0.07), 1.0)
			x += 5.0
		var trim: PackedVector2Array = _shrink(pts, 7.0)
		RenderingServer.canvas_item_add_polyline(ci, _closed(trim), PackedColorArray([Color(edge.r, edge.g, edge.b, 0.55)]), 2.0)
	else:
		RenderingServer.canvas_item_add_polyline(ci, _closed(pts), PackedColorArray([edge]), 2.0)
		if shape == Shape.SEAL:
			RenderingServer.canvas_item_add_polyline(ci, _closed(_shrink(pts, 4.0)), PackedColorArray([Color(UiTheme.PARCH.r, UiTheme.PARCH.g, UiTheme.PARCH.b, 0.45)]), 1.5)
	if focused:
		# The focus stitch: 2 px sable keyline, then dashed 3 px gold inside it.
		var outer: PackedVector2Array = _closed(_shrink(pts, -3.0))
		RenderingServer.canvas_item_add_polyline(ci, outer, PackedColorArray([UiTheme.INK]), 5.0)
		for k: int in outer.size() - 1:
			var a: Vector2 = outer[k]
			var b: Vector2 = outer[k + 1]
			var length: float = a.distance_to(b)
			var d: float = 0.0
			while d < length:
				var e: float = minf(d + 7.0, length)
				RenderingServer.canvas_item_add_line(ci, a.lerp(b, d / length), a.lerp(b, e / length), UiTheme.FOCUS, 3.0)
				d += 11.0
