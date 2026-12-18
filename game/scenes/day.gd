## The day screen: Greywall (gold ledger and Ready to buy) on the left, the advisor on the wall in
## the middle, Tonight on the right, Start night below it.
extends Control

const MAX_BUY_ROWS: int = 3

var run: RunState
var _rng := RandomNumberGenerator.new()
var _banner: NightBanner
var _plate: CastlePlate
var _gold: Coin
var _ledger: GridContainer
var _buys: VBoxContainer
var _tonight: VBoxContainer
var _tip: Label
var _start: WaxSeal
var _castle: WaxSeal
var _hang: IronButton
var _advisor_heart: HeartIcon
var _hearts_note: Label

## Today's tip, picked once at dawn and kept for the whole day (buys and trips to the castle
## grounds don't change it). Keyed by run and night.
static var _tip_day: String = ""
static var _tip_text: String = ""


func _ready() -> void:
	run = Game.run
	if run == null:   # opened on its own (dev / tests): make a run
		Game.run = RunState.new(Game.content, 1, &"isolde")
		Game.run.skip_first_night()
		run = Game.run
	_rng.seed = hash(run.night) ^ hash(run.advisor)
	add_child(Period.cover(load("res://art/ui/plates/home.jpg")))
	_build_advisor()
	_banner = NightBanner.new()
	_banner.caption = "Day"
	_banner.gold_disc = true
	_banner.position = Vector2(8, 6)
	add_child(_banner)
	_plate = CastlePlate.new()
	_plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_plate.position = Vector2(-280, 10)
	add_child(_plate)
	_build_greywall()
	_build_tonight()
	refresh()
	restore_focus()


func _build_greywall() -> void:
	var p := PeriodPanel.new()
	p.title = "Greywall"
	p.ribbon_blue = true
	p.pad = Vector4(24, 14, 24, 20)
	p.position = Vector2(26, 150)
	p.custom_minimum_size = Vector2(380, 0)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 10)
	_gold = Coin.new()
	_gold.radius = 30.0
	gold_row.add_child(_gold)
	var gl := Period.label("gold", 24, Period.INK, Period.XBOLD_FONT)
	gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_row.add_child(gl)
	v.add_child(gold_row)
	v.add_child(_section("Gold since last dawn"))
	_ledger = GridContainer.new()
	_ledger.columns = 2
	_ledger.add_theme_constant_override("v_separation", 2)
	v.add_child(_ledger)
	v.add_child(_section("Ready to buy"))
	_buys = VBoxContainer.new()
	_buys.add_theme_constant_override("separation", 2)
	v.add_child(_buys)
	_castle = WaxSeal.new()
	_castle.blue = true
	_castle.text = "Turn to\nthe castle"
	_castle.radius = 60.0
	_castle.font_size = 24
	_castle.position = Vector2(150, 742)
	p.resized.connect(func() -> void: _castle.position.y = clampf(p.position.y + p.size.y - 30.0, 600.0, 760.0))
	_castle.pressed.connect(_open_castle)
	add_child(_castle)


