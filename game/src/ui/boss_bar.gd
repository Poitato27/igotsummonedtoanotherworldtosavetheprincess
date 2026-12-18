## The boss's health bar over the top of the board during a boss fight (GDD section 5, "Bosses"): a
## name plate and one long red bar, with Lord Malgrave's shield as a pale strip over it.
class_name BossBar
extends Control

const W: float = 460.0
const H: float = 50.0

var boss_name: String = "":
	set(v):
		boss_name = v
		queue_redraw()
var ratio: float = 1.0
var shield_ratio: float = 0.0
var _shown: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)


## hp / max_hp, and the shield as a part of max_hp.
func set_health(hp: int, max_hp: int, shield: int = 0) -> void:
	ratio = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	shield_ratio = clampf(float(shield) / float(maxi(1, max_hp)), 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_equal_approx(_shown, ratio):
		_shown = move_toward(_shown, ratio, delta * 0.8)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(0, 18), Vector2(size.x, 22))
	var pts := Period.round_rect(r.grow(5), 12.0)
	Period.shadow(self, pts, Vector2(0, 4), 6.0, 0.6)
	Period.fill(self, pts, Period.Mat.METAL, 0.6)
	Period.outline(self, pts, Color("120a05"), 2.0)
	draw_rect(r, Color("1a0d08"))
	if _shown > ratio:
		draw_rect(Rect2(r.position, Vector2(r.size.x * _shown, r.size.y)), Color(1, 0.92, 0.8))
	draw_rect(Rect2(r.position, Vector2(r.size.x * ratio, r.size.y)), Color("b8322a"))
	draw_line(r.position + Vector2(0, 2), r.position + Vector2(r.size.x * ratio, 2), Color(1, 1, 1, 0.25), 2.0)
	if shield_ratio > 0.0:
		var sw: float = r.size.x * minf(shield_ratio, 1.0)
		draw_rect(Rect2(r.end.x - sw, r.position.y, sw, r.size.y * 0.45), Color(0.9, 0.95, 1.0, 0.85))
	# Name plate over the middle of the bar.
	var tw: float = Period.TITLE_FONT.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.LARGE).x
	var plate := Rect2(Vector2((size.x - tw) * 0.5 - 18.0, 0), Vector2(tw + 36.0, 28))
	var pp := Period.round_rect(plate, 10.0)
	Period.fill(self, pp, Period.Mat.CLOTH_RED)
	Period.outline(self, pp, Color("120a05"), 2.0)
	Period.text_centered(self, Period.TITLE_FONT, Period.LARGE, boss_name, plate.get_center() + Vector2(0, 1), Period.CREAM, Color(0, 0, 0, 0.6))
