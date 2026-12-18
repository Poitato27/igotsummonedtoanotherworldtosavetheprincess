## The night screen: top bar, traits scroll on the left, the board in the middle, the unit sheet /
## battle tally on the right, the shop shelf along the bottom. Five fights, then back to the day.
extends Control

const SPEEDS: Array[float] = [1.0, 2.0, 0.5]

var night: NightState
var board: BoardView
var _banner: NightBanner
var _plate: CastlePlate
var _chips: HBoxContainer
var _traits: TraitsScroll
var _sheet: UnitSheet
var _gold: Coin
var _reroll: IronButton
var _lock: IronButton
var _odds: OddsRow   # r2shop: shop odds on the shelf (R1-PREP-T13)
var _cards: Array[ShopCard] = []
var _team: Label
var _start: WaxSeal
var _speed: IronButton
var _result: Control
var _result_next: WaxSeal
var _result_layer: CanvasLayer
var _sim: CombatSim
var _fighting: bool = false
## While a result box is up, the top bar (banner, pips, chips, castle plate) keeps showing the fight that
## was just played, even when that fight ended the night. It moves on after Next fight / End the night.
var _hold_top: bool = false
var _last: Dictionary = {}
var _bond_ids: Array[StringName] = []


func _ready() -> void:
	night = Game.night
	if night == null:   # opened on its own (dev / tests)
		if Game.run == null:
			Game.run = RunState.new(Game.content, 1, &"isolde")
		Game.night = Game.run.start_night()
		night = Game.night
	var bg := ColorRect.new()
	bg.color = Color("17100b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_make_board()
	_build_top()
	_traits = TraitsScroll.new()
	_traits.position = Vector2(26, 140)
	_traits.size = Vector2(300, 440)
	add_child(_traits)
	_sheet = UnitSheet.new()
	_sheet.config = Game.content.config
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_sheet.position = Vector2(-342, 96)
	_sheet.size = Vector2(320, 650)
	add_child(_sheet)
	_build_shelf()
	night.changed.connect(refresh)
	refresh()
	restore_focus()


func _make_board() -> void:
	# full screen behind the panels; BoardView fits itself into the free middle by default
	board = (load("res://src/board/board_view.tscn") as PackedScene).instantiate()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.unit_hovered.connect(_on_hover)
	board.move_requested.connect(func(fz: int, fi: int, tz: int, ti: int) -> void: night.move(fz as NightState.Zone, fi, tz as NightState.Zone, ti))
	board.sell_requested.connect(_on_sell)
	board.sell_tapped.connect(func() -> void: night.toggle_lock())
	board.fight_finished.connect(_on_fight_finished)


func _build_top() -> void:
	_banner = NightBanner.new()
	_banner.caption = "Night"
	_banner.position = Vector2(8, 6)
	add_child(_banner)
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 14)
	mid.position = Vector2(560, 4)
	add_child(mid)
	_plate = CastlePlate.new()
	_plate.gold = 0
	_plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mid.add_child(_plate)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	mid.add_child(_chips)
	var menu := IronButton.new()
	menu.round_only = true
	menu.text = "≡"
	menu.font_size = 24
	menu.focus_mode = Control.FOCUS_NONE
	menu.tooltip_text = "Menu"
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.position = Vector2(-66, 14)
	menu.pressed.connect(func() -> void: Game.open_pause())
	add_child(menu)


