## Pick a boon: after beating the night 5 boss, 1 of 3 boons for the rest of the run, or after nights 2
## and 7, 1 of 3 small boons (the first tied to a trait on your board). Then the day.
extends Control

var _cards: Array[BoonCard] = []


func _ready() -> void:
	var run: RunState = Game.run
	if run == null:   # opened on its own (dev / tests): a run that just beat the boss
		Game.run = RunState.new(Game.content, 1, &"isolde")
		Game.run.night = 6
		Game.run.boon_pending = true
		run = Game.run
	add_child(Period.cover(load("res://art/ui/plates/home.jpg"), 0.5))
	var head := VBoxContainer.new()
	head.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	head.position = Vector2(-400, 110)
	head.size = Vector2(800, 110)
	head.add_theme_constant_override("separation", -4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var small: bool = run.boon_pick_is_small()
	var t := Period.shadowed(Period.title_label("Pick a small boon" if small else "Pick a boon", 60, Color("fbf1da")), Color("2a1408"), 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(t)
	var line: String = "You held the castle on night %d" % run.boon_from_night
	if not small:
		var boss: UnitData = run.boss_for(5)
		var who: String = boss.full_name if boss != null and boss.full_name != "" else (boss.short_name if boss != null else "the boss")
		line = "You beat %s" % who
	var sub := Period.shadowed(Period.label(line.to_upper(), 20, Color("f0a090"), Period.XBOLD_FONT), Color("2a1408"), 2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(sub)
	add_child(head)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 120)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_top = 290
	row.offset_bottom = -200
	add_child(row)
	for b: BoonData in run.boon_choices():
		var c := BoonCard.new()
		c.boon = b
		c.pressed.connect(_pick.bind(b.id))
		row.add_child(c)
		_cards.append(c)
	for i: int in _cards.size():
		var c: BoonCard = _cards[i]
		c.focus_neighbor_left = c.get_path_to(_cards[(i - 1 + _cards.size()) % _cards.size()])
		c.focus_neighbor_right = c.get_path_to(_cards[(i + 1) % _cards.size()])
		c.focus_neighbor_top = c.get_path()
		c.focus_neighbor_bottom = c.get_path()
	var foot := Period.shadowed(Period.label("A boon lasts for the rest of the run.", 19, Color("f6e7c2")))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	foot.position = Vector2(-300, -64)
	foot.size = Vector2(600, 30)
	add_child(foot)
	restore_focus()


func restore_focus() -> void:
	if not _cards.is_empty():
		_cards[mini(1, _cards.size() - 1)].grab_focus()


func _pick(id: StringName) -> void:
	if Game.run == null or not Game.run.boon_pending:
		return
	Game.run.add_boon(id)
	Game.goto(Game.DAY)


## One boon: an arched parchment card with a blue medallion holding a drawn picture of what it does
## (sword, heart, shield, coin, tower ...), its name on a ribbon, what it does in plain words, and what it
## helps (your army, your gold or your castle).
class BoonCard extends PeriodButton:
	const W: float = 300.0
	const H: float = 250.0
	const MEDAL: float = 60.0
	var boon: BoonData
	var _box: VBoxContainer

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(W, H + MEDAL)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	func _ready() -> void:
		_box = VBoxContainer.new()
		_box.position = Vector2(26, MEDAL + 128)
		_box.size = Vector2(W - 52, 160)
		_box.add_theme_constant_override("separation", 10)
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := Period.label(boon.text, Period.LARGE, Period.INK)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = W - 52
		_box.add_child(t)
		var f := Period.label(BoonCard.helps_text(boon), Period.CAPTION, Period.INK2, Period.ITALIC_FONT)
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.custom_minimum_size.x = W - 52
		_box.add_child(f)
		add_child(_box)

	## The kind of picture on the medallion.
	static func icon_kind(b: BoonData) -> StringName:
		if b.castle_max > 0:
			return &"tower"
		if b.gold_now > 0 or b.gold_per_win > 0 or b.gold_per_loss > 0:
			return &"coin"
		if b.start_mana > 0:
			return &"mana"
		match b.stat:
			Stat.Kind.ATTACK:
				return &"sword"
			Stat.Kind.HEALTH:
				return &"heart"
			Stat.Kind.ARMOR:
				return &"shield"
			Stat.Kind.ATTACK_SPEED:
				return &"speed"
			Stat.Kind.ABILITY_POWER:
				return &"spell"
			Stat.Kind.HEALING:
				return &"heal"
		return &"star"

	static func helps_text(b: BoonData) -> String:
		if b.who == BoonData.Who.TRAIT:
			var td: TraitData = Game.content.trait_by_id(b.trait_id) if Game.content != null else null
			return "For your %s units" % (td.display_name if td != null else String(b.trait_id).capitalize())
		match BoonCard.icon_kind(b):
			&"tower":
				return "For your castle"
			&"coin":
				return "For your gold"
		return "For your team"

	func _draw() -> void:
		var up: float = -10.0 if lit() else 0.0
		var r := Rect2(Vector2(0, MEDAL + up), Vector2(W, H))
		var a := Vector2(W * 0.5, 120.0)
		var pts := Period.rounded_poly(r, a, a, Vector2(22, 22), Vector2(22, 22), 24)
		Period.shadow(self, pts, Vector2(0, 10), 16.0, 0.7)
		if lit():
			for i: int in 4:
				Period.outline(self, Period.grow(pts, 4.0 + i * 3.0), Color(Period.GOLD, 0.35 - i * 0.08), 4.0)
		Period.fill(self, Period.grow(pts, 5.0), Period.Mat.WOOD, 1.0, Color(0.55, 0.42, 0.34))
		Period.fill(self, pts, Period.Mat.PARCH)
		Period.inner_shade(self, pts, Color("7a4a1e"), 26.0)
		Period.outline(self, Period.grow(pts, 5.5), Period.GOLD if lit() else Period.OAK_DARK, 2.5 if lit() else 2.0)
		# medallion with the picture
		var c := Vector2(W * 0.5, MEDAL + 6.0 + up)
		draw_circle(c + Vector2(0, 6), MEDAL + 6.0, Color(0, 0, 0, 0.45))
		draw_circle(c, MEDAL + 6.0, Period.GOLD_DARK)
		draw_circle(c, MEDAL + 3.0, Period.GOLD)
		draw_circle(c, MEDAL - 2.0, Period.BLUE.darkened(0.2))
		draw_circle(c + Vector2(0, -8), MEDAL - 12.0, Period.BLUE.lightened(0.08))
		draw_arc(c, MEDAL - 2.0, 0, TAU, 64, Color(0.1, 0.06, 0.03, 0.8), 2.0, true)
		_icon(c, BoonCard.icon_kind(boon))
		if has_focus():
			draw_arc(c, MEDAL + 9.0, 0, TAU, 64, Period.GOLD_DARK, 4.0, true)
			draw_arc(c, MEDAL + 8.0, 0, TAU, 64, Period.GOLD, 2.0, true)
		# name on a red ribbon across the card
		var ry: float = MEDAL + 80.0 + up
		var band := Rect2(Vector2(-10, ry), Vector2(W + 20, 40))
		var rib := PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), Vector2(band.end.x - 12, band.get_center().y), band.end, Vector2(band.position.x, band.end.y), Vector2(band.position.x + 12, band.get_center().y)])
		Period.shadow(self, rib, Vector2(0, 4), 6.0, 0.5)
		Period.fill(self, rib, Period.Mat.CLOTH_RED)
		Period.dashed(self, band.position + Vector2(16, 5), Vector2(band.end.x - 16, band.position.y + 5), Color(Period.GOLD, 0.5), 5.0, 4.0, 1.2)
		var fs: int = 28
		while fs > 18 and Period.TITLE_FONT.get_string_size(boon.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > W - 40:
			fs -= 2
		Period.text_centered(self, Period.TITLE_FONT, fs, boon.display_name, band.get_center(), Period.CREAM, Color(0, 0, 0, 0.6))
		if _box != null:
			_box.position.y = MEDAL + 136 + up

	## A simple drawn picture in cream on the blue medallion.
	func _icon(c: Vector2, kind: StringName) -> void:
		var ink := Period.CREAM
		var dark := Color(0.06, 0.08, 0.2, 0.6)
		match kind:
			&"sword":
				var blade := PackedVector2Array([c + Vector2(-4, 14), c + Vector2(-4, -30), c + Vector2(0, -38), c + Vector2(4, -30), c + Vector2(4, 14)])
				draw_colored_polygon(Period.grow(blade, 2.0), dark)
				draw_colored_polygon(blade, ink)
				draw_rect(Rect2(c + Vector2(-16, 14), Vector2(32, 6)), Period.GOLD)
				draw_rect(Rect2(c + Vector2(-3, 20), Vector2(6, 14)), Color("6a3a18"))
				draw_circle(c + Vector2(0, 36), 5.0, Period.GOLD)
			&"heart":
				var hp: PackedVector2Array = HeartIcon.poly(c + Vector2(0, -2), 64.0)
				draw_colored_polygon(Period.grow(hp, 2.0), dark)
				draw_colored_polygon(hp, Color("e8557a"))
			&"shield":
				var sp := Period.shield_poly(Rect2(c - Vector2(24, 30), Vector2(48, 60)))
				draw_colored_polygon(Period.grow(sp, 2.0), dark)
				draw_colored_polygon(sp, ink)
				draw_line(c + Vector2(0, -26), c + Vector2(0, 26), Period.RED, 4.0)
				draw_line(c + Vector2(-20, -6), c + Vector2(20, -6), Period.RED, 4.0)
			&"coin":
				Coin.paint(self, c, 30.0, "", false)
			&"tower":
				var tw := PackedVector2Array([c + Vector2(-20, 32), c + Vector2(-16, -18), c + Vector2(16, -18), c + Vector2(20, 32)])
				draw_colored_polygon(Period.grow(tw, 2.0), dark)
				draw_colored_polygon(tw, ink)
				for i: int in 3:
					draw_rect(Rect2(c + Vector2(-18 + i * 13, -30), Vector2(10, 12)), ink)
				draw_rect(Rect2(c + Vector2(-6, 12), Vector2(12, 20)), Color("3a2416"))
			&"mana":
				var drop := PackedVector2Array([c + Vector2(0, -34)])
				for i: int in 13:
					var t: float = PI * i / 12.0
					drop.append(c + Vector2(cos(t) * 20.0, 8.0 + sin(t) * 20.0))
				draw_colored_polygon(Period.grow(drop, 2.0), dark)
				draw_colored_polygon(drop, Color("7ab0f0"))
			&"speed":
				for k: int in 2:
					var o := Vector2(-14 + k * 18, 0)
					var ch := PackedVector2Array([c + o + Vector2(-8, -22), c + o + Vector2(10, 0), c + o + Vector2(-8, 22), c + o + Vector2(-2, 0)])
					draw_colored_polygon(ch, ink)
			&"spell":
				var st := PackedVector2Array()
				for i: int in 10:
					var rr: float = 32.0 if i % 2 == 0 else 13.0
					var t: float = -PI * 0.5 + TAU * i / 10.0
					st.append(c + Vector2(cos(t), sin(t)) * rr)
				draw_colored_polygon(Period.grow(st, 2.0), dark)
				draw_colored_polygon(st, Color("f0c060"))
			&"heal":
				draw_rect(Rect2(c + Vector2(-8, -28), Vector2(16, 56)), ink)
				draw_rect(Rect2(c + Vector2(-28, -8), Vector2(56, 16)), ink)
			_:
				Period.text_centered(self, Period.TITLE_FONT, 56, boon.glyph, c, Period.CREAM, Color(0, 0, 0, 0.5))
