## One shop card on the bottom shelf: a round-topped parchment card in a frame tinted by cost (1 stone,
## 2 green, 3 blue, 4 purple, 5 gold), the unit's painted face, her name, her traits by charge and name,
## and the price coin. "2/3" shows how many copies you own toward the next star; the card glows gold when
## buying it combines them. Empty (bought) slots show a faint frame. The number key that buys it shows
## in the corner while the keyboard is in use.
class_name ShopCard
extends PeriodButton

const COST_COLORS: Array[Color] = [Color("8d8a84"), Color("4f9a48"), Color("3a74c8"), Color("9150c0"), Color("e0a62c")]
const SIZE := Vector2(160, 158)
const TRAIT_LINE: float = 17.0

var unit: UnitData:
	set(v):
		unit = v
		disabled = v == null
		_face = Portrait.face_for(v) if v != null else [null, Rect2()]
		tooltip_text = " " if v != null else ""   # the text itself comes from _get_tooltip
		queue_redraw()
var short: bool = false:   # can't afford
	set(v):
		short = v
		queue_redraw()
## 1-star copies of this unit you own (board and bench). 2 = buying this one makes a 2-star.
var owned: int = 0:
	set(v):
		owned = v
		set_process(v >= 2)
		queue_redraw()

var _face: Array = [null, Rect2()]


## 1-star copies of d you own (board and bench): the "2/3" on the card.
static func copies_owned(run: RunState, d: UnitData) -> int:
	return run._copies(d, 1).size() if run != null and d != null else 0


static func cost_color(cost: int) -> Color:
	return COST_COLORS[clampi(cost, 1, 5) - 1]


func _init() -> void:
	super._init()
	custom_minimum_size = SIZE
	set_process(false)


func _ready() -> void:
	add_to_group(ButtonPrompt.GROUP)   # redraw the key hint when the device changes


func _refresh() -> void:
	queue_redraw()


func combines() -> bool:
	return unit != null and owned >= 2


func _process(_d: float) -> void:
	queue_redraw()


func _get_tooltip(_at: Vector2) -> String:
	if unit == null:
		return ""
	var t: String = "%s costs %d gold." % [unit.short_name, unit.cost]
	if combines():
		t += " You have 2, so buying this one makes a 2-star %s." % unit.short_name
	elif owned == 1:
		t += " You have 1. Three of the same unit join into one stronger unit."
	return t


