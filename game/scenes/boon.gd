## Pick a boon: after beating the night 5 boss, 1 of 3 boons for the rest of the run. Then the day.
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
	var t := Period.shadowed(Period.title_label("Pick a boon", 60, Color("fbf1da")), Color("2a1408"), 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(t)
	var boss: UnitData = run.boss_for(5)
	var who: String = boss.full_name if boss != null and boss.full_name != "" else (boss.short_name if boss != null else "the boss")
	var sub := Period.shadowed(Period.label(("You beat %s" % who).to_upper(), 20, Color("f0a090"), Period.XBOLD_FONT), Color("2a1408"), 2)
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


## One boon: an arched parchment card with a blue medallion on top, its name and what it does.
class BoonCard extends PeriodButton:
	const W: float = 300.0
	const H: float = 390.0
	const MEDAL: float = 64.0
	var boon: BoonData
	var _name: Label
	var _text: Label

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(W, H + MEDAL)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	func _ready() -> void:
		var v := VBoxContainer.new()
		v.position = Vector2(26, MEDAL + 92)
		v.size = Vector2(W - 52, 200)
		v.add_theme_constant_override("separation", 8)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name = Period.title_label(boon.display_name, 30, Period.INK)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_name.custom_minimum_size.x = W - 52
		v.add_child(_name)
		_text = Period.label(boon.text, 19, Period.INK2)
		_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.custom_minimum_size.x = W - 52
		v.add_child(_text)
		add_child(v)

	func _draw() -> void:
		var up: float = -10.0 if lit() else 0.0
		var r := Rect2(Vector2(0, MEDAL + up), Vector2(W, H))
		var a := Vector2(W * 0.5, 150.0)
		var pts := Period.rounded_poly(r, a, a, Vector2(22, 22), Vector2(22, 22), 24)
		Period.shadow(self, pts, Vector2(0, 10), 16.0, 0.7)
		if lit():
			for i: int in 4:
				Period.outline(self, Period.grow(pts, 4.0 + i * 3.0), Color(Period.GOLD, 0.35 - i * 0.08), 4.0)
		Period.fill(self, Period.grow(pts, 5.0), Period.Mat.WOOD, 1.0, Color(0.55, 0.42, 0.34))
		Period.fill(self, pts, Period.Mat.PARCH)
		Period.inner_shade(self, pts, Color("7a4a1e"), 26.0)
		Period.outline(self, Period.grow(pts, 5.5), Period.GOLD if lit() else Period.OAK_DARK, 2.5 if lit() else 2.0)
		# medallion
		var c := Vector2(W * 0.5, MEDAL + 6.0 + up)
		draw_circle(c + Vector2(0, 6), MEDAL + 6.0, Color(0, 0, 0, 0.45))
		draw_circle(c, MEDAL + 6.0, Period.GOLD_DARK)
		draw_circle(c, MEDAL + 3.0, Period.GOLD)
		draw_circle(c, MEDAL - 2.0, Period.BLUE.darkened(0.2))
		draw_circle(c + Vector2(0, -8), MEDAL - 12.0, Period.BLUE.lightened(0.08))
		draw_arc(c, MEDAL - 2.0, 0, TAU, 64, Color(0.1, 0.06, 0.03, 0.8), 2.0, true)
		Period.text_centered(self, Period.TITLE_FONT, 56, boon.glyph, c, Period.CREAM, Color(0, 0, 0, 0.5))
		if has_focus():
			# a hammered gold rim around the medal (the kit's focus look, no red ring)
			draw_arc(c, MEDAL + 9.0, 0, TAU, 64, Period.GOLD_DARK, 4.0, true)
			draw_arc(c, MEDAL + 8.0, 0, TAU, 64, Period.GOLD, 2.0, true)
		if _name != null:
			_name.get_parent().position.y = MEDAL + 92 + up
