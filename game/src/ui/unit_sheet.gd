## The right side of the night screen: the hovered unit's sheet, or the battle tally during a fight.
## Pass OwnedUnit, CombatUnit or UnitData to show_unit(); call show_tally() each frame of a fight.
class_name UnitSheet
extends PeriodPanel

enum TallyMode { DEALT, TAKEN, HEALED }

## The Gear row's "Move it" was pressed on your unit (OwnedUnit) in prep.
signal gear_move(unit: OwnedUnit)

var config: FightConfig
var tally_mode: TallyMode = TallyMode.DEALT

var _portrait: Portrait
var _ribbon: Ribbon
var _body: VBoxContainer
var _seal: Control
var _tally_rows: VBoxContainer
var _tally_scroll: ScrollContainer
var _top: Control
var _tally_foot: Label
var _tabs: Array[IronButton] = []
var _mode: StringName = &""
var _sim_last: CombatSim


func _init() -> void:
	shape = Shape.CARD
	pad = Vector4(22, 0, 22, 18)
	custom_minimum_size = Vector2(320, 640)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	super._ready()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 150)
	v.add_child(top)
	_top = top
	_portrait = Portrait.new()
	_portrait.radius = 66.0
	_portrait.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_portrait.position = Vector2(-71, -40)
	top.add_child(_portrait)
	_seal = _SwordSeal.new()
	_seal.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_seal.position = Vector2(-71, -40)
	_seal.size = Vector2(142, 142)
	top.add_child(_seal)
	_ribbon = Ribbon.new()
	_ribbon.font_size = 30
	_ribbon.width = 270.0
	_ribbon.custom_minimum_size = Vector2(0, 62)
	v.add_child(_ribbon)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)
	show_empty()


func _clear() -> void:
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_tabs.clear()
	_tally_rows = null
	_tally_scroll = null
	if _top != null:
		_top.custom_minimum_size.y = 150