func _build_shelf() -> void:
	var shelf := _Shelf.new()
	shelf.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shelf.offset_top = -104
	add_child(shelf)
	_gold = Coin.new()
	_gold.radius = 40.0
	_gold.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_gold.position = Vector2(24, -100)
	add_child(_gold)
	_reroll = IronButton.new()
	_reroll.text = "Reroll"
	_reroll.price = 2
	_reroll.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_reroll.position = Vector2(130, -62)
	_reroll.size = Vector2(140, 46)
	_reroll.pressed.connect(_do_reroll)
	add_child(_reroll)
	ButtonPrompt.attach(_reroll, &"reroll")   # r2shop: pad / key prompts (R1-INPUT-U8)
	_odds = OddsRow.new()   # r2shop
	_odds.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)   # r2shop
	_odds.position = Vector2(130, -98)   # r2shop
	add_child(_odds)   # r2shop
	_lock = LockButton.new()   # r2shop: padlock button (R1-HUD-N9, R1-WORDS-T15)
	_lock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_lock.position = Vector2(284, -62)
	_lock.size = Vector2(LockButton.W, 46)   # r2shop
	_lock.pressed.connect(func() -> void: night.toggle_lock())
	add_child(_lock)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.position = Vector2(-370, -166)
	add_child(row)
	for i: int in 5:
		var c := ShopCard.new()
		c.pressed.connect(_buy.bind(i))
		c.focus_entered.connect(_on_card_focus.bind(i))
		c.mouse_entered.connect(_on_card_focus.bind(i))
		row.add_child(c)
		_cards.append(c)
	_team = Period.shadowed(Period.label("", 16, Period.CREAM2, Period.BOLD_FONT))
	_team.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_team.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_team.position = Vector2(-300, -84)
	_team.size = Vector2(90, 70)
	add_child(_team)
	_start = WaxSeal.new()
	_start.text = "Start\nfight"
	_start.radius = 58.0
	_start.font_size = 26
	_start.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_start.position = Vector2(-196, -150)
	_start.pressed.connect(_start_fight)
	add_child(_start)
	ButtonPrompt.attach(_start, &"start_fight").position = Vector2(6, 4)   # r2shop
	var sell := ButtonPrompt.make(&"sell_unit", "Sell", true)   # r2shop
	sell.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)   # r2shop
	sell.position = Vector2(-306, -34)   # r2shop
	add_child(sell)   # r2shop
	_speed = IronButton.new()
	_speed.text = "Speed x1"
	_speed.font_size = 16
	_speed.visible = false
	_speed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_speed.position = Vector2(-330, -150)
	_speed.pressed.connect(_cycle_speed)
	add_child(_speed)
	ButtonPrompt.attach(_speed, &"fight_speed", false, true)   # r2shop


func refresh() -> void:
	var run: RunState = night.run
	if not _hold_top:
		_refresh_top()
	_gold.value = str(run.gold)
	_reroll.price = night.reroll_price()
	_reroll.disabled = _fighting
	_lock.set_pressed_no_signal(night.locked)
	_lock.queue_redraw()
	_odds.set_odds(ShopPool.odds(run.keep_tier) if CastleBuys.shop_odds(run).is_empty() else CastleBuys.shop_odds(run), run.keep_tier)   # r2shop
	for i: int in 5:
		var u: UnitData = night.shop[i] if i < night.shop.size() else null
		_cards[i].unit = u
		_cards[i].short = u != null and u.cost > run.gold
		_cards[i].owned = ShopCard.copies_owned(run, u)   # r2shop: "2/3" and the combine glow (R1-PREP-T4, N4)
		_cards[i].disabled = u == null or _fighting
	_team.text = "%d/%d\non the board" % [night.on_board_count(), run.team_size()]
	_traits.set_traits(night.active_traits())
	if not _fighting:
		board.show_prep(run.board, run.bench, night.ghost_wave())
		_start.disabled = night.on_board_count() == 0
		_start.text = "Start\nfight"


## Banner, pips, castle plate and chips.
func _refresh_top() -> void:
	var run: RunState = night.run
	_banner.number = run.night
	var n_fights: int = night.fights()
	var pips: Array[NightBanner.Pip] = []
	for f: int in range(1, n_fights + 1):
		if f < night.fight:
			pips.append(NightBanner.Pip.DONE)
		elif f == night.fight:
			pips.append(NightBanner.Pip.NOW)
		else:
			pips.append(NightBanner.Pip.ELITE if f == n_fights else NightBanner.Pip.FUTURE)
	_banner.pips = pips
	if run.night == 0:
		_banner.line = "Night 0, fight %d of %d" % [mini(night.fight, n_fights), n_fights]
	else:
		var kind: StringName = run.night_kind(run.night)
		_banner.line = ("Fight %d of 5 on the final night" % mini(night.fight, 5)) if kind == &"final" \
				else "Fight %d of 5 on a %s night" % [mini(night.fight, 5), String(kind)]
	_plate.health = run.castle_health
	_plate.health_max = run.castle_max
	_plate.gold = run.gold
	_plate.gold_line = "Win +%d, lose +%d" % [night.gold_if_win(), night.gold_if_lose()]
	if _chips.get_child_count() == 0:
		var et: EnemyTypeData = run.enemy_type_for(run.night)
		if et != null:
			_chips.add_child(_chip(et.display_name, et.color if et.color != Color.WHITE else Period.RED, et.rule_text, et.id))
		for m: NightModifierData in run.modifiers_for(run.night):
			_chips.add_child(_chip(m.display_name, Period.BLUE, m.rule_text, m.id))


func _chip(name: String, col: Color, rule: String, id: StringName = &"") -> RoundChip:
	var c := RoundChip.new()
	c.glyph = name.substr(0, 1)
	c.charge = Heraldry.for_id(id)   # r2shop: a picture, not a letter (R1-HUD-U19)
	c.caption = name
	c.chip_color = col
	c.radius = 26.0
	c.tooltip_text = "%s: %s" % [name, rule]
	return c


