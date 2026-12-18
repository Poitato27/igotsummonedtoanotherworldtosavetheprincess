## Stand-in talk background (GDD §9a: 4 shared painted talk backgrounds with her house-color light).
## Until the PC paints them, this draws two of the 4 as flat Heraldry shapes: the wall walk at dawn
## (Heart 1 and step chats) and her quarters at night (Hearts 2-5). Never the blurred hub.
## Fills its whole rect; the shapes scale with it, so it covers 16:10, 16:9 and 4k.
class_name TalkBackdrop
extends Control

enum Place { WALL_WALK, QUARTERS }

var place: int = Place.WALL_WALK
## Her house color: the light behind her and the banner in her quarters.
var house: Color = UiTheme.BLUE
## The wall walk after dark (the scene text says night): moon and a torch instead of the dawn sun.
var night: bool = false


func setup(p: int, house_color: Color, at_night: bool = false) -> void:
	place = p
	house = house_color
	night = at_night
	queue_redraw()


## Which background a chat uses: Heart 1 and step chats on the wall walk, later hearts in her quarters.
static func place_for(chat_title: String) -> int:
	if chat_title.begins_with("Heart ") and chat_title != "Heart 1":
		return Place.QUARTERS
	return Place.WALL_WALK


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return
	if place == Place.QUARTERS:
		_draw_quarters(w, h)
	else:
		_draw_wall_walk(w, h)
	# Her house-color light behind her (right side), soft and low.
	_glow(Vector2(w * 0.77, h * 0.45), h * 0.62, Color(house, 0.25))


func _draw_wall_walk(w: float, h: float) -> void:
	var horizon: float = h * 0.66
	if night:
		_vgrad(Rect2(0, 0, w, horizon), Color("0c1024"), Color("2b2d4d"))
		_glow(Vector2(w * 0.36, h * 0.18), h * 0.3, Color(0.7, 0.78, 1.0, 0.18))
		draw_circle(Vector2(w * 0.36, h * 0.18), h * 0.04, Color("dfe6f2"))
		for i: int in 40:
			var sx: float = fposmod(float(i) * 0.6180339 * w * 1.7, w)
			var sy: float = fposmod(float(i * i) * 0.37 * h, horizon * 0.8)
			draw_circle(Vector2(sx, sy), 1.6, Color(0.94, 0.9, 0.83, 0.55))
	else:
		_vgrad(Rect2(0, 0, w, horizon * 0.55), Color("1f2e5a"), Color("6b5a7e"))
		_vgrad(Rect2(0, horizon * 0.55, w, horizon * 0.45), Color("6b5a7e"), Color("e9b47a"))
		# The sun just up, behind the far hills.
		_glow(Vector2(w * 0.3, horizon), h * 0.35, Color(1.0, 0.85, 0.55, 0.3))
		draw_circle(Vector2(w * 0.3, horizon - h * 0.02), h * 0.045, Color("f6dba0"))
	# Far hills and near hills (flat bands, Heraldry: no fine detail).
	var far := PackedVector2Array([Vector2(0, horizon - h * 0.03)])
	for i: int in 9:
		var x: float = w * float(i) / 8.0
		far.append(Vector2(x, horizon - h * (0.02 + 0.03 * absf(sin(float(i) * 1.7)))))
	far.append(Vector2(w, horizon + 4))
	far.append(Vector2(0, horizon + 4))
	draw_colored_polygon(far, Color("232338") if night else Color("4b4566"))
	draw_rect(Rect2(0, horizon, w, h - horizon), Color("171a26") if night else Color("2e3a4a"))
	# The parapet: a stone band with merlons along the bottom.
	var top: float = h * 0.74
	var merlon_w: float = h * 0.11
	var gap: float = h * 0.07
	var x0: float = -merlon_w * 0.3
	while x0 < w:
		draw_rect(Rect2(x0, top - h * 0.08, merlon_w, h * 0.08 + 2), Color("5a5560"))
		draw_rect(Rect2(x0, top - h * 0.08, merlon_w, h * 0.012), Color("77707a"))
		x0 += merlon_w + gap
	draw_rect(Rect2(0, top, w, h - top), Color("4a4550"))
	draw_rect(Rect2(0, top, w, h * 0.012), Color("6a636e"))
	if night:
		# One torch on the wall, warm light, and the stone dimmed around it.
		draw_rect(Rect2(0, top - h * 0.08, w, h - top + h * 0.08), Color(0.03, 0.03, 0.08, 0.45))
		var t := Vector2(w * 0.53, top - h * 0.13)
		_glow(t, h * 0.32, Color(1.0, 0.62, 0.3, 0.3))
		draw_rect(Rect2(t.x - 4, t.y, 8, h * 0.1), Color("4a3a34"))
		draw_circle(t, 9, Color("f6c56a"))
	# Stone courses (sable lines at low alpha).
	var row: float = top + h * 0.06
	var k: int = 0
	while row < h:
		draw_line(Vector2(0, row), Vector2(w, row), Color(0.09, 0.08, 0.1, 0.45), 2.0)
		var bx: float = (h * 0.09) * float(k % 2)
		while bx < w:
			draw_line(Vector2(bx, row - h * 0.06), Vector2(bx, row), Color(0.09, 0.08, 0.1, 0.35), 2.0)
			bx += h * 0.18
		row += h * 0.06
		k += 1