func show_empty() -> void:
	_mode = &"empty"
	_clear()
	_portrait.visible = true
	_seal.visible = false
	_portrait.set_unit_blank()
	_ribbon.text = "Your team"
	_ribbon.blue = true
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)   # the ribbon's tails hang below its box
	_body.add_child(gap)
	var l := Period.label("Point at a unit on the board, the bench or in the shop to see its sheet here.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(l)
	var game: Node = get_node_or_null("/root/Game") if is_inside_tree() else null
	_next_fight(game.get("night") as NightState if game != null else null)


## The empty sheet in prep: what the next fight brings and what losing it costs the castle.
func _next_fight(ns: NightState) -> void:
	if ns == null or ns.run == null or ns.is_over():
		return
	var wave: Array[UnitPlacement] = ns.ghost_wave()
	if wave.is_empty():
		return
	_body.add_child(HSeparator.new())
	var h := Period.title_label("Next fight", Period.BODY, Period.RED_TEXT)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(h)
	var et: EnemyTypeData = ns.run.enemy_type_for(ns.run.night)
	var foe: String = et.display_name if et != null else "Enemies"
	var count: String = "%d enemies" % wave.size()
	if ns.is_boss_fight():
		var boss: UnitData = ns.run.boss_for(ns.run.night)
		count = "%s and %d more" % [boss.short_name, wave.size() - 1] if boss != null else count
	elif ns.is_elite_fight():
		count += ", one of them elite"
	_body.add_child(_rich("[b]%s:[/b] %s." % [foe, count]))
	if et != null and et.rule_text != "":
		_body.add_child(_rich(et.rule_text, Period.INK2))
	var g: GearData = CastleGear.elite_piece(ns.run, ns.run.night) if CastleGear.carrier_fight(ns) else null
	if g != null:
		_body.add_child(_rich("The elite carries %s. Win this fight to take it." % CastleGear.a_name(g), Period.GOLD_DARK))
	_body.add_child(_rich("If you lose, your castle takes up to [b]%d damage[/b]." % ns.at_stake()))


func _rich(text: String, col: Color = Period.INK) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.add_theme_font_size_override("normal_font_size", Period.SMALL)
	t.add_theme_font_size_override("bold_font_size", Period.SMALL)
	t.add_theme_color_override("default_color", col)
	t.text = text
	return t


## unit: OwnedUnit, CombatUnit, UnitPlacement (a ghost in prep) or UnitData. board_traits:
## NightState.active_traits() (may be empty). held: a piece of gear you hold over this unit (the sheet shows
## the change first), or null.
func show_unit(unit: Variant, board_traits: Array[Dictionary] = [], held: GearData = null) -> void:
	var d: UnitData = null
	var star: int = 1
	var hp_now: int = -1
	if unit is UnitData:
		d = unit
	elif unit is CombatUnit:
		var cu: CombatUnit = unit
		d = cu.data
		star = cu.star
		hp_now = cu.hp
	elif unit != null and unit.get("data") is UnitData:
		d = unit.get("data")
		star = int(unit.get("star"))
	if d == null:
		show_empty()
		return
	_mode = &"unit"
	_clear()
	_portrait.visible = true
	_seal.visible = false
	_portrait.set_unit(d)
	_portrait.ring = Color("3a6ab8") if not d.is_enemy else Color("b83a2c")
	_ribbon.text = d.short_name
	_ribbon.blue = false
	# the full name under the ribbon (GDD section 5: short names everywhere else)
	if d.full_name != "" and d.full_name != d.short_name:
		var fn := Period.label(d.full_name, Period.SMALL, Period.INK2, Period.ITALIC_FONT)
		fn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fn.name = "FullName"
		_body.add_child(fn)
	# stars, price, role
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(Period.label("★".repeat(star) + "☆".repeat(maxi(0, 3 - star)), Period.SMALL, Color("8a6a2a"), Period.BOLD_FONT))
	if not d.is_enemy:
		row.add_child(PriceTag.make(d.cost, Period.SMALL))
	row.add_child(Period.label(Period.role_name(d.role), Period.SMALL, Period.INK2, Period.BOLD_FONT))
	_body.add_child(row)
	# trait chips
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 10)
	for t: TraitData in d.traits:
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 3)
		chip.add_child(TraitBadge.make(t, false, true))
		chip.add_child(Period.label(t.display_name, Period.SMALL, Period.INK, Period.XBOLD_FONT))
		chips.add_child(chip)
	_body.add_child(chips)
	# stats
	if config != null:
		var st: Dictionary = Period.unit_stats(config, d, star)
		var discs := HBoxContainer.new()
		discs.alignment = BoxContainer.ALIGNMENT_CENTER
		discs.add_theme_constant_override("separation", 10)
		var hp_text: String = str(st["health"]) if hp_now < 0 else str(hp_now)
		discs.add_child(StatDisc.new(hp_text, "Health"))
		discs.add_child(StatDisc.new(str(st["attack"]), "Attack"))
		discs.add_child(StatDisc.new(str(st["range"]), "Range"))
		_body.add_child(discs)
	# gear (one piece per unit): the change first while you hold a piece over her, then the Gear row
	if held != null and unit is OwnedUnit:
		_body.add_child(held_row(held, unit as OwnedUnit))
	var g: GearData = gear_of(unit)
	if g != null:
		var grow: Control = gear_row(g, unit)
		_body.add_child(grow)
		var mv: Button = grow.get_node_or_null("Move") as Button
		if mv != null:
			mv.pressed.connect(func() -> void: gear_move.emit(unit as OwnedUnit))
	# ability
	if d.ability != null:
		_body.add_child(HSeparator.new())
		_body.add_child(Period.title_label(d.ability.display_name, Period.BODY, Period.INK))
		var at := Period.label(d.ability.text, Period.SMALL, Period.INK)
		at.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(at)
		if config != null:
			var mana: int = config.base_mana_max[clampi(d.cost, 1, 5) - 1]
			_body.add_child(Period.label("Needs %d mana" % mana, Period.SMALL, Period.BLUE, Period.XBOLD_FONT))
	# how close she is to the next star (your own units)
	var ns: NightState = _night()
	if ns != null and not d.is_enemy and unit != null and not (unit is UnitData) and not (unit is CombatUnit) and star < 3:
		var have: int = ns.run._copies(d, star).size()
		_body.add_child(_star_line(d, star, have))
	# traits on your board
	if not board_traits.is_empty() and not d.traits.is_empty():
		_body.add_child(HSeparator.new())
		var h := Period.title_label("Traits on your board", Period.BODY, Period.RED_TEXT)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(h)
		for t: TraitData in d.traits:
			var count: int = _count_of(board_traits, t)
			_body.add_child(_trait_bar(t, count, count))


