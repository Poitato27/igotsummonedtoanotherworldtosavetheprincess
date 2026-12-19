## Oak plate with the castle's health (top bar of the day and night screens). The night screen
## adds gold and a short line next to it.
@tool
class_name CastlePlate
extends Control

@export var health: int = 60:
	set(v):
		if v < health and _armed:
			_hit(health, v)
		health = v
		queue_redraw()
@export var health_max: int = 60:
	set(v):
		health_max = v
		queue_redraw()
@export var gold: int = -1:   # -1 = no gold section
	set(v):
		gold = v
		_resize()
@export var gold_line: String = "":
	set(v):
		gold_line = v
		_resize()
## Under the gold line: what a loss costs ("If you lose: up to 6 castle damage"). Empty: one line only.
@export var stake_line: String = "":
	set(v):
		stake_line = v
		_resize()


## After a hit: where the pale "lost" bar still reaches (as a fraction), and the red flash on the number.
var _lag: float = -1.0
var _flash: float = 0.0
## Hits only play once the plate has been on screen a moment (not while a screen sets its first values).
var _armed: bool = false


func _hit(old: int, new: int) -> void:
	if not UiFx.on():
		return
	var mx: float = maxf(1.0, health_max)
	_lag = float(old) / mx
	var tw: Tween = create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float) -> void:
		_lag = v
		queue_redraw(), float(old) / mx, float(new) / mx, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _lag = -1.0)
	var fl: Tween = create_tween()
	fl.tween_method(func(v: float) -> void:
		_flash = v
		queue_redraw(), 1.0, 0.0, 0.8)
	UiFx.shake(self, 6.0, 0.38)


func _ready() -> void:
	get_tree().create_timer(0.6).timeout.connect(func() -> void: _armed = true)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resize()


func _resize() -> void:
	var w: float = 250.0
	if gold >= 0:
		var tw: float = Period.BOLD_FONT.get_string_size(gold_line, HORIZONTAL_ALIGNMENT_LEFT, -1, _line_size()).x
		if stake_line != "":
			tw = maxf(tw, Period.BOLD_FONT.get_string_size(stake_line, HORIZONTAL_ALIGNMENT_LEFT, -1, _line_size()).x)
		w += 90.0 + tw + 20.0
	custom_minimum_size = Vector2(w, 64)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	var pts := Period.round_rect(r, r.size.y * 0.5)
	Period.shadow(self, pts, Vector2(0, 5), 8.0, 0.7)
	Period.fill(self, pts, Period.Mat.WOOD, 1.0, Color(0.6, 0.48, 0.4))
	Period.inner_shade(self, pts, Color(0, 0, 0, 0.9), 10.0)
	Period.outline(self, pts, Period.OAK_DARK, 2.5)
	# iron knob with a tower
	var kc := Vector2(r.position.x + r.size.y * 0.5, r.get_center().y)
	draw_circle(kc, 22, Color("120a05"))
	Period.fill(self, Period.circle_poly(kc, 20, 32), Period.Mat.METAL, 0.5)
	_tower(kc)
	var x: float = kc.x + 32.0
	var hs: String = str(health)
	draw_string(Period.XBOLD_FONT, Vector2(x, kc.y + 2), hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE.lerp(Color("ff7a5a"), _flash))
	var hw: float = Period.XBOLD_FONT.get_string_size(hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_string(Period.BODY_FONT, Vector2(x + hw + 4, kc.y + 1), "/ %d castle" % health_max, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Color("cdb894"))
	var bar := Rect2(x, kc.y + 9, 150, 9)
	draw_rect(bar.grow(2), Color("120a05"))
	draw_rect(bar, Color("1a0d08"))
	if _lag > 0.0:   # the health just lost, pale, sinking down after the red bar
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(_lag, 0.0, 1.0), bar.size.y)), Color(1, 0.88, 0.72))
	Living.liquid_bar(self, bar, float(health) / maxf(1.0, health_max), Color("c0453a"), Living.clock(self))
	Living.watch(self)
	if gold < 0:
		return
	var gx: float = x + 175.0
	draw_line(Vector2(gx, r.position.y + 10), Vector2(gx, r.end.y - 10), Color(0, 0, 0, 0.45), 2.0)
	Coin.paint(self, Vector2(gx + 26, kc.y), 11.0, "", false)
	draw_string(Period.XBOLD_FONT, Vector2(gx + 42, kc.y + 9), str(gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Period.GOLD)
	var gw: float = Period.XBOLD_FONT.get_string_size(str(gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	if stake_line == "":
		draw_string(Period.BOLD_FONT, Vector2(gx + 50 + gw, kc.y + 6), gold_line, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.CREAM2)
		return
	var fs: int = _line_size()
	draw_string(Period.BOLD_FONT, Vector2(gx + 50 + gw, kc.y - 4), gold_line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Period.CREAM2)
	draw_string(Period.BOLD_FONT, Vector2(gx + 50 + gw, kc.y + 17), stake_line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0a58c"))


## Two lines need the smaller size to fit the plate.
func _line_size() -> int:
	return Period.CAPTION if stake_line != "" else Period.SMALL


func _tower(c: Vector2) -> void:
	var col := Color("e8d8b4")
	draw_rect(Rect2(c.x - 8, c.y - 4, 16, 12), col)
	for i: int in 3:
		draw_rect(Rect2(c.x - 9 + i * 7, c.y - 9, 4, 6), col)
	draw_rect(Rect2(c.x - 2, c.y + 2, 4, 6), Color("2c2b2e"))
	# a small red pennant flies from the middle merlon
	draw_line(Vector2(c.x, c.y - 9), Vector2(c.x, c.y - 17), col, 1.5)
	Living.pennant(self, Vector2(c.x + 0.5, c.y - 17), 8.0, 4.5, Color("c0453a"), Living.clock(self) * 1.3)
