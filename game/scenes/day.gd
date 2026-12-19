## The day screen: Greywall (gold ledger and Ready to buy) on the left, the advisor on the wall in
## the middle, Tonight on the right, Start night below it. The run map in the banner shows every night's
## kind; the dawn view shows the castle's state (cracks and smoke when Damaged, a breach when Breached).
extends Control

const MAX_BUY_ROWS: int = 3
## Day 1 of your first runs: only the most useful buys show, the rest waits for day 2.
const FIRST_DAY_ROWS: int = 2
const FIRST_DAY_RUNS: int = 2
## The advisor's plate on the wall (848 x 1232 scaled), its bottom 70 px behind the parapet.
const FIGURE_SIZE := Vector2(400, 581)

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
var _grade: ViewGrade
var _dawn_bubble: PeriodPanel
var _dawn_text: RichTextLabel
var _advisor_heart: HeartIcon
var _hearts_note: Label
## The advisor standing on the wall (her talk plate), or null when she has none.
var _figure: TextureRect
var _opened: String = ""   # r3tut: the buy Pacing opened today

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
	_grade = ViewGrade.new()
	_grade.mood = ViewGrade.Mood.DAWN
	add_child(_grade)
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
	_build_dawn_line()
	_opened = Pacing.visit_day(Game.profile, run)   # r3tut: today's new buy (one a day, two a run)
	refresh()
	restore_focus()
	DayTips.check(self)   # r3tut


## r3tut: a tip closed; the next one may be due.
func tips_next() -> void:
	DayTips.check(self)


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
	var from := Period.label("From the castle grounds", Period.CAPTION, Period.INK2, Period.ITALIC_FONT)
	from.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(from)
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
	var ledge := Parapet.new()
	if TalkPlate.has_plate(run.advisor):
		# Her talk plate, cut at the hips: she stands behind the parapet, so the stone hides the cut.
		_figure = TextureRect.new()
		_figure.texture = TalkPlate.texture(run.advisor, TalkPlate.face_for_dawn(dawn_mood(run)))
		_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_figure.size = FIGURE_SIZE
		_figure.position = Vector2(Parapet.LEFT + Parapet.WIDE * 0.5 - FIGURE_SIZE.x * 0.5, Parapet.TOP + 70.0 - FIGURE_SIZE.y)
		_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_figure)
		add_child(ledge)
	else:
		add_child(ledge)   # her medal rests on the wall
		var por := Portrait.new()
		por.radius = 130.0
		por.set_unit(d)
		por.position = Vector2(520, 520)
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


## A heroine on your board says a line at dawn (data/text/dawn_lines.json). Nothing when there's no file.
func _build_dawn_line() -> void:
	_dawn_bubble = PeriodPanel.new()
	_dawn_bubble.radius = 16.0
	_dawn_bubble.pad = Vector4(18, 10, 18, 12)
	_dawn_bubble.position = Vector2(820, 470)
	_dawn_bubble.custom_minimum_size = Vector2(300, 0)
	_dawn_bubble.visible = false
	_dawn_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dawn_bubble)
	_dawn_text = RichTextLabel.new()
	_dawn_text.bbcode_enabled = true
	_dawn_text.fit_content = true
	_dawn_text.scroll_active = false
	_dawn_text.custom_minimum_size = Vector2(264, 0)
	_dawn_text.add_theme_color_override("default_color", Period.INK)
	_rich_size(_dawn_text)
	_dawn_bubble.add_child(_dawn_text)


