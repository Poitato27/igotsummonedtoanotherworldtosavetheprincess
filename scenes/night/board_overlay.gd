## 2D marks drawn over the 3D board: health and mana bars, star pips, the partner heart, the elite mark,
## shields, stuns, damage numbers, the hold ring and the tutorial pointer. Readable without model detail
## (GDD §9: star pips, cost ring, partner pip).
class_name BoardOverlay
extends Control

var board: Board3D
var hold_progress: float = 0.0
var label_px: int = 16
## Tutorial: a board hex or bench slot to point at ({zone, index}; empty = none).
var pointer: Dictionary = {}
var _t: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if board == null or board.camera == null:
		return
	var tags: Array[Dictionary] = board.fight_tags() if board.in_fight else board.prep_tags()
	for tag: Dictionary in tags:
		_draw_tag(tag)
	var bold: Font = UiTheme.font("bold")
	for f: Dictionary in board.floaters:
		var p: Vector3 = f["pos"]
		if not board.is_on_screen(p):
			continue
		var sp: Vector2 = board.to_screen(p)
		var col: Color = f["color"]
		col.a = clampf(float(f["t"]) * 2.5, 0.0, 1.0)
		var size: int = label_px + (6 if bool(f["big"]) else 2)
		var txt: String = f["text"]
		var w: float = bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string_outline(bold, sp - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, col.a))
		draw_string(bold, sp - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	if hold_progress > 0.0 and not board.in_fight:
		var c: Vector2 = board.cursor_screen()
		draw_arc(c, 30.0, -PI * 0.5, -PI * 0.5 + TAU * hold_progress, 40, Color(0, 0, 0, 0.6), 9.0, true)
		draw_arc(c, 30.0, -PI * 0.5, -PI * 0.5 + TAU * hold_progress, 40, UiTheme.FOCUS, 5.0, true)
	if not pointer.is_empty():
		var at: Vector3 = Board3D.hex_pos(int(pointer["index"])) if pointer["zone"] == "board" else Board3D.bench_pos(int(pointer["index"]))
		_draw_pointer(board.to_screen(at + Vector3(0, 0.2, 0)))


func _draw_tag(tag: Dictionary) -> void:
	var p: Vector3 = tag["pos"]
	if not board.is_on_screen(p):
		return
	var sp: Vector2 = board.to_screen(p) + Vector2(0, -6)
	var a: float = 0.55 if bool(tag["ghost"]) else 1.0
	var hp: float = tag["hp"]
	var enemy: bool = tag["enemy"]
	if hp >= 0.0:
		var w: float = 54.0
		var bar := Rect2(sp + Vector2(-w * 0.5, 0), Vector2(w, 8))
		draw_rect(bar.grow(1.5), Color(0, 0, 0, 0.85))
		draw_rect(Rect2(bar.position, Vector2(w * hp, 8)), Color(0.9, 0.28, 0.22) if enemy else Color(0.36, 0.86, 0.36))
		if bool(tag["shield"]):
			draw_rect(bar.grow(2.5), Color(0.65, 0.85, 1.0), false, 2.0)
		var mana: float = tag["mana"]
		if mana >= 0.0:
			draw_rect(Rect2(bar.position + Vector2(0, 10), Vector2(w, 4)).grow(1), Color(0, 0, 0, 0.85))
			draw_rect(Rect2(bar.position + Vector2(0, 10), Vector2(w * mana, 4)), Color(0.4, 0.65, 1.0))
	# Star pips above the bar
	var stars: int = tag["star"]
	var star_tex: Texture2D = UiTheme.icon("star")
	if star_tex != null and stars > 1:
		for s: int in stars:
			var at := Vector2(sp.x - float(stars) * 8.0 + float(s) * 16.0, sp.y - 18.0)
			draw_texture_rect(star_tex, Rect2(at, Vector2(16, 16)), false, Color(1, 1, 1, a))
	var mark: Texture2D = null
	if bool(tag["partner"]):
		mark = UiTheme.icon("partner")
	elif bool(tag["elite"]):
		mark = UiTheme.icon("elite")
	if mark != null:
		draw_texture_rect(mark, Rect2(sp + Vector2(30, -14), Vector2(22, 22)), false, Color(1, 1, 1, a))
	if bool(tag["stun"]):
		for k: int in 3:
			var ang: float = _t * 4.0 + float(k) * TAU / 3.0
			draw_texture_rect(star_tex, Rect2(sp + Vector2(cos(ang) * 18.0 - 6.0, -30.0 + sin(ang) * 5.0), Vector2(12, 12)), false)


func _draw_pointer(at: Vector2) -> void:
	var bounce: float = sin(_t * 5.0) * 8.0
	var tip := at + Vector2(0, -60 + bounce)
	var pts := PackedVector2Array([tip + Vector2(0, 26), tip + Vector2(-18, 0), tip + Vector2(-7, 0), tip + Vector2(-7, -26),
		tip + Vector2(7, -26), tip + Vector2(7, 0), tip + Vector2(18, 0)])
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_colored_polygon(pts, UiTheme.FOCUS)
	draw_polyline(outline, UiTheme.INK, 3.0, true)