func _section(text: String) -> Label:
	var l := Period.title_label(text, Period.BODY, Period.RED_TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build_advisor() -> void:
	var d: UnitData = Game.content.unit_by_id(run.advisor)
	if run.advisor == &"isolde":
		var tr := TextureRect.new()
		tr.texture = load("res://art/ui/plates/isolde.png")
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		tr.size = Vector2(430, 675)
		tr.position = Vector2(445, 240)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	else:
		var por := Portrait.new()
		por.radius = 130.0
		por.set_unit(d)
		por.position = Vector2(520, 420)
		add_child(por)
	var b := PeriodPanel.new()
	b.radius = 18.0
	b.pad = Vector4(22, 14, 22, 16)
	b.position = Vector2(820, 232)
	b.custom_minimum_size = Vector2(350, 0)
	add_child(b)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(Period.title_label(d.short_name if d != null else "Advisor", 26, Period.BLUE))
	var sub := Period.label("YOUR ADVISOR", Period.CAPTION, Period.INK2, Period.XBOLD_FONT)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(sub)
	v.add_child(h)
	_tip = Period.label("", Period.SMALL, Period.INK)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(306, 0)
	v.add_child(_tip)
	_hang = IronButton.new()
	_hang.text = "Hang Out"
	_hang.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hang.pressed.connect(func() -> void: Hangout.open(run.advisor, self))
	var hang_row := HBoxContainer.new()
	hang_row.add_theme_constant_override("separation", 4)
	hang_row.add_child(_hang)
	_advisor_heart = HeartIcon.new()
	_advisor_heart.heart_size = 24.0
	_advisor_heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hang_row.add_child(_advisor_heart)
	v.add_child(hang_row)
	_hearts_note = Period.label("", Period.SMALL, Color("a02a44"), Period.BOLD_FONT)
	_hearts_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hearts_note.custom_minimum_size = Vector2(306, 0)
	v.add_child(_hearts_note)


func _build_tonight() -> void:
	var p := PeriodPanel.new()
	p.title = "Tonight"
	p.pad = Vector4(24, 14, 24, 20)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	p.position = Vector2(-406, 150)
	p.custom_minimum_size = Vector2(380, 0)
	add_child(p)
	_tonight = VBoxContainer.new()
	_tonight.add_theme_constant_override("separation", 10)
	p.add_child(_tonight)
	_start = WaxSeal.new()
	_start.text = "Start\nnight"
	_start.radius = 64.0
	_start.font_size = 28
	_start.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_start.position = Vector2(-290, -170)
	_start.pressed.connect(func() -> void: Game.start_night())
	add_child(_start)


func refresh() -> void:
	_banner.number = run.night
	var pips: Array[NightBanner.Pip] = []
	for n: int in range(1, 11):
		if n < run.night:
			pips.append(NightBanner.Pip.DONE)
		elif n == run.night:
			pips.append(NightBanner.Pip.NOW)
		else:
			pips.append(NightBanner.Pip.ELITE if run.night_kind(n) == &"boss" or run.night_kind(n) == &"final" else NightBanner.Pip.FUTURE)
	_banner.pips = pips
	_banner.line = "Night %d of 10" % run.night
	_plate.health = run.castle_health
	_plate.health_max = run.castle_max
	_gold.value = str(run.gold)
	# ledger
	for c: Node in _ledger.get_children():
		c.queue_free()
	var rows: Array = [["Castle income", "castle_income", 1], ["Interest", "interest", 1], ["Combat", "combat", 1], ["Spent", "spent", -1]]
	var total: int = 0
	for r: Array in rows:
		var amount: int = int(run.ledger.get(r[1], 0)) * int(r[2])
		total += amount
		_ledger_row(r[0], amount, false)
	_ledger_row("Total", total, true)
	# buys
	for c: Node in _buys.get_children():
		c.queue_free()
	var buys: Array[DayBuy] = run.ready_to_buy()
	var has_keep: bool = false
	var shown: int = 0
	var more: int = 0
	for b: DayBuy in buys:
		if String(b.id).contains("keep"):
			has_keep = true
		# Only what you can use today; waits and full uses are on the castle grounds.
		if not b.can_buy and b.why_not != "Not enough gold":
			continue
		if shown >= MAX_BUY_ROWS:
			more += 1
			continue
		shown += 1
		_buy_row(b.display_name, b.effect_text, b.price, _buy.bind(b.id) if b.pick == &"" else _open_castle_at.bind(b.building))
	if not has_keep and run.keep_price() > 0:
		_buy_row("Upgrade Keep", "Your shop sells %d-cost units from now on." % (run.keep_tier + 2), run.keep_price(), _buy_keep)
	if more > 0:
		_buys.add_child(Period.label("%d more on the castle grounds." % more, Period.SMALL, Period.INK2, Period.ITALIC_FONT))
	if _buys.get_child_count() == 0:
		_buys.add_child(Period.label("Nothing to buy today.", Period.SMALL, Period.INK2, Period.ITALIC_FONT))
	# tonight
	for c: Node in _tonight.get_children():
		c.queue_free()
	var kind: String = String(run.night_kind(run.night))
	var head := Period.label("Night %d: a %s night with 5 fights." % [run.night, kind], Period.SMALL, Period.INK2)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tonight.add_child(head)
	var et: EnemyTypeData = run.enemy_type_for(run.night)
	if et != null:
		_tonight.add_child(_rule_row(et.display_name, et.rule_text, et.color if et.color != Color.WHITE else Period.RED))
	for m: NightModifierData in run.modifiers_for(run.night):
		_tonight.add_child(_rule_row(m.display_name, m.rule_text, Period.BLUE))
	var ahead: int = CastleBuys.scout_nights(run)
	ahead = mini(ahead, 4)
	if ahead > 0 and run.night < RunState.NIGHTS:
		_tonight.add_child(_section("Ahead (Watchtower)"))
		for n: int in range(run.night + 1, mini(RunState.NIGHTS, run.night + ahead) + 1):
			var net: EnemyTypeData = run.enemy_type_for(n)
			var mods: PackedStringArray = []
			for m: NightModifierData in run.modifiers_for(n):
				mods.append(m.display_name)
			var line: String = "Night %d: %s" % [n, net.display_name if net != null else "?"]
			if not mods.is_empty():
				line += ", with " + " and ".join(mods)
			var al := Period.label(line, Period.SMALL, Period.INK2)
			al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			al.custom_minimum_size.x = 320
			_tonight.add_child(al)
	_tonight.add_child(HSeparator.new())
	var team := RichTextLabel.new()
	team.bbcode_enabled = true
	team.fit_content = true
	team.scroll_active = false
	_rich_size(team)
	team.text = "[b]Team size:[/b] %d units on the board" % run.team_size()
	_tonight.add_child(team)
	var foot := Period.label("Night 5 ends with a boss." if run.night < 5 else "Night 10 is the last night.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tonight.add_child(foot)
	_refresh_hang_out()
	_tip.text = "\"%s\"" % _todays_tip()


func _todays_tip() -> String:
	var day_key: String = "%d:%d:%s" % [run.get_instance_id(), run.night, run.advisor]
	if day_key != _tip_day:
		_tip_day = day_key
		_tip_text = AdvisorTips.pick(run, _rng)
		if _tip_text == "":
			_tip_text = "Look at tonight's enemies and pick your team for them."
	return _tip_text


## The advisor's Hang Out button (price, a glowing heart when hers is ready) and a note about the others.
func _refresh_hang_out() -> void:
	var prof: Profile = Bond.profile()
	_hang.price = Bond.price(prof, run)
	var ready: bool = Bond.next_heart(prof, run.advisor) > 0 and not Bond.done_today(run, run.advisor)
	_advisor_heart.visible = ready
	var others: Array[String] = []
	for id: StringName in Bond.ready_heroines(prof):
		if id != run.advisor and not Bond.done_today(run, id):
			var d: UnitData = Game.content.unit_by_id(id)
			others.append(d.short_name if d != null else String(id))
	if ready:
		_hearts_note.text = "Heart %d is ready. Hang Out with her to see it." % Bond.next_heart(prof, run.advisor)
	elif not others.is_empty():
		_hearts_note.text = "%s %s a heart ready." % [", ".join(others), "has" if others.size() == 1 else "have"]
	else:
		_hearts_note.text = ""
	_hearts_note.visible = _hearts_note.text != ""


func _ledger_row(name: String, amount: int, bold: bool) -> void:
	var font: Font = Period.XBOLD_FONT if bold else Period.BODY_FONT
	var l := Period.label(name, Period.BODY if bold else Period.SMALL, Period.INK, font)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 250
	_ledger.add_child(l)
	var col: Color = Period.INK
	if amount < 0:
		col = Period.RED_TEXT
	elif bold and amount > 0:
		col = Period.GREEN
	var a := Period.label(("+%d" % amount) if amount > 0 else ("−%d" % -amount if amount < 0 else "0"), Period.BODY if bold else Period.SMALL, col, Period.XBOLD_FONT)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	a.custom_minimum_size.x = 80
	_ledger.add_child(a)


func _buy_row(name: String, effect: String, price: int, cb: Callable) -> void:
	var b := BuyRow.new()
	b.text = name
	b.effect = effect
	b.price = price
	b.short = run.gold < price
	b.pressed.connect(cb)
	_buys.add_child(b)


func _rule_row(name: String, rule: String, col: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var chip := RoundChip.new()
	chip.glyph = name.substr(0, 1)
	chip.chip_color = col
	chip.radius = 22.0
	chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(chip)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rich_size(t)
	t.text = "[b]%s:[/b] %s" % [name, rule]
	h.add_child(t)
	return h


func _rich_size(t: RichTextLabel) -> void:
	for k: String in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		t.add_theme_font_size_override(k, Period.SMALL)


func _buy(id: StringName) -> void:
	var before: int = run.gold
	if not run.buy_day(id):
		_short_note(id)
		return
	Toast.show_text(self, "Bought. %d gold left." % run.gold if run.gold != before else "Done.")
	_refresh_keep_focus()


func _buy_keep() -> void:
	if not run.upgrade_keep():
		Toast.show_text(self, "You need %d more gold." % maxi(0, run.keep_price() - run.gold))
		return
	Toast.show_text(self, "Your shop sells %d-cost units from now on." % (run.keep_tier + 1))
	_refresh_keep_focus()


func _short_note(id: StringName) -> void:
	for b: DayBuy in run.ready_to_buy():
		if b.id == id and b.price > run.gold:
			Toast.show_text(self, "You need %d more gold." % (b.price - run.gold))
			return
	Toast.show_text(self, "You can't buy that today.")


func _refresh_keep_focus() -> void:
	refresh()
	await get_tree().process_frame
	restore_focus()


func restore_focus() -> void:
	_start.grab_focus()


## Buys where you pick something (Hire, Muster ...) open that building on the castle grounds.
func _open_castle_at(building: StringName) -> void:
	CastleGrounds.open_at = building
	Game.goto(Game.CASTLE)


func _open_castle() -> void:
	Game.goto(Game.CASTLE)


## A Ready to buy line: name and effect on the left, price on the right. As tall as its effect text.
class BuyRow extends PeriodButton:
	const W: float = 330.0
	const TEXT_W: float = W - 70.0
	var effect: String = ""
	var price: int = 0
	var short: bool = false

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(W, 60)

	func _ready() -> void:
		var lines: int = roundi(Period.BODY_FONT.get_multiline_string_size(effect, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, Period.SMALL).y / Period.BODY_FONT.get_height(Period.SMALL))
		custom_minimum_size.y = 34.0 + Period.BODY_FONT.get_height(Period.SMALL) * clampi(lines, 1, 3) + 4.0

	func _draw() -> void:
		if lit():
			draw_colored_polygon(Period.round_rect(Rect2(Vector2(-6, 0), size + Vector2(12, 0)), 6.0), Color(0.55, 0.36, 0.12, 0.15))
		# INK2 rather than a pale grey when you can't afford it: the price turns red to say so
		var ink: Color = Period.INK if not short else Period.INK2
		draw_string(Period.XBOLD_FONT, Vector2(4, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.RED_TEXT if lit() else ink)
		draw_multiline_string(Period.BODY_FONT, Vector2(4, 44), effect, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, Period.SMALL, 3, Period.INK2)
		Coin.paint(self, Vector2(size.x - 46, size.y * 0.5 - 2), 11.0, "", short)
		draw_string(Period.XBOLD_FONT, Vector2(size.x - 32, size.y * 0.5 + 5), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.GOLD_DARK if not short else Period.RED_TEXT)
		Period.dashed(self, Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(Period.INK3, 0.4), 3.0, 3.0, 1.0)