func _draw() -> void:
	var r := Rect2(Vector2(4, 6), size - Vector2(8, 10))
	var top := Vector2(r.size.x * 0.5, 54)
	var pts := Period.rounded_poly(r, top, top, Vector2(4, 4), Vector2(4, 4), 16)
	if unit == null:
		Period.outline(self, pts, Color(0.95, 0.85, 0.6, 0.25), 2.0)
		return
	var lift: float = -6.0 if lit() else 0.0
	var moved := PackedVector2Array()
	for p: Vector2 in pts:
		moved.append(p + Vector2(0, lift))
	pts = moved
	r.position.y += lift
	var cc: Color = cost_color(unit.cost)
	if combines():
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		for i: int in 4:
			Period.outline(self, Period.grow(pts, 7.0 + i * 2.5), Color(1.0, 0.82, 0.3, (0.5 - i * 0.11) * (0.55 + 0.45 * pulse)), 3.0)
	Period.shadow(self, pts, Vector2(0, 8), 10.0, 0.75)
	# frame: enamelled metal in the cost color
	Period.fill(self, Period.grow(pts, 5.0), Period.Mat.METAL, 0.5, cc.lightened(0.35) * Color(1.6, 1.6, 1.6))
	Period.fill(self, pts, Period.Mat.PARCH, 1.0, Color(0.95, 0.95, 0.95) if not short else Color(0.7, 0.7, 0.7))
	Period.inner_shade(self, pts, Color("7a4a1e"), 12.0)
	Period.outline(self, Period.grow(pts, 5.5), Period.OAK_DARK, 2.0)
	Period.outline(self, Period.grow(pts, 1.0), Color(cc.darkened(0.5), 0.8), 1.5)
	if has_focus():
		Period.outline(self, Period.grow(pts, 8.0), Period.GOLD, 3.0)
	# her face in a ring of the cost color
	var mc := Vector2(size.x * 0.5, r.position.y + 35.0)
	var mr: float = 30.0
	draw_circle(mc + Vector2(0, 3), mr + 5.0, Color(0, 0, 0, 0.3))
	draw_circle(mc, mr + 4.0, Color("2c2b2e"))
	draw_circle(mc, mr + 2.5, cc)
	draw_circle(mc, mr, unit.color.darkened(0.35))
	var tint := Color.WHITE if not short else Color(0.65, 0.65, 0.65)
	if _face[0] != null:
		Portrait.paint_face(self, mc, mr, _face[0], _face[1], tint)
	else:
		for i: int in 8:
			var t: float = float(i) / 8.0
			draw_circle(mc + Vector2(-4, -6) * t, (mr - 2.0) * (1.0 - t * 0.7), unit.color.darkened(0.3).lerp(unit.color.lightened(0.15), t))
		Period.text_centered(self, Period.TITLE_FONT, 36, unit.short_name.substr(0, 1), mc, Color("fbf3e0"), Color(0, 0, 0, 0.4))
	draw_arc(mc, mr - 1.0, PI * 1.05, PI * 1.55, 16, Color(1, 1, 1, 0.25), 2.0, true)
	# cloth band with the name, in the cost color
	var by: float = r.position.y + 66.0
	var band := PackedVector2Array([Vector2(r.position.x, by + 6), Vector2(r.get_center().x, by), Vector2(r.end.x, by + 6), Vector2(r.end.x, by + 26), Vector2(r.position.x, by + 26)])
	Period.fill(self, band, Period.Mat.CLOTH_RED, 1.0, Color.WHITE)
	draw_colored_polygon(band, Color(cc.darkened(0.3), 0.92))
	draw_line(Vector2(r.position.x, by + 7), Vector2(r.get_center().x, by + 1), Color(1, 1, 1, 0.3), 1.5)
	draw_line(Vector2(r.get_center().x, by + 1), Vector2(r.end.x, by + 7), Color(1, 1, 1, 0.3), 1.5)
	Period.text_centered(self, Period.TITLE_FONT, 22, unit.short_name, Vector2(size.x * 0.5, by + 15), Color.WHITE, Color(0, 0, 0, 0.9))
	# traits: charge and name, one per line
	var ty: float = by + 28.0 + TRAIT_LINE * 0.5
	if unit.traits.size() <= 2:
		ty += 4.0
	for t: TraitData in unit.traits:
		_trait_line(t, Vector2(r.position.x + 10.0, ty), r.size.x - 20.0)
		ty += TRAIT_LINE
	# price coin, pinned to the top right corner
	var pc := Vector2(r.end.x - 12.0, r.position.y + 12.0)
	Coin.paint(self, pc, 19.0, "", short)
	Period.text_centered(self, Period.XBOLD_FONT, 22, str(unit.cost), pc + Vector2(0, -1), Color("3a2408") if not short else Color("4a4440"))
	# copies toward the next star
	if owned > 0:
		var oc := Vector2(r.position.x + 20.0, r.position.y + 50.0)
		var txt: String = "%d/3" % mini(owned, 2)
		var w: float = Period.XBOLD_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION).x + 12.0
		var pill := Period.round_rect(Rect2(oc.x - w * 0.5, oc.y - 11.0, w, 22.0), 11.0)
		draw_colored_polygon(Period.grow(pill, 1.5), Color(0, 0, 0, 0.7))
		draw_colored_polygon(pill, Period.GOLD if combines() else Color("5a4630"))
		Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION, txt, oc, Period.INK if combines() else Color.WHITE)
	# number key that buys it (keyboard only)
	if not ButtonPrompt.pad_last and get_parent() != null:
		var kc := Vector2(r.position.x + 8.0, r.position.y + 10.0)
		var kr := Rect2(kc - Vector2(11, 12), Vector2(22, 24))
		var kp := Period.round_rect(kr, 5.0)
		draw_colored_polygon(Period.grow(kp, 1.5), Color("2a1c10"))
		draw_colored_polygon(kp, Color("efe4c8"))
		Period.text_centered(self, Period.XBOLD_FONT, Period.CAPTION - 2, str(get_index() + 1), kc + Vector2(0, -1), Period.INK)


func _trait_line(t: TraitData, at: Vector2, w: float) -> void:
	var sp := Period.shield_poly(Rect2(at.x, at.y - 8.0, 14, 16))
	draw_colored_polygon(Period.grow(sp, 1.5), Color("1a0f07"))
	draw_colored_polygon(sp, t.color)
	var ch: StringName = Heraldry.for_id(t.id)
	var lc: Color = Color("f4eee0") if t.color.get_luminance() < 0.6 else Color("3a2a10")
	if Heraldry.has(ch):
		Heraldry.draw(self, ch, Vector2(at.x + 7.0, at.y - 1.5), 4.8, lc)
	var fs: int = Period.CAPTION
	var name_w: float = w - 20.0
	while fs > 15 and Period.BOLD_FONT.get_string_size(t.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > name_w:
		fs -= 1
	var asc: float = Period.BOLD_FONT.get_ascent(fs)
	var desc: float = Period.BOLD_FONT.get_descent(fs)
	draw_string(Period.BOLD_FONT, Vector2(at.x + 20.0, at.y + (asc - desc) * 0.5), t.display_name, HORIZONTAL_ALIGNMENT_LEFT, name_w, fs, Period.INK if not short else Period.INK2)


func lift() -> float:
	return 1.07


func lift_pivot() -> float:
	return 1.0