func refresh() -> void:
	_banner.number = run.night
	var pips: Array[NightBanner.Pip] = []
	var kinds: Array[StringName] = []
	var tips := PackedStringArray()
	for n: int in range(1, RunState.NIGHTS + 1):
		if n < run.night:
			pips.append(NightBanner.Pip.DONE)
		elif n == run.night:
			pips.append(NightBanner.Pip.NOW)
		else:
			pips.append(NightBanner.Pip.FUTURE)
		kinds.append(run.night_kind(n))
		tips.append(night_tip(run, n))
	_banner.pips = pips
	_banner.pip_kinds = kinds
	_banner.pip_tips = tips
	_banner.heroine_color = heroine_color(run)
	_banner.heroine_pip = run.heroine_night - 1
	_banner.line = "Night %d of 10" % run.night
	_plate.health = run.castle_health
	_plate.health_max = run.castle_max
	_grade.damage = ViewGrade.damage_for(run.castle_health, run.castle_max)
	var et_now: EnemyTypeData = run.enemy_type_for(run.night)
	_grade.banner_color = et_now.color if et_now != null and et_now.color != Color.WHITE else Color(Period.RED, 0.95)
	_gold.value = str(run.gold)
	# ledger (Interest only once you own it, so a 0 there never reads as a broken number)
	for c: Node in _ledger.get_children():
		c.queue_free()
	var rows: Array = [["Castle income", "castle_income", 1], ["Fights", "combat", 1], ["Spent", "spent", -1]]
	if run.has_interest or int(run.ledger.get("interest", 0)) != 0:
		rows.insert(1, ["Interest", "interest", 1])
	var total: int = 0
	for r: Array in rows:
		var amount: int = int(run.ledger.get(r[1], 0)) * int(r[2])
		total += amount
		_ledger_row(r[0], amount, false)
	_ledger_row("Total", total, true)
	_refresh_buys()
	_refresh_tonight()
	_refresh_hang_out()
	_refresh_dawn_line()
	_tip.text = "\"%s\"" % _todays_tip()


## True on day 1 of one of your first runs: a simpler day with fewer buys.
func first_day() -> bool:
	var prof: Profile = Game.profile
	return run.night == 1 and (prof == null or prof.runs_played < FIRST_DAY_RUNS)


func _refresh_buys() -> void:
	for c: Node in _buys.get_children():
		c.queue_free()
	var et: EnemyTypeData = run.enemy_type_for(run.night)
	var limit: int = FIRST_DAY_ROWS if first_day() else MAX_BUY_ROWS
	var shown: int = 0
	var more: int = 0
	for b: DayBuy in sorted_buys(run):
		# Only what you can use today; waits and full uses are on the castle grounds.
		if not b.can_buy and b.need_gold <= 0:
			continue
		if not Pacing.is_open(Game.profile, b.id):   # r3tut: opens on a later day
			continue
		if shown >= limit:
			more += 1
			continue
		shown += 1
		var note: String = ""
		var late: bool = not pays_back(run, b)
		if late:
			note = "Too late in the run to pay back."
		elif best_tonight(b, et):
			note = "Best tonight"
		_buy_row(b.display_name, b.effect_text, b.price, _buy.bind(b.id) if b.pick == &"" else _open_castle_at.bind(b.building), note, late)
		_buys.get_child(_buys.get_child_count() - 1).set_meta(&"buy_id", String(b.id))   # r3tut: for its tip
	if _buys.get_child_count() == 0:
		_buys.add_child(Period.label("Nothing to buy today.", Period.SMALL, Period.INK2, Period.ITALIC_FONT))
	if first_day() and shown > 0:
		var d: UnitData = Game.content.unit_by_id(run.advisor)
		var say := Period.label("%s: \"Start with one of these. The rest can wait until tomorrow.\"" % (d.short_name if d != null else "Your advisor"), Period.SMALL, Period.BLUE, Period.ITALIC_FONT)
		say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		say.custom_minimum_size.x = BuyRow.W
		_buys.add_child(say)
	var all := LinkRow.new()
	all.text = ("%d more. See all in the castle grounds." % more) if more > 0 else "See all in the castle grounds."
	all.pressed.connect(_open_castle)
	_buys.add_child(all)