## The piece of gear an OwnedUnit, CombatUnit or UnitPlacement wears, or null.
static func gear_of(unit: Variant) -> GearData:
	var o: Object = unit as Object
	if o == null or unit is UnitData:
		return null
	var id: Variant = o.get("gear")
	return GearSet.find(StringName(id)) if id is StringName else null


## The rule as said of a man (the elites): "His first hit ...".
static func rule_for_him(text: String) -> String:
	var t: String = text
	for pair: Array in [["Her ", "His "], [" her first", " his first"], ["She ", "He "], [" she ", " he "],
			[" her mana", " his mana"], ["attack her", "attack him"], ["pick her", "pick him"],
			["next to her", "next to him"], ["nearest her", "nearest him"], [" her ", " his "]]:
		t = t.replace(pair[0], pair[1])
	return t


## The Gear row: the badge, the piece's name and rule, and where it came from. On your unit in prep a
## "Move it" button picks the piece up; on a ghost elite: "Win this fight to take it."
static func gear_row(g: GearData, unit: Variant = null) -> Control:
	var box := VBoxContainer.new()
	box.name = "GearRow"
	box.add_theme_constant_override("separation", 2)
	box.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var b := GearBadge.make(g, 18.0)
	b.lit = unit is UnitPlacement
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	var enemy: bool = unit is UnitPlacement or (unit is CombatUnit and (unit as CombatUnit).side == CombatUnit.Team.ENEMY)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("normal_font_size", Period.CAPTION)
	t.add_theme_font_size_override("bold_font_size", Period.SMALL)
	t.add_theme_font_override("bold_font", Period.XBOLD_FONT)
	t.add_theme_color_override("default_color", Period.INK)
	t.text = "[b]Gear: %s[/b]\n%s" % [g.display_name, rule_for_him(g.text) if enemy else g.text]
	row.add_child(t)
	box.add_child(row)
	var foot: String = ""
	var col: Color = Period.INK2
	if unit is UnitPlacement:
		foot = "Win this fight to take it."
		col = Period.GOLD_DARK
	elif unit is OwnedUnit:
		foot = CastleGear.origin_line(g, (unit as OwnedUnit).gear_night)
	if foot != "":
		var l := Period.label(foot, Period.CAPTION, col, Period.ITALIC_FONT if col == Period.INK2 else Period.XBOLD_FONT)
		l.name = "Origin"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	if unit is OwnedUnit and _prep_now():
		var mv := IronButton.new()
		mv.name = "Move"
		mv.text = "Move it"
		mv.font_size = Period.CAPTION
		mv.custom_minimum_size = Vector2(110, 34)
		mv.size_flags_horizontal = Control.SIZE_SHRINK_END
		box.add_child(mv)
	return box


## While you hold a piece over one of your units: what changes ("First hit: no stun → a 1.5 s stun"),
## or "Swaps with the Brute's chain." when she wears one.
static func held_row(held: GearData, o: OwnedUnit) -> Control:
	var text: String = "With the %s: %s" % [held.display_name, held.change_text]
	var worn: GearData = GearSet.find(o.gear)
	if worn != null and worn.id != held.id:
		text += "\nSwaps with the %s." % worn.display_name
	elif worn != null:
		text = "She wears the %s." % held.display_name
	var l := Period.label(text, Period.SMALL, Period.GOLD_DARK, Period.XBOLD_FONT)
	l.name = "HeldRow"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## True in prep (Game.night set, no fight running): the "Move it" button only shows then.