func _draw_quarters(w: float, h: float) -> void:
	_vgrad(Rect2(0, 0, w, h), Color("2a2128"), Color("15111a"))
	# A tall arched window, moonlight.
	var win := Rect2(w * 0.08, h * 0.1, h * 0.26, h * 0.46)
	_glow(win.get_center(), h * 0.4, Color(0.55, 0.65, 0.9, 0.18))
	draw_rect(win, Color("33476e"))
	draw_circle(Vector2(win.get_center().x, win.position.y), win.size.x * 0.5, Color("33476e"))
	draw_circle(Vector2(win.position.x + win.size.x * 0.7, win.position.y + win.size.y * 0.2), h * 0.03, Color("dfe6f2"))
	draw_rect(Rect2(win.get_center().x - 3, win.position.y - win.size.x * 0.5, 6, win.size.y + win.size.x * 0.5), Color("17141b"))
	draw_rect(Rect2(win.position.x, win.position.y + win.size.y * 0.45, win.size.x, 6), Color("17141b"))
	draw_rect(Rect2(win.position.x - 8, win.end.y, win.size.x + 16, 12), Color("4a3a34"))
	# Her banner on the wall in her house color, a swallow-tail, on a rod.
	var bx: float = w * 0.6
	var bw: float = h * 0.16
	var bt: float = h * 0.08
	var bb: float = h * 0.55
	draw_rect(Rect2(bx - 12, bt - 6, bw + 24, 8), Color("6a5a40"))
	var cloth := PackedVector2Array([Vector2(bx, bt), Vector2(bx + bw, bt), Vector2(bx + bw, bb),
		Vector2(bx + bw * 0.5, bb - bw * 0.35), Vector2(bx, bb)])
	draw_colored_polygon(cloth, house.darkened(0.35))
	draw_polyline(cloth + PackedVector2Array([cloth[0]]), Color(0.94, 0.9, 0.83, 0.35), 3.0)
	# A candle on the sill, warm light.
	var c := Vector2(w * 0.5, h * 0.72)
	_glow(c, h * 0.3, Color(1.0, 0.7, 0.35, 0.25))
	draw_rect(Rect2(c.x - 7, c.y, 14, h * 0.07), Color("efe7d4"))
	draw_circle(Vector2(c.x, c.y - 8), 7, Color("f6c56a"))
	# The floor and a table edge.
	draw_rect(Rect2(0, h * 0.79, w, h * 0.21), Color("2b201c"))
	draw_rect(Rect2(0, h * 0.79, w, h * 0.012), Color("4a3a34"))


func _vgrad(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## A soft round light: a fan whose centre has col and whose rim fades to clear (no banded rings).
func _glow(at: Vector2, radius: float, col: Color) -> void:
	var clear := Color(col, 0.0)
	var cols := PackedColorArray([col, clear, clear])
	var prev: Vector2 = at + Vector2(radius, 0.0)
	for i: int in range(1, 49):
		var a: float = TAU * float(i) / 48.0
		var next: Vector2 = at + Vector2(cos(a), sin(a)) * radius
		draw_polygon(PackedVector2Array([at, prev, next]), cols)
		prev = next