func _refresh_tonight() -> void:
	for c: Node in _tonight.get_children():
		c.queue_free()
	var head := Period.label(_night_head(run, run.night), Period.SMALL, Period.INK2)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = 330
	_tonight.add_child(head)
	var et: EnemyTypeData = run.enemy_type_for(run.night)
	if et != null:
		_tonight.add_child(_rule_row(et.display_name, et.rule_text, et.color if et.color != Color.WHITE else Period.RED))
	for m: NightModifierData in run.modifiers_for(run.night):
		_tonight.add_child(_rule_row(m.display_name, m.rule_text, heroine_color(run) if m.heroine != &"" else Period.BLUE))
	var tg: GearData = CastleGear.elite_piece(run, run.night)
	if tg != null:
		_tonight.add_child(_rule_row("Gear", "Tonight's elite carries %s. Win his fight to take it." % CastleGear.a_name(tg), Period.GOLD_DARK))
	var ahead: int = CastleBuys.scout_nights(run)
	# Watchtower level 3 shows the whole run: the lines get smaller so they fit the panel.
	var small: bool = ahead > 4 and RunState.NIGHTS - run.night > 4
	if ahead > 0 and run.night < RunState.NIGHTS:
		_tonight.add_child(_section("Ahead (Watchtower)"))
		for n: int in range(run.night + 1, mini(RunState.NIGHTS, run.night + ahead) + 1):
			var net: EnemyTypeData = run.enemy_type_for(n)
			var mods: PackedStringArray = []
			for m: NightModifierData in run.modifiers_for(n):
				mods.append(m.display_name)
			var line: String = "Night %d: %s" % [n, net.display_name if net != null else "?"]
			var ng: GearData = CastleGear.elite_piece(run, n)
			if ng != null:
				line += ", carrying %s" % CastleGear.a_name(ng)
			if not mods.is_empty():
				line += ", with " + " and ".join(mods)
			var al := Period.label(line, Period.CAPTION if small else Period.SMALL, Period.INK2)
			al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			al.custom_minimum_size.x = 320
			_tonight.add_child(al)
	_tonight.add_child(HSeparator.new())
	var team := RichTextLabel.new()
	team.bbcode_enabled = true
	team.fit_content = true
	team.scroll_active = false
	_rich_size(team)
	team.text = "[b]Team size:[/b] " + team_line(run)
	_tonight.add_child(team)
	var foot := Period.label(goal_line(run), Period.SMALL, Period.INK2, Period.ITALIC_FONT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.custom_minimum_size.x = 330
	_tonight.add_child(foot)


func _refresh_dawn_line() -> void:
	var ids: Array[StringName] = []
	for h: Variant in run.board:
		var o: OwnedUnit = run.board[h]
		if o != null and Bond.is_heroine(o.data.id) and not ids.has(o.data.id):
			ids.append(o.data.id)
	var mood: String = dawn_mood(run)
	if _figure != null:
		var t: Texture2D = TalkPlate.texture(run.advisor, TalkPlate.face_for_dawn(mood))
		if t != null:
			_figure.texture = t
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(run.night) ^ hash(run.run_seed)
	# The dawn after her night, the advisor talks with you, won or lost, whether she fought or not.
	var after_hers: bool = run.is_dawn_after_heroine_night()
	if after_hers:
		ids.clear()
		ids.append(run.advisor)
	var l: Dictionary = StoryText.dawn_line(ids, mood, rng)
	_dawn_bubble.visible = not l.is_empty() or after_hers
	_dawn_text.text = ""
	if not l.is_empty():
		var d: UnitData = Game.content.unit_by_id(StringName(String(l["who"])))
		_dawn_text.text = "[b]%s:[/b] [i]\"%s\"[/i]" % [d.short_name if d != null else String(l["who"]), String(l["line"])]
	if after_hers:
		if _dawn_text.text != "":
			_dawn_text.text += "\n"
		_dawn_text.text += "[color=#%s]%s[/color]" % [Color("a02a44").to_html(false), heroine_bond_line(run)]


## The writer's moods for the dawn, first match wins: breached (castle low), heavy_loss (10+ lost last
## night), clean (no fight lost last night), else plain. Picks the dawn line and the advisor's face.
static func dawn_mood(r: RunState) -> String:
	var last: Dictionary = r.night_log[-1] if not r.night_log.is_empty() else {}
	if ViewGrade.damage_for(r.castle_health, r.castle_max) == ViewGrade.Damage.BREACHED:
		return "breached"
	if int(last.get("castle_start", 0)) - int(last.get("castle_end", 0)) >= 10:
		return "heavy_loss"
	if not last.is_empty() and int(last.get("losses", 0)) == 0:
		return "clean"
	return "plain"


## The day screen's line on the dawn after the advisor's night: "Isolde likes you a bit more after her
## night. (+2 bond)"
static func heroine_bond_line(r: RunState) -> String:
	var d: UnitData = Game.content.unit_by_id(r.advisor)
	return "%s likes you a bit more after her night. (+%d bond)" % [d.short_name if d != null else String(r.advisor), RunState.HEROINE_NIGHT_BOND]


# ---------------------------------------------------------------- rules for what the screen shows

## Ready to buy, most useful first: the Camp order that fits tonight's enemy type, Upgrade Keep, other
## night buys, buys that happen now, then run buys. Run buys that can't pay back any more go last.
static func sorted_buys(r: RunState) -> Array[DayBuy]:
	var et: EnemyTypeData = r.enemy_type_for(r.night)
	var list: Array[DayBuy] = r.ready_to_buy()
	var keyed: Array = []
	for i: int in list.size():
		var b: DayBuy = list[i]
		var rank: int = 4
		if not pays_back(r, b):
			rank = 6
		elif best_tonight(b, et):
			rank = 0
		elif b.id == &"upgrade_keep":
			rank = 1
		elif b.kind == &"night":
			rank = 2
		elif b.kind == &"now":
			rank = 3
		keyed.append([rank, i, b])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[DayBuy] = []
	for k: Array in keyed:
		out.append(k[2])
	return out


## A Camp order whose text says it's best against tonight's enemy type.
static func best_tonight(b: DayBuy, et: EnemyTypeData) -> bool:
	return et != null and b.kind == &"night" and b.effect_text.contains("Best against %s" % et.display_name)


## Savings and Interest pay gold at the start of each night that's left. False when the nights left can't
## give back their price (rule 9: no buy that's useless late in the run without saying so).
static func pays_back(r: RunState, b: DayBuy) -> bool:
	var nights_left: int = RunState.NIGHTS - r.night + 1
	match b.id:
		&"savings":
			return nights_left * CastleBuys.SAVINGS_GOLD >= b.price
		&"interest":
			return nights_left * 3 >= b.price
	return true


## "3 units on the board tonight, 4 from night 2."
static func team_line(r: RunState) -> String:
	var now: int = r.team_size()
	var base: int = r.team_size_for(r.night)
	for n: int in range(r.night + 1, RunState.NIGHTS + 1):
		var t: int = r.team_size_for(n)
		if t > base:
			return "%d units on the board tonight, %d from night %d." % [now, maxi(t, now), n]
	return "%d units on the board tonight." % now


## The run's goal, and what's next.
static func goal_line(r: RunState) -> String:
	var goal: String = "Hold the castle for 10 nights. If castle health hits 0, the run ends."
	if r.night < 5:
		return goal + " Night 5 ends with a boss."
	if r.night < RunState.NIGHTS:
		return "Hold the castle for 10 nights. Night 10 is the last night."
	return "This is the last night. Hold it and the run is won."


static func kind_words(kind: StringName) -> String:
	match kind:
		&"calm":
			return "a calm night"
		&"hard":
			return "a hard night"
		&"boss":
			return "a boss night"
		&"final":
			return "the last night, against Malgrave"
	return "a normal night"


## "Night 8: a hard night with 2 night modifiers."
static func night_tip(r: RunState, n: int) -> String:
	var t: String = "Night %d: %s" % [n, kind_words(r.night_kind(n))]
	var mods: int = r.modifiers_for(n).size()
	if mods > 0:
		t += " with %d night modifier%s" % [mods, "" if mods == 1 else "s"]
	if n < r.night:
		t += ". You held it"
	var hn: NightModifierData = r.heroine_mod(n)
	if hn != null:
		var d: UnitData = Game.content.unit_by_id(hn.heroine)
		t += ". It's %s's night: %s" % [d.short_name if d != null else String(hn.heroine), hn.display_name]
	return t + "."


## The advisor's house color (her heroine night shows in it).
static func heroine_color(r: RunState) -> Color:
	var d: UnitData = Game.content.unit_by_id(r.advisor)
	return d.color if d != null else Period.GOLD


func _night_head(r: RunState, n: int) -> String:
	return "Night %d: %s, with %d fights." % [n, kind_words(r.night_kind(n)), r.fights_in_night(n)]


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


func _buy_row(name: String, effect: String, price: int, cb: Callable, note: String = "", late: bool = false) -> void:
	var b := BuyRow.new()
	b.text = name
	b.effect = effect
	b.price = price
	b.note = note
	b.late = late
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
	AudioDirector.cue(&"gold")
	Toast.show_text(self, "Bought. %d gold left." % run.gold if run.gold != before else "Done.")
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
	## "Best tonight" (gold) or "Too late in the run to pay back." (red, row dimmed).
	var note: String = ""
	var late: bool = false

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(W, 60)

	func _ready() -> void:
		var lines: int = roundi(Period.BODY_FONT.get_multiline_string_size(effect, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, Period.SMALL).y / Period.BODY_FONT.get_height(Period.SMALL))
		custom_minimum_size.y = 34.0 + Period.BODY_FONT.get_height(Period.SMALL) * clampi(lines, 1, 3) + 4.0 + (20.0 if late else 0.0)

	func _draw() -> void:
		if lit():
			draw_colored_polygon(Period.round_rect(Rect2(Vector2(-6, 0), size + Vector2(12, 0)), 6.0), Color(0.55, 0.36, 0.12, 0.15))
		# INK2 rather than a pale grey when you can't afford it: the price turns red to say so
		var ink: Color = Period.INK if not short and not late else Period.INK2
		draw_string(Period.XBOLD_FONT, Vector2(4, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.RED_TEXT if lit() else ink)
		if note != "" and not late:
			var nw: float = Period.XBOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL).x
			var tag := Rect2(Vector2(nw + 12, 6), Vector2(Period.BOLD_FONT.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION).x + 14, 22))
			draw_colored_polygon(Period.round_rect(tag, 8.0), Color(Period.GOLD, 0.55))
			draw_string(Period.BOLD_FONT, tag.position + Vector2(7, 16), note, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION, Period.INK)
		draw_multiline_string(Period.BODY_FONT, Vector2(4, 44), effect, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, Period.SMALL, 3, Period.INK2 if not late else Period.INK3)
		if late:
			draw_string(Period.BOLD_FONT, Vector2(4, size.y - 8), note, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.CAPTION, Period.RED_TEXT)
		# can't afford: still the gold coin, the price turns red (no grey coin: there's only one money)
		Coin.paint(self, Vector2(size.x - 46, size.y * 0.5 - 2), 11.0, "", false)
		draw_string(Period.XBOLD_FONT, Vector2(size.x - 32, size.y * 0.5 + 5), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.GOLD_DARK if not short else Period.RED_TEXT)
		Period.dashed(self, Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(Period.INK3, 0.4), 3.0, 3.0, 1.0)