static func _prep_now() -> bool:
	var ml: MainLoop = Engine.get_main_loop()
	var game: Node = (ml as SceneTree).root.get_node_or_null("Game") if ml is SceneTree else null
	var ns: NightState = game.get("night") as NightState if game != null else null
	return ns != null and ns.can_change_gear()


## A unit in the shop: her sheet, how many copies you have toward a star, and what her traits would
## become if you bought her and put her on the board ("Knight 2 → 3").
func show_shop_unit(d: UnitData, ns: NightState) -> void:
	show_unit(d)
	if d == null or ns == null or ns.run == null:
		return
	var have: int = ns.run._copies(d, 1).size()
	_body.add_child(_star_line(d, 1, have, true))
	if d.traits.is_empty():
		return
	var board_traits: Array[Dictionary] = ns.active_traits()
	var on_board: bool = false
	for h: int in ns.run.board:
		if (ns.run.board[h] as OwnedUnit).data.id == d.id:
			on_board = true
	_body.add_child(HSeparator.new())
	var head: String = "If you buy %s and put %s on the board" % [d.object_pronoun(), d.object_pronoun()]
	var hl := Period.title_label(head, Period.BODY, Period.RED_TEXT)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(hl)
	if on_board:
		var same := Period.label("%s is already on your board, so the traits stay the same." % d.short_name, Period.SMALL, Period.INK2, Period.ITALIC_FONT)
		same.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(same)
	for t: TraitData in d.traits:
		var now: int = _count_of(board_traits, t)
		_body.add_child(_trait_bar(t, now, now if on_board else now + 1))


