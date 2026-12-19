## A trait badge: a shield in the trait's flat color with the trait's heraldic charge (a helm for Knight,
## a crown for Royal Guard...; see Heraldry). A trait with no charge shows its first letter. Grey when the
## trait isn't on yet.
@tool
class_name TraitBadge
extends Control

@export var trait_color: Color = Color("4a6aa8"):
	set(v):
		trait_color = v
		queue_redraw()
@export var letter: String = "":
	set(v):
		letter = v
		queue_redraw()
## Heraldry charge drawn instead of the letter (&"" = the letter).
@export var charge: StringName = &"":
	set(v):
		charge = v
		queue_redraw()
@export var off: bool = false:
	set(v):
		off = v
		queue_redraw()
@export var badge_size: Vector2 = Vector2(38, 44):
	set(v):
		badge_size = v
		update_minimum_size()


static func make(t: TraitData, is_off: bool = false, small: bool = false) -> TraitBadge:
	var b := TraitBadge.new()
	b.trait_color = t.color
	b.letter = t.display_name.substr(0, 1)
	b.charge = Heraldry.for_id(t.id)
	b.off = is_off
	b.badge_size = Vector2(22, 26) if small else Vector2(38, 44)
	b.tooltip_text = t.display_name
	return b


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_minimum_size() -> Vector2:
	return badge_size + Vector2(4, 4)


func _draw() -> void:
	var r := Rect2((size - badge_size) * 0.5, badge_size)
	var pts := Period.shield_poly(r)
	var col: Color = Color("9c8c72") if off else trait_color
	draw_colored_polygon(Period.grow(pts, 2.5), Color("1a0f07"))
	draw_colored_polygon(pts, col)
	var hi := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x + r.size.x * 0.2, r.position.y + r.size.y * 0.55), Vector2(r.position.x, r.position.y + r.size.y * 0.58)])
	draw_colored_polygon(hi, Color(1, 1, 1, 0.16))
	if Heraldry.has(charge):
		Heraldry.draw(self, charge, r.position + Vector2(r.size.x * 0.5, r.size.y * 0.42), r.size.x * 0.33, _letter_color(col), not off)
		return
	var fs: int = int(badge_size.y * 0.5)
	Period.text_centered(self, Period.TITLE_FONT, fs, letter, r.position + Vector2(r.size.x * 0.5, r.size.y * 0.4), _letter_color(col), Color(0, 0, 0, 0.5) if col.get_luminance() < 0.6 else Color(0, 0, 0, 0))


func _letter_color(col: Color) -> Color:
	if off:
		return Color("e9dcc0")
	return Color("f4eee0") if col.get_luminance() < 0.6 else Color("3a2a10")