## "See all in the castle grounds.": an italic line you can click, red when focused.
class LinkRow extends PeriodButton:
	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(BuyRow.W, 32)

	func _draw() -> void:
		if lit():
			draw_colored_polygon(Period.round_rect(Rect2(Vector2(-6, 0), size + Vector2(12, 0)), 6.0), Color(0.55, 0.36, 0.12, 0.15))
		draw_string(Period.ITALIC_FONT, Vector2(4, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.RED_TEXT if lit() else Period.BLUE)
		draw_string(Period.XBOLD_FONT, Vector2(size.x - 22, 22), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, Period.SMALL, Period.RED_TEXT if lit() else Period.BLUE)


## A stretch of the wall's parapet in front of the advisor, so she stands behind the wall on the wall walk
## instead of floating. Painted in the warm stone of the view, with coping stones on top, moss, and soft
## shaded ends. Its top stays put and its bottom follows the screen's bottom edge on every aspect ratio.
class Parapet extends Control:
	const TOP: float = 800.0
	const LEFT: float = 425.0
	const WIDE: float = 480.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		anchor_top = 0.0
		anchor_bottom = 1.0
		offset_left = LEFT
		offset_right = LEFT + WIDE
		offset_top = TOP
		offset_bottom = 0.0

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		var w: float = size.x
		var h: float = size.y
		var mortar := Color("4a3f36")
		# shadow the wall throws on her
		draw_polygon(PackedVector2Array([Vector2(0, -26), Vector2(w, -26), Vector2(w, 4), Vector2(0, 4)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35)]))
		draw_rect(Rect2(0, 14, w, h - 14), mortar)
		# stone blocks in rows, each a little different
		var y: float = 18.0
		var row: int = 0
		while y < h:
			var rh: float = 30.0 + rng.randf_range(-3.0, 5.0)
			var x: float = -rng.randf_range(10.0, 50.0) if row % 2 == 0 else -rng.randf_range(40.0, 80.0)
			while x < w:
				var bw: float = rng.randf_range(62.0, 104.0)
				var shade: float = rng.randf_range(-0.1, 0.06) - minf(0.35, (y / maxf(1.0, h)) * 0.35)
				var base := Color("857868").lightened(maxf(0.0, shade)).darkened(maxf(0.0, -shade))
				var x0: float = maxf(x + 2.0, 0.0)
				var x1: float = minf(x + bw - 2.0, w)
				x += bw
				if x1 - x0 < 6.0:
					continue
				var r := Rect2(x0, y + 2, x1 - x0, rh - 4)
				draw_colored_polygon(Period.round_rect(r, 4.0), base)
				draw_line(r.position + Vector2(3, 2), Vector2(r.end.x - 3, r.position.y + 2), Color(1, 0.96, 0.88, 0.22), 2.0)
				draw_line(Vector2(r.position.x + 3, r.end.y - 1), r.end - Vector2(3, 1), Color(0, 0, 0, 0.18), 2.0)
			y += rh
			row += 1
		# coping stones on top, slightly wider than the wall
		var cop := Rect2(-8, 0, w + 16, 22)
		draw_colored_polygon(Period.round_rect(cop.grow(2.0), 6.0), Color("3a3029"))
		draw_colored_polygon(Period.round_rect(cop, 5.0), Color("9c8f7c"))
		draw_line(Vector2(cop.position.x + 6, 3), Vector2(cop.end.x - 6, 3), Color(1, 0.97, 0.9, 0.4), 2.0)
		var cx: float = cop.position.x + 70.0
		while cx < cop.end.x - 20.0:
			draw_line(Vector2(cx, 2), Vector2(cx, 20), Color(0.2, 0.16, 0.13, 0.55), 2.0)
			cx += rng.randf_range(80.0, 130.0)
		# moss along the top
		for i: int in 7:
			var m := Vector2(rng.randf_range(10.0, w - 10.0), rng.randf_range(16.0, 30.0))
			draw_circle(m, rng.randf_range(5.0, 11.0), Color(0.55, 0.52, 0.2, 0.55))
			draw_circle(m + Vector2(4, -2), rng.randf_range(3.0, 6.0), Color(0.7, 0.62, 0.26, 0.45))
		# the ends fade into shade, so it sits in the view instead of being cut off
		for side: int in 2:
			var x0: float = 0.0 if side == 0 else w - 46.0
			var c0 := Color(0.12, 0.09, 0.07, 0.55 if side == 0 else 0.0)
			var c1 := Color(0.12, 0.09, 0.07, 0.0 if side == 0 else 0.55)
			draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 46, 0), Vector2(x0 + 46, h), Vector2(x0, h)]), PackedColorArray([c0, c1, c1, c0]))