## "Buy 1 more Kes to make a 2-star Kes." (the third copy joins the other two).
func _star_line(d: UnitData, star: int, have: int, shop: bool = false) -> Control:
	var need: int = 3 - have - (1 if shop else 0)
	var nm: String = d.short_name
	var text: String
	var col: Color = Period.INK2
	if star >= 3:
		text = "%s is at 3 stars, the most there is." % nm
	elif shop and need <= 0:
		text = "Buying this %s makes a %d-star %s." % [nm, star + 1, nm]
		col = Period.GOLD_DARK
	elif need <= 0:
		text = "This %s joins the others into a %d-star %s." % [nm, star + 1, nm]
	elif star == 1:
		text = "Get %d more %s to make a %d-star %s." % [need, nm, star + 1, nm]
	else:
		text = "Get %d more %d-star %s to make a %d-star %s." % [need, star, nm, star + 1, nm]
	if shop and have == 0:
		text += " Three of the same unit join into one stronger unit."
	var l := Period.label(text, Period.SMALL, col, Period.BOLD_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _count_of(board_traits: Array[Dictionary], t: TraitData) -> int:
	for e: Dictionary in board_traits:
		var et: TraitData = e["trait"]
		if et.id == t.id:
			return int(e["count"])
	return 0


func _night() -> NightState:
	var game: Node = get_node_or_null("/root/Game") if is_inside_tree() else null
	return game.get("night") as NightState if game != null else null


## One trait row: badge, name, the steps as pips and "2/4" (now == after), or "2 → 3" with the pips
## showing the count after the buy and a note when that turns on a step.
func _trait_bar(t: TraitData, now: int, after: int) -> Control:
	var next: int = t.tiers[t.tiers.size() - 1] if not t.tiers.is_empty() else 1
	for tier: int in t.tiers:
		if after < tier:
			next = tier
			break
	var gains: bool = after != now and t.tier_for(after) > t.tier_for(now)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(TraitBadge.make(t, after == 0, true))
	var n := Period.label(t.display_name, Period.SMALL, Period.INK, Period.XBOLD_FONT)
	n.custom_minimum_size.x = 96
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(n)
	var bar := _Pips.new()
	bar.filled = after
	bar.before = now
	bar.total = next
	bar.color = t.color
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	var num: String = "%d/%d" % [now, next] if now == after else "%d → %d" % [now, after]
	row.add_child(Period.label(num, Period.SMALL, Period.INK if now != after else Period.INK2, Period.XBOLD_FONT))
	v.add_child(row)
	if gains:
		var what: String = "turns on" if t.tier_for(now) < 0 else "gets stronger"
		var g := Period.label("%s %s at %d." % [t.display_name, what, t.tiers[t.tier_for(after)]], Period.CAPTION, t.color.darkened(0.35), Period.XBOLD_FONT)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(g)
	return v


## During a fight: who dealt, took or healed the most. sim.units holds both teams.
func show_tally(sim: CombatSim) -> void:
	if _mode != &"tally":
		_mode = &"tally"
		_clear()
		_portrait.visible = false
		_seal.visible = true
		_ribbon.text = "Battle tally"
		_ribbon.blue = false
		var tabs := HBoxContainer.new()
		tabs.alignment = BoxContainer.ALIGNMENT_CENTER
		tabs.add_theme_constant_override("separation", 2)
		var names: Array[String] = ["Dealt", "Taken", "Healed"]
		for i: int in names.size():
			var b := IronButton.new()
			b.text = names[i]
			b.font_size = Period.CAPTION
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.button_pressed = i == tally_mode
			b.custom_minimum_size = Vector2(80, 36)
			b.pressed.connect(_set_tally_mode.bind(i))
			tabs.add_child(b)
			_tabs.append(b)
		ButtonPrompt.attach(_tabs[0], &"tab_prev")
		ButtonPrompt.attach(_tabs[_tabs.size() - 1], &"tab_next", false, true)
		_body.add_child(tabs)
		# Every unit of your team gets a row (up to 9 with Battle plan); the list scrolls if it must.
		_tally_scroll = ScrollContainer.new()
		_tally_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tally_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_tally_scroll.custom_minimum_size = Vector2(0, 120)
		_body.add_child(_tally_scroll)
		_tally_rows = VBoxContainer.new()
		_tally_rows.add_theme_constant_override("separation", 6)
		_tally_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tally_scroll.add_child(_tally_rows)
		_body.add_child(HSeparator.new())
		_tally_foot = Period.label("", Period.SMALL, Period.INK2)
		_tally_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(_tally_foot)
	_sim_last = sim
	_fill_tally(sim)


## LT / RT (or Q / W) step through Dealt, Taken and Healed while the tally shows.
func _unhandled_input(e: InputEvent) -> void:
	if _mode != &"tally" or not is_visible_in_tree():
		return
	if ButtonPrompt.pressed(e, &"tab_next"):
		cycle_tab(1)
	elif ButtonPrompt.pressed(e, &"tab_prev"):
		cycle_tab(-1)
	else:
		return
	get_viewport().set_input_as_handled()


func cycle_tab(step: int) -> void:
	_set_tally_mode(wrapi(int(tally_mode) + step, 0, 3))


func _set_tally_mode(i: int) -> void:
	tally_mode = i as TallyMode
	for j: int in _tabs.size():
		_tabs[j].set_pressed_no_signal(j == i)
		_tabs[j].queue_redraw()
	if _sim_last != null and _tally_rows != null:
		_fill_tally(_sim_last)


## What a unit scores on a tally tab.
static func tally_value(u: CombatUnit, m: TallyMode) -> int:
	match m:
		TallyMode.TAKEN:
			return u.damage_taken
		TallyMode.HEALED:
			return u.healing_done
	return u.damage_dealt


## Where a unit started, in one word, to tell copies of one unit apart: "front" or "back" when
## the copies stand in different rows, else "left", "middle" or "right".
static func place_hint(hex: int, twins: Array[int]) -> String:
	if hex == Hex.INVALID:
		return ""
	var c: Vector2i = Hex.cell(hex)
	var front: bool = c.y <= Hex.PLAYER_FIRST_ROW + 1
	for t: int in twins:
		if t != hex and t != Hex.INVALID and (Hex.cell(t).y <= Hex.PLAYER_FIRST_ROW + 1) != front:
			return "front" if front else "back"
	if c.x < 3:
		return "left"
	if c.x > 3:
		return "right"
	return "middle"


func _fill_tally(sim: CombatSim) -> void:
	var mine: Array[CombatUnit] = []
	var foes_left: int = 0
	var foes: int = 0
	var standing: int = 0
	for u: CombatUnit in sim.units:
		if u.side == CombatUnit.Team.PLAYER:
			mine.append(u)
			if u.alive:
				standing += 1
		else:
			foes += 1
			if u.alive:
				foes_left += 1
	var m: TallyMode = tally_mode
	mine.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool:
		var va: int = tally_value(a, m)
		var vb: int = tally_value(b, m)
		return va > vb if va != vb else a.id < b.id)
	var total: int = 0
	var twins: Dictionary = {}   # "id:star" -> start hexes of the copies
	for u: CombatUnit in mine:
		total += tally_value(u, m)
		var k: String = "%s:%d" % [u.data.id, u.star]
		if not twins.has(k):
			twins[k] = [] as Array[int]
		(twins[k] as Array[int]).append(u.start_hex)
	# Big teams: smaller rows, and the seal makes room.
	var compact: bool = mine.size() > 5
	_top.custom_minimum_size.y = 40 if compact else 150
	_seal.visible = not compact
	while _tally_rows.get_child_count() < mine.size():
		_tally_rows.add_child(_TallyRow.new())
	_tally_rows.add_theme_constant_override("separation", 2 if compact else 6)
	for i: int in _tally_rows.get_child_count():
		var r: _TallyRow = _tally_rows.get_child(i)
		r.visible = i < mine.size()
		if r.visible:
			var u: CombatUnit = mine[i]
			var group: Array[int] = twins["%s:%d" % [u.data.id, u.star]]
			r.set_row(u, tally_value(u, m), total, place_hint(u.start_hex, group) if group.size() > 1 else "", compact)
	var foe_name: String = "enemies"
	if sim.setup != null and sim.setup.enemy_type != null:
		foe_name = sim.setup.enemy_type.display_name
	_tally_foot.text = "%d of %d %s left\nYour team: %d standing" % [foes_left, foes, foe_name, standing]