func restore_focus() -> void:
	if _result != null and _result_next != null:
		_result_next.grab_focus()
	elif not _start.disabled:
		_start.grab_focus()
	else:
		for c: ShopCard in _cards:
			if not c.disabled:
				c.grab_focus()
				return
		_reroll.grab_focus()


# ---------------------------------------------------------------- prep

func _on_hover(u: Variant) -> void:
	if _fighting:
		if u != null:
			_sheet.show_unit(u)
		return
	if u == null:
		return
	_sheet.show_unit(u, night.active_traits())


func _on_card_focus(i: int) -> void:
	if _fighting or i >= night.shop.size() or night.shop[i] == null:
		return
	_sheet.show_shop_unit(night.shop[i], night)   # r2shop: traits now -> after the buy (R1-PREP-T11)


func _buy(i: int) -> void:
	var u: UnitData = night.shop[i]
	if u == null:
		return
	if u.cost > night.run.gold:
		Toast.show_text(self, "You need %d more gold." % (u.cost - night.run.gold))
		return
	if not night.buy(i):
		Toast.show_text(self, "Your bench is full. Sell a unit first.")
		return
	if _cards[i].disabled:
		restore_focus()


func _on_sell(zone: int, index: int) -> void:
	if _fighting:
		return
	night.sell(zone as NightState.Zone, index)


func _do_reroll() -> void:
	if _fighting:
		return
	if not night.reroll():
		Toast.show_text(self, "You need %d more gold." % (night.reroll_price() - night.run.gold))


## Controller: up from the shelf hands the stick to the board's hex cursor; B (not Esc, that's
## pause) hands it back to the shelf.
func _input(e: InputEvent) -> void:
	_peek_input(e)
	if _fighting or _result != null or Game.get("_pause") != null:
		return
	if ButtonPrompt.pressed(e, &"start_fight"):   # r2shop: Space / RT starts the fight (R1-INPUT-T10)
		get_viewport().set_input_as_handled()   # r2shop
		_start_fight()   # r2shop
		return   # r2shop
	var f: Control = get_viewport().gui_get_focus_owner()
	if f != null and e.is_action_pressed("ui_up") and (f is ShopCard or f == _reroll or f == _lock or f == _start):
		get_viewport().gui_release_focus()
		get_viewport().set_input_as_handled()
		board.input_enabled = true