## One unit in the tally: face, name with stars, its number and its share of the team's total
## (bar and per cent).
class _TallyRow extends HBoxContainer:
	var pic := Portrait.new()
	var nm := Period.label("", Period.SMALL, Period.INK, Period.XBOLD_FONT)
	var stars := Period.label("", Period.CAPTION, Color("8a6a2a"), Period.BOLD_FONT)
	var hint := Period.label("", Period.CAPTION, Period.INK2)
	var num := Period.label("", Period.SMALL, Period.INK, Period.XBOLD_FONT)
	var gear_l := Period.label("", Period.CAPTION, Period.GOLD_DARK, Period.BOLD_FONT)
	var bar := _Pips.new()
	var value: int = 0
	var share: float = 0.0

	func _init() -> void:
		add_theme_constant_override("separation", 8)
		pic.radius = 20.0
		add_child(pic)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.add_child(nm)
		h.add_child(stars)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.clip_text = true
		h.add_child(hint)
		h.add_child(num)
		v.add_child(h)
		bar.solid = true
		bar.custom_minimum_size = Vector2(0, 10)
		v.add_child(bar)
		gear_l.name = "GearLine"
		gear_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gear_l.visible = false
		v.add_child(gear_l)
		add_child(v)

	func set_row(u: CombatUnit, p_value: int, total: int, place: String, compact: bool) -> void:
		value = p_value
		share = float(p_value) / float(total) if total > 0 else 0.0
		pic.radius = 15.0 if compact else 20.0
		pic.set_unit(u.data)
		if pic.picture == null:
			_stand_in_face(u.data.id)
		pic.dim = not u.alive
		nm.text = u.data.short_name
		stars.text = "★".repeat(clampi(u.star, 1, 3))
		hint.text = place
		num.text = "%d (%d%%)" % [p_value, roundi(share * 100.0)] if total > 0 else str(p_value)
		bar.color = Color("3a6ab8") if u.alive else Color("8a7a66")
		bar.fraction = share
		bar.queue_redraw()
		var g: GearData = GearSet.find(u.gear)
		gear_l.text = g.tally_line(u.gear_fired) if g != null else ""
		gear_l.visible = gear_l.text != ""

	## Units with only stand-in fight frames: the face from the stand-in idle frame, not a letter.
	func _stand_in_face(id: StringName) -> void:
		var path: String = "res://art/units/%s/idle.png" % id
		if not ResourceLoader.exists(path):
			return
		var foot: Vector2 = UnitArt.STAND_IN_FOOT
		var fig: float = UnitArt.STAND_IN_FIG_H
		var side: float = fig * 0.36
		pic.picture = load(path)
		pic.crop = Rect2(foot.x - side * 0.5, foot.y - fig - fig * 0.03, side, side)
		pic.queue_redraw()


## Segmented trait bar, or a solid bar (tally).
class _Pips extends Control:
	var filled: int = 0
	var before: int = -1   # pips past this one are the buy (drawn lighter, with a ring)
	var total: int = 1
	var color: Color = Color.WHITE
	var solid: bool = false
	var fraction: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(60, 8)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var h: float = 7.0
		var y: float = (size.y - h) * 0.5
		if solid:
			draw_rect(Rect2(0, y, size.x, h), Color("cdb894"))
			draw_rect(Rect2(0, y, size.x * clampf(fraction, 0.0, 1.0), h), color)
			draw_rect(Rect2(0, y, size.x, h), Color(0.3, 0.2, 0.1, 0.5), false, 1.0)
			return
		var n: int = maxi(1, total)
		var gap: float = 4.0
		var w: float = (size.x - gap * (n - 1)) / n
		for i: int in n:
			var cell := Rect2(i * (w + gap), y, w, h)
			var new_one: bool = before >= 0 and i >= before and i < filled
			draw_rect(cell, color.lightened(0.3) if new_one else (color if i < filled else Color("d6c4a0")))
			if new_one:
				draw_rect(cell.grow(1.0), Period.INK, false, 1.5)


## The round red seal with a sword, over the tally.
class _SwordSeal extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = 66.0
		for i: int in 4:
			draw_circle(c + Vector2(0, 5), r + 6.0 - i, Color(0, 0, 0, 0.14))
		draw_circle(c, r + 5.0, Color("2c2b2e"))
		draw_circle(c, r + 3.0, Color("6a1610"))
		for i: int in 10:
			var t: float = float(i) / 10.0
			draw_circle(c + Vector2(-8, -10) * t, r * (1.0 - t * 0.85), Color("7a1a14").lerp(Color("c8402f"), t))
		# a plain sword: blade, guard, grip
		var a := Vector2(-1, 1).normalized()
		var tip: Vector2 = c - a * 38.0
		var base: Vector2 = c + a * 18.0
		var n := Vector2(a.y, -a.x)
		draw_colored_polygon(PackedVector2Array([tip, base + n * 8.0, base - n * 8.0]), Color("f6e7c2"))
		draw_line(base + n * 18.0, base - n * 18.0, Color("f6e7c2"), 6.0, true)
		draw_line(base, base + a * 22.0, Color("f6e7c2"), 6.0, true)
		draw_circle(base + a * 26.0, 6.0, Color("f6e7c2"))
		if Living.enabled:   # the blade glints now and then
			Living.watch(self)
			Living.sparkle(self, tip + a * 10.0, 14.0, Living.clock(self), 20.0, 0.16, 0.4)