func _unhandled_input(e: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() == null and e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause") and not _fighting and _result == null:
		get_viewport().set_input_as_handled()
		restore_focus()
		return
	if e.is_action_pressed("reroll"):
		_do_reroll()
	elif e.is_action_pressed("lock_shop") and not _fighting:
		night.toggle_lock()
	elif e.is_action_pressed("fight_speed") and _fighting:
		_cycle_speed()
	elif not _fighting and _result == null and _buy_key(e) >= 0:   # r2shop: 1-5 buy a shop card (R1-INPUT-T10)
		_buy(_buy_key(e))   # r2shop
	else:
		return
	get_viewport().set_input_as_handled()


## r2shop: the shop slot a number key buys (buy_1..buy_5), or -1.
func _buy_key(e: InputEvent) -> int:
	for k: int in 5:
		if e.is_action_pressed("buy_%d" % (k + 1)):
			return k
	return -1


# ---------------------------------------------------------------- fight

func _start_fight() -> void:
	if _fighting or night.on_board_count() == 0:
		return
	_fighting = true
	_start.disabled = true
	_start.text = "Fight\non"
	_speed.visible = true
	_speed.text = "Speed x%s" % _speed_text(Game.fight_speed)
	refresh()
	var setup: FightSetup = night.start_fight()
	_bond_ids = Bond.ids_on_board(setup)
	_sim = CombatSim.new(setup)
	board.set_speed(Game.fight_speed)
	board.play_fight(_sim)
	_sheet.show_tally(_sim)
	_speed.grab_focus()


func _speed_text(x: float) -> String:
	return "0.5" if x < 1.0 else str(int(x))


func _cycle_speed() -> void:
	var i: int = SPEEDS.find(Game.fight_speed)
	Game.fight_speed = SPEEDS[(i + 1) % SPEEDS.size()]
	board.set_speed(Game.fight_speed)
	_speed.text = "Speed x%s" % _speed_text(Game.fight_speed)


func _process(_d: float) -> void:
	if _fighting and _sim != null:
		_sheet.show_tally(_sim)


func _on_fight_finished(r: FightResult) -> void:
	if not _fighting:
		return
	_sheet.show_tally(_sim)
	var fight_no: int = night.fight
	var n_fights: int = night.fights()   # read before the night ends (night 0 has 3)
	_hold_top = true
	_last = night.finish_fight(r)
	_fighting = false
	_speed.visible = false
	if bool(_last.get("won", false)):
		_last["bond"] = Bond.fight_won(Bond.profile(), night.run, _bond_ids)
	_show_result(fight_no, n_fights, _last)
	refresh()
	_start.disabled = true


func _show_result(fight_no: int, n_fights: int, res: Dictionary) -> void:
	var won: bool = bool(res.get("won", false))
	_result = Control.new()
	_result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_layer = CanvasLayer.new()
	_result_layer.layer = 10
	add_child(_result_layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result.add_child(shade)
	var p := PeriodPanel.new()
	p.shape = PeriodPanel.Shape.ARCH
	p.arch_height = 80.0
	p.title = "Victory" if won else "Defeat"
	p.ribbon_blue = false
	p.pad = Vector4(40, 0, 40, 28)
	p.custom_minimum_size = Vector2(560, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var sub := Period.label("Fight %d of %d %s" % [fight_no, n_fights, "won" if won else "lost"], Period.SMALL, Period.INK2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var discs := HBoxContainer.new()
	discs.alignment = BoxContainer.ALIGNMENT_CENTER
	discs.add_theme_constant_override("separation", 40)
	var g := VBoxContainer.new()
	var coin := Coin.new()
	coin.radius = 34.0
	coin.value = "+%d" % int(res.get("gold", 0))
	g.add_child(coin)
	var gl := Period.label("gold", 17, Period.INK, Period.XBOLD_FONT)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.add_child(gl)
	discs.add_child(g)
	var dmg: int = int(res.get("castle_damage", 0))
	if dmg > 0:
		var cd := RoundChip.new()
		cd.glyph = "−%d" % dmg
		cd.caption = "castle"
		cd.dark_caption = true
		cd.radius = 34.0
		cd.chip_color = Period.RED
		discs.add_child(cd)
	v.add_child(discs)
	var why := Period.label(String(res.get("why", "")), 18, Period.INK, Period.ITALIC_FONT)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	why.custom_minimum_size = Vector2(460, 0)
	v.add_child(why)
	var bond_line: Control = BondLine.make(res.get("bond", {}))
	if bond_line != null:
		v.add_child(bond_line)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	var tally := IronButton.new()
	tally.text = "See the tally"
	tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tally.pressed.connect(_peek_tally)
	buttons.add_child(tally)
	_result_next = WaxSeal.new()
	_result_next.radius = 52.0
	_result_next.font_size = 24
	if night.run.is_over() or night.run.castle_health <= 0:
		_result_next.text = "See how\nit ended"
	elif night.is_over():
		_result_next.text = "End\nthe night"
	else:
		_result_next.text = "Next\nfight"
	_result_next.pressed.connect(_next)
	buttons.add_child(_result_next)
	v.add_child(buttons)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_bottom = -80
	c.add_child(p)
	_result.add_child(c)
	_result_layer.add_child(_result)
	_result_next.grab_focus()


func _peek_tally() -> void:
	# hide the banner until any button or click
	_result.visible = false
	var hint := Period.shadowed(Period.label("Press any button to go back", 18, Period.CREAM, Period.BOLD_FONT))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hint.position = Vector2(-120, 100)
	hint.name = "PeekHint"
	add_child(hint)


func _peek_input(e: InputEvent) -> void:
	if _result == null or _result.visible:
		return
	var press: bool = (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventJoypadButton and (e as InputEventJoypadButton).pressed) or (e is InputEventKey and (e as InputEventKey).pressed)
	if press:
		get_viewport().set_input_as_handled()
		_result.visible = true
		var h: Node = get_node_or_null("PeekHint")
		if h != null:
			h.queue_free()
		_result_next.grab_focus()


func _next() -> void:
	if _result != null:
		_result_layer.queue_free()
		_result = null
		_result_next = null
	_hold_top = false
	if night.is_over() or night.run.is_over():
		Game.end_night()
		return
	_sheet.show_empty()
	refresh()
	restore_focus()


## The oak shelf along the bottom.
class _Shelf extends Control:
	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var r := Rect2(Vector2(0, 0), size + Vector2(0, 10))
		var pts := Period.rounded_poly(r, Vector2(30, 18), Vector2(30, 18), Vector2.ZERO, Vector2.ZERO, 8)
		Period.shadow(self, pts, Vector2(0, -4), 14.0, 0.7)
		Period.fill(self, pts, Period.Mat.WOOD, 1.0, Color(0.62, 0.48, 0.38))
		Period.inner_shade(self, pts, Color(0, 0, 0, 0.9), 16.0)
		draw_line(Vector2(20, 3), Vector2(size.x - 20, 3), Color(1, 1, 1, 0.14), 2.0)
		Period.outline(self, pts, Period.OAK_DARK, 3.0)
