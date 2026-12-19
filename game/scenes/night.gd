## The night screen: top bar, traits scroll on the left, the board in the middle, the unit sheet /
## battle tally on the right, the shop shelf along the bottom. Five fights, then back to the day.
extends Control

const SPEEDS: Array[float] = [1.0, 2.0, 4.0, 0.5]
## Seconds Space or R2 must be held in a fight to skip to its result (from run 2 on, GDD section 10).
const SKIP_HOLD: float = 0.5
## How long a result stays up before it goes on by itself (GDD section 5, "Fight result").
const RESULT_WIN_SECONDS: float = 2.0
const RESULT_LOSS_SECONDS: float = 3.5

var night: NightState
var board: BoardView
var _banner: NightBanner
var _plate: CastlePlate
var _chips: HBoxContainer
var _traits: TraitsScroll
var _sheet: UnitSheet
var _gold: Coin
var _reroll: IronButton
var _lock: LockButton
var _odds: OddsRow   # r2shop: shop odds on the shelf (R1-PREP-T13)
var _cards: Array[ShopCard] = []
var _team: Label
var _start: WaxSeal
var _speed: IronButton
var _skip: IronButton
var _result: FightResultBand
var _result_next: WaxSeal
var _result_layer: CanvasLayer
var _boss_card: BossCard
## Which boss prep the card was shown for ("night:fight:final stand"), so it shows once.
var _boss_card_for: String = ""
var _boss_bar: BossBar
var _boss_unit: CombatUnit
var _bench_hint: Label
## Skip: held time, and whether the button was let go since the fight started (a held Space from the
## Start press doesn't count).
var _skip_t: float = 0.0
var _skip_armed: bool = false
var _sim: CombatSim
var _barks: FightBarks
var _fighting: bool = false
## While a result box is up, the top bar (banner, pips, chips, castle plate) keeps showing the fight that
## was just played, even when that fight ended the night. It moves on after Next fight / End the night.
var _hold_top: bool = false
var _last: Dictionary = {}
var _bond_ids: Array[StringName] = []
## Gear: the chest on the wall, the hint while a piece waits for a unit, "Who gets it?" (null when
## closed) and what to do after it, and the piece held for a pick (a CastleGear.owned entry, {} = none).
var _chest: GearChest
var _gear_hint: Label
var _who: GearWho
var _who_then: Callable
var _gear_sel: Dictionary = {}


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
	_build_gear()
	_sheet.gear_move.connect(_on_gear_move)
	_boss_bar = BossBar.new()
	_boss_bar.visible = false
	add_child(_boss_bar)
	night.changed.connect(refresh)
	refresh()
	restore_focus()
	_enter.call_deferred()


## The screen opens piece by piece: the top drops in, the scroll and sheet slide in from their sides,
## the shelf rises, the cards are dealt and the wax seal lands last.
func _enter() -> void:
	if not UiFx.on() or Living.reduced:
		return
	var pieces: Array = [[_banner, Vector2(0, -130)], [_plate.get_parent() as Control, Vector2(0, -110)], [_traits, Vector2(-360, 0)],
		[_sheet, Vector2(380, 0)], [_gold, Vector2(0, 170)], [_reroll, Vector2(0, 170)], [_lock, Vector2(0, 170)], [_odds, Vector2(0, 170)]]
	UiFx.enter(pieces, 0.05, 0.45)
	for k: int in _cards.size():
		var c: ShopCard = _cards[k]
		c.modulate.a = 0.0
		var tw: Tween = c.create_tween()
		tw.tween_interval(0.3 + k * 0.07)
		tw.tween_callback(func() -> void: UiFx.pop(c, 1.12, 0.3))
		tw.tween_property(c, "modulate:a", 1.0, 0.12)
	UiFx.stamp(_start, 0.75)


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
	board.first_cast.connect(_on_first_cast)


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
	_lock.pressed.connect(_do_lock)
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
	_skip = IronButton.new()
	_skip.text = "Skip"
	_skip.font_size = 16
	_skip.visible = false
	_skip.tooltip_text = "Skip to the result. You can also hold Space or R2."
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.position = Vector2(-330, -96)   # under Speed, where the team count is in prep
	_skip.pressed.connect(_do_skip)
	add_child(_skip)
	_bench_hint = Period.shadowed(Period.label("Your bench is full. Drag a unit onto the shop to sell it.", Period.CAPTION, Period.CREAM, Period.BOLD_FONT))
	_bench_hint.name = "BenchHint"
	_bench_hint.visible = false
	_bench_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bench_hint)
	ButtonPrompt.attach(_speed, &"fight_speed", false, true)   # r2shop


func refresh() -> void:
	var run: RunState = night.run
	if not _hold_top:
		_refresh_top()
	_gold.show_amount(run.gold)
	var busy: bool = _fighting or _result != null
	_reroll.price = night.reroll_price()
	_reroll.disabled = busy
	_lock.disabled = busy
	_lock.set_pressed_no_signal(night.locked)
	_lock.queue_redraw()
	_odds.set_odds(ShopPool.odds(run.keep_tier) if CastleBuys.shop_odds(run).is_empty() else CastleBuys.shop_odds(run), run.keep_tier)   # r2shop
	for i: int in 5:
		var u: UnitData = night.shop[i] if i < night.shop.size() else null
		_cards[i].unit = u
		_cards[i].short = u != null and u.cost > run.gold
		_cards[i].owned = ShopCard.copies_owned(run, u)   # r2shop: "2/3" and the combine glow (R1-PREP-T4, N4)
		_cards[i].disabled = u == null or busy
	_team.text = "%d/%d\non the board" % [night.on_board_count(), run.team_size()]
	_team.visible = not (_fighting and _skip.visible)
	_traits.set_traits(night.active_traits())
	if not _fighting and _result == null:
		board.show_prep(run.board, run.bench, night.ghost_wave())
		_mark_boss(run.boss_for(run.night) if night.is_boss_fight() else null)
		_start.disabled = night.on_board_count() == 0
		_start.text = "Start\nfight"
	_place_bench_hint()
	_refresh_gear()
	_maybe_boss_card()
	NightTips.check(self)   # r3tut: first-time tips and the tutorial's lessons


## r3tut: a tip closed; the next one may be due.
func tips_next() -> void:
	NightTips.check(self)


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
	_banner.pip_tips = _pip_tips(n_fights)
	_banner.line = banner_line(night)
	_plate.health = run.castle_health
	_plate.health_max = run.castle_max
	_plate.gold = run.gold
	_plate.gold_line = purse_line(night)
	_plate.stake_line = stake_line(night)
	if _chips.get_child_count() == 0:
		var et: EnemyTypeData = run.enemy_type_for(run.night)
		if et != null:
			var c: RoundChip = _chip(et.display_name, et.color if et.color != Color.WHITE else Period.RED, et.rule_text, et.id)
			c.tooltip_text = "Tonight's enemies are %s. %s" % [et.display_name, et.rule_text]
			_chips.add_child(c)
		for m: NightModifierData in run.modifiers_for(run.night):
			var her: UnitData = Game.content.unit_by_id(m.heroine) if m.heroine != &"" else null
			_chips.add_child(_chip(m.display_name, her.color if her != null else Period.BLUE, m.rule_text, m.id))
		# r3board: chips shrink when they would reach under the unit sheet's seal.
		RoundChip.keep_left_of(_chips, func() -> float: return _sheet.global_position.x + _sheet.size.x * 0.5 - 78.0)


## The banner line: "Fight 2 of 5", "Fight 3 of 5 on a hard night", "The Final stand".
static func banner_line(n: NightState) -> String:
	var run: RunState = n.run
	var total: int = n.fights()
	var f: int = mini(n.fight, total)
	if run is TutorialRun:   # r3tut
		return Tips.line("banner", {"fight": f, "fights": total})   # r3tut
	if run.night == 0:
		return "Night 0, fight %d of %d" % [f, total]
	if n.final_stand:
		return "The Final stand"
	var kind: String = run.night_kind_text(run.night)
	if kind == "":
		return "Fight %d of %d" % [f, total]
	return "Fight %d of %d on %s" % [f, total, kind]


## The purse line: "Win +6 gold, lose +5 gold"; against a carrier elite "Win +6 gold and the chain, lose
## +5 gold" (his sheet and the Next fight line give the piece's full name).
static func purse_line(n: NightState) -> String:
	var g: GearData = CastleGear.elite_piece(n.run, n.run.night) if CastleGear.carrier_fight(n) else null
	if g != null:
		return "Win +%d gold and the %s, lose +%d gold" % [n.gold_if_win(), CastleGear.short_name(g), n.gold_if_lose()]
	return "Win +%d gold, lose +%d gold" % [n.gold_if_win(), n.gold_if_lose()]


## Prep always shows what a loss costs the castle (GDD section 4, "Castle health").
static func stake_line(n: NightState) -> String:
	return "Lose: up to %d castle damage" % n.at_stake()


## One short line for a wave: "Fight 3: 6 enemies, 1 elite." / "Fight 5: Brannoc the Ram and 7 more."
static func wave_text(n: NightState, f: int) -> String:
	var wave: Array[UnitPlacement] = n.wave_for(f)
	var boss: UnitData = null
	var elites: int = 0
	var best_star: int = 1
	for p: UnitPlacement in wave:
		if p.data.threat >= 4:
			boss = p.data
		elif p.data.threat == 2:
			elites += 1
		best_star = maxi(best_star, p.star)
	var head: String = "Fight %d" % f
	if f < n.fight:
		head += " (done)"
	if boss != null:
		return "%s: %s and %d more." % [head, boss.full_name, wave.size() - 1]
	var t: String = "%s: %d enemies" % [head, wave.size()]
	if elites > 0:
		t += ", %d elite" % elites if elites == 1 else ", %d elites" % elites
	if best_star >= 2:
		t += ", up to %d stars" % best_star
	return t + "."


func _pip_tips(n_fights: int) -> PackedStringArray:
	var out := PackedStringArray()
	for f: int in range(1, n_fights + 1):
		out.append(wave_text(night, f))
	return out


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
	_apply_speed()
	if _who != null:
		_who_focus()
	elif _boss_card != null and is_instance_valid(_boss_card) and not _boss_card.is_queued_for_deletion():
		_boss_card.restore_focus()
	elif _result != null and _result_next != null:
		_result_next.grab_focus()
	elif _fighting:
		_speed.grab_focus()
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
	if _result != null:
		return   # the tally stays up beside the result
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
		UiFx.shake(_gold, 4.0, 0.25)
		return
	var bench_before: Array = night.run.bench.duplicate()
	var card_at: Vector2 = _cards[i].get_global_rect().get_center() - get_global_rect().position
	if not night.buy(i):
		Toast.show_text(self, "Your bench is full. Drag a unit onto the shop to sell it.")
		return
	AudioDirector.cue(&"buy")
	_buy_fx(u, card_at, bench_before)
	if _cards[i].disabled:
		restore_focus()


## Cause and effect for a buy: coins jump from the purse to the card, then the card arcs down onto the
## bench slot it filled (a buy that made a star-up has its own animation on the board).
func _buy_fx(u: UnitData, card_at: Vector2, bench_before: Array) -> void:
	if not UiFx.on():
		return
	var purse: Vector2 = _gold.get_global_rect().get_center() - get_global_rect().position
	UiFx.coins(self, purse, card_at, mini(u.cost, 5), 0.32)
	var slot: int = -1
	for k: int in mini(bench_before.size(), night.run.bench.size()):
		if bench_before[k] == null and night.run.bench[k] != null:
			slot = k
			break
	if slot < 0:
		return
	var ghost := ShopCard.new()
	ghost.unit = u
	ghost.disabled = true
	ghost.size = _cards[0].size
	UiFx.fly(self, ghost, card_at, board.bench_to_screen(slot), 0.42, 140.0, 0.3 + mini(u.cost, 5) * 0.08, 0.3)


func _on_sell(zone: int, index: int) -> void:
	if _fighting:
		return
	if night.sell(zone as NightState.Zone, index):
		AudioDirector.cue(&"sell")


func _do_reroll() -> void:
	if _fighting or _result != null:
		return
	if not night.reroll():
		var short: int = night.reroll_price() - night.run.gold
		if short > 0:
			Toast.show_text(self, "You need %d more gold." % short)
		return
	AudioDirector.cue(&"reroll")
	# the five cards flip over one after another to show the new ones
	if UiFx.on():
		for k: int in _cards.size():
			var c: ShopCard = _cards[k]
			c.pivot_offset = c.size * 0.5
			var tw: Tween = c.create_tween()
			tw.tween_interval(k * 0.055)
			tw.tween_property(c, "scale:x", 0.0, UiFx.dur(0.09)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(c, "scale:x", 1.0, UiFx.dur(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _do_lock() -> void:
	if _fighting or _result != null:
		_lock.set_pressed_no_signal(night.locked)
		return
	night.toggle_lock()
	AudioDirector.cue(&"lock")


## Controller: up from the shelf hands the stick to the board's hex cursor; B (not Esc, that's
## pause) hands it back to the shelf.
func _input(e: InputEvent) -> void:
	_peek_input(e)
	# In a fight you can skip, Space is held for that: it doesn't also press the focused Speed button.
	if _fighting and can_skip() and e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		return
	if _fighting or _result != null or Game.get("_pause") != null:
		return
	if _who != null:
		_who_input(e)
		return
	if not _gear_sel.is_empty() and e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_gear_choose({})
		return
	if _gear_pad_input(e):
		get_viewport().set_input_as_handled()
		return
	if ButtonPrompt.pressed(e, &"start_fight"):   # r2shop: Space / RT starts the fight (R1-INPUT-T10)
		get_viewport().set_input_as_handled()   # r2shop
		_start_fight()   # r2shop
		return   # r2shop
	var f: Control = get_viewport().gui_get_focus_owner()
	if f != null and e.is_action_pressed("ui_up") and (f is ShopCard or f == _reroll or f == _lock or f == _start or _chest.has_token(f)):
		get_viewport().gui_release_focus()
		get_viewport().set_input_as_handled()
		board.input_enabled = true


func _unhandled_input(e: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() == null and e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause") and not _fighting and _result == null:
		get_viewport().set_input_as_handled()
		restore_focus()
		return
	var busy: bool = _fighting or _result != null
	if e.is_action_pressed("reroll") and not busy:
		_do_reroll()
	elif e.is_action_pressed("lock_shop") and not busy:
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
	if _fighting or night.on_board_count() == 0 or _result != null or _who != null:
		return
	_gear_choose({})
	_close_boss_card()
	var boss: UnitData = night.run.boss_for(night.run.night) if night.is_boss_fight() else null
	_fighting = true
	_start.disabled = true
	_start.text = "Fighting"
	_speed.visible = true
	_speed.text = "Speed x%s" % _speed_text(Game.fight_speed)
	_skip.visible = can_skip()
	_skip_t = 0.0
	_skip_armed = false
	refresh()
	_barks = FightBarks.new(night.run.run_seed, night.run.night, night.fight)
	var setup: FightSetup = night.start_fight()
	_bond_ids = Bond.ids_on_board(setup)
	_sim = CombatSim.new(setup)
	board.set_speed(Game.fight_speed)
	board.play_fight(_sim)
	AudioDirector.fight_started(boss != null)
	_mark_boss(boss)
	_boss_unit = null
	if boss != null:
		for u: CombatUnit in _sim.units:
			if u.side == CombatUnit.Team.ENEMY and u.data != null and u.data.id == boss.id:
				_boss_unit = u
				break
	_boss_bar.boss_name = boss.full_name if boss != null else ""
	_boss_bar.visible = _boss_unit != null
	# On the bench row, which is empty in a fight: in view, and off the field and the top bar.
	var c: Vector2 = board.bench_to_screen(BoardGeometry.PAINTED_BENCH_SLOTS / 2)
	_boss_bar.position = c - Vector2(BossBar.W * 0.5, BossBar.H * 0.8)
	_update_boss_bar()
	_sheet.show_tally(_sim)
	_speed.grab_focus()


## Skip to the result: from run 2 on (GDD sections 5 and 10).
static func can_skip() -> bool:
	return Game.profile != null and Game.profile.runs_played >= 1


func _do_skip() -> void:
	if not _fighting or not can_skip():
		return
	board.skip_fight()


## Results go on by themselves unless the "auto-continue results" setting is off (GDD section 5).
static func auto_continue_on() -> bool:
	var s: Variant = Game.get("settings")
	if s is Settings:
		return (s as Settings).auto_continue()
	if s is Dictionary:
		return bool((s as Dictionary).get("auto_continue", true))
	if s is Object:
		var v: Variant = (s as Object).get("auto_continue")
		if v != null:
			return bool(v)
	var g: Variant = Game.get("auto_continue")
	return bool(g) if g != null else true


func _update_boss_bar() -> void:
	if _boss_unit == null or not _boss_bar.visible:
		return
	var sh: int = _boss_unit.shield if _sim != null and _boss_unit.shield_until > _sim.tick else 0
	_boss_bar.set_health(_boss_unit.hp if _boss_unit.alive else 0, _boss_unit.max_hp, sh)


## Speed changed in the pause menu: the running fight and the Speed button follow.
func _apply_speed() -> void:
	if _speed == null:
		return
	_speed.text = "Speed x%s" % _speed_text(Game.fight_speed)
	if _fighting and not is_equal_approx(board.speed, Game.fight_speed):
		board.set_speed(Game.fight_speed)


static func _speed_text(x: float) -> String:
	return "0.5" if x < 1.0 else str(int(x))


func _cycle_speed() -> void:
	var i: int = SPEEDS.find(Game.fight_speed)
	Game.fight_speed = SPEEDS[(i + 1) % SPEEDS.size()]
	board.set_speed(Game.fight_speed)
	_speed.text = "Speed x%s" % _speed_text(Game.fight_speed)


func _process(delta: float) -> void:
	if not _fighting or _sim == null:
		return
	_sheet.show_tally(_sim)
	_update_boss_bar()
	_apply_speed()
	if not can_skip():
		return
	if not _skip_held():
		_skip_armed = true
		_skip_t = 0.0
		return
	if _skip_armed:
		_skip_t += delta
		if _skip_t >= SKIP_HOLD:
			_do_skip()


func _skip_held() -> bool:
	if Input.is_physical_key_pressed(KEY_SPACE):
		return true
	for d: int in Input.get_connected_joypads():
		if Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.6:
			return true
	return false


func _on_fight_finished(r: FightResult) -> void:
	if not _fighting:
		return
	_sheet.show_tally(_sim)
	_update_boss_bar()
	var fight_no: int = night.fight
	var n_fights: int = night.fights()   # read before the night ends (night 0 has 3)
	var boss: UnitData = night.run.boss_for(night.run.night) if night.is_boss_fight() else null
	var elite: bool = night.is_elite_fight()
	_hold_top = true
	_last = night.finish_fight(r)
	AudioDirector.fight_ended(bool(_last.get("won", false)), int(_last.get("castle_damage", 0)) > 0)
	_fighting = false
	_speed.visible = false
	_skip.visible = false
	if bool(_last.get("won", false)):
		_last["bond"] = Bond.fight_won(Bond.profile(), night.run, _bond_ids)
		if not _heart_bark(_last["bond"]) and elite:
			_elite_bark()
	elif boss != null:
		_last["why"] = BossLines.loss(boss)   # a lost boss fight names the boss's rule
	_show_result(fight_no, n_fights, _last, boss)
	refresh()
	_start.disabled = true


## Fight barks: a heroine's line the first time she casts (FightBarks decides if this fight has one).
func _on_first_cast(bu: BoardUnit) -> void:
	if _barks == null or bu == null or bu.data == null:
		return
	_bark(bu, _barks.on_first_cast(bu.data.id))


## A heroine still standing who reached a new heart says so (FightBarks.on_heart_reached). True when one did.
func _heart_bark(bond: Dictionary) -> bool:
	if _barks == null:
		return false
	for bu: BoardUnit in board.living_allies():
		if bu.data == null or not bond.has(bu.data.id) or int((bond[bu.data.id] as Dictionary).get("hearts", 0)) <= 0:
			continue
		var b: Dictionary = _barks.on_heart_reached(bu.data.id)
		if not b.is_empty():
			_bark(bu, b)
			return true
	return false


## Elite fight won: one of the heroines still standing says so (if no bark came in the fight).
func _elite_bark() -> void:
	if _barks == null:
		return
	var alive: Array[BoardUnit] = board.living_allies()
	var ids: Array[StringName] = []
	for bu: BoardUnit in alive:
		if bu.data != null:
			ids.append(bu.data.id)
	var b: Dictionary = _barks.on_elite_win(ids)
	if b.is_empty():
		return
	for bu: BoardUnit in alive:
		if bu.data != null and bu.data.id == b["id"]:
			_bark(bu, b)
			return


func _bark(bu: BoardUnit, b: Dictionary) -> void:
	if b.is_empty():
		return
	board.say(bu, String(b["text"]))
	AudioDirector.say(StringName(b["id"]), String(b["voice"]))


func _show_result(fight_no: int, n_fights: int, res: Dictionary, boss: UnitData = null) -> void:
	var won: bool = bool(res.get("won", false))
	var final_stand: bool = bool(res.get("final_stand", false))
	_result_layer = CanvasLayer.new()
	_result_layer.layer = 10
	add_child(_result_layer)
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.theme = Period.theme()   # a CanvasLayer cuts the theme off from the screen under it
	_result_layer.add_child(holder)
	var b := FightResultBand.new()
	b.won = won
	b.gold = int(res.get("gold", 0))
	b.castle_damage = int(res.get("castle_damage", 0))
	b.bond = res.get("bond", {})
	b.why = String(res.get("why", ""))
	if final_stand:
		b.title = "Final stand"
		b.sub = "You lost to %s." % (boss.full_name if boss != null else "Lord Malgrave")
		b.why = "The castle still stands, so you get one last fight against him, and %d more gold to get ready." % RunState.econ().gold_final_stand
		b.gold += RunState.econ().gold_final_stand
	else:
		b.title = "Victory" if won else "Defeat"
		b.sub = ("You won fight %d of %d." if won else "You lost fight %d of %d.") % [fight_no, n_fights]
	var lost_gear: GearData = CastleGear.data(res.get("gear_lost", &""))
	var won_gear: GearData = CastleGear.data(res.get("gear_won", &""))
	if won_gear != null:
		b.sub += " You took the %s." % won_gear.display_name
	elif lost_gear != null:
		b.why = ("%s " % b.why if b.why != "" else "") + "A trader will bring the %s to the gate at dawn. You can buy it back at the Armory for %d gold." % [lost_gear.display_name, CastleGear.BUY_BACK_PRICE]
	var ends_run: bool = (night.run.is_over() or night.run.castle_health <= 0) and not (night.run is TutorialRun and night.run.castle_health > 0)   # r3tut
	if ends_run:
		b.next_text = "See how\nit ended"
	elif night.is_over():
		b.next_text = "End\nthe night"
	elif final_stand:
		b.next_text = "Final\nstand"
	else:
		b.next_text = "Next\nfight"
	# Only a plain "next fight" goes on by itself; the end of a night, of the run and the Final stand wait.
	if auto_continue_on() and not ends_run and not night.is_over() and not final_stand:
		b.auto_seconds = RESULT_WIN_SECONDS if won else RESULT_LOSS_SECONDS
		if BondLine.has_chat(b.bond):
			b.auto_seconds = maxf(b.auto_seconds, BondLine.CHAT_SECONDS)   # time to read a unit's chat
	b.next_pressed.connect(_next)
	b.tally_pressed.connect(_peek_tally)
	holder.add_child(b)
	if b.gold > 0 and UiFx.on():   # the gold won flies from the field into the purse
		var from: Vector2 = board.get_board_rect().get_center()
		var purse: Vector2 = _gold.get_global_rect().get_center() - get_global_rect().position
		UiFx.coins(holder, from, purse, clampi(b.gold / 2, 3, 8), 0.65, func() -> void: UiFx.pop(_gold, 1.1, 0.2), 90.0)
	b.tally_button.text = "See the board"
	_result = b
	_result_next = b.next_button
	_result_next.grab_focus()


## Hides the result band (the whole board, bench and tally in view) until any button or click.
func _peek_tally() -> void:
	_result.hold()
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
	_boss_bar.visible = false
	_boss_unit = null
	_hold_top = false
	if night.is_over() or night.run.is_over():
		if not night.run.is_over() and not night.run.gear_pending.is_empty():
			_show_who(func() -> void: Game.end_night())   # "Who gets it?" first, with the board in view
			return
		Game.end_night()
		return
	_sheet.show_empty()
	refresh()
	restore_focus()


# ---------------------------------------------------------------- gear (CastleGear)

func _build_gear() -> void:
	_chest = GearChest.new()
	_chest.name = "GearChest"
	add_child(_chest)
	_chest.token_chosen.connect(_on_chest_token)
	_chest.token_dropped.connect(_on_chest_dropped)
	_chest.chest_pressed.connect(_on_chest_pressed)
	_gear_hint = Period.shadowed(Period.label("", Period.SMALL, Period.CREAM, Period.BOLD_FONT))
	_gear_hint.name = "GearHint"
	_gear_hint.visible = false
	_gear_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gear_hint)
	board.unit_picked.connect(_on_gear_unit_picked)
	board.unit_hovered.connect(_on_gear_hover)
	board.cursor_off_right.connect(_on_cursor_off_right)


## Gear is on in this run, past night 0 (never in the tutorial).
func gear_shown() -> bool:
	return CastleGear.on(night.run) and night.run.night > 0


## The chest on the wall at the bench's left end; hidden in fights and when gear is off.
func _refresh_gear() -> void:
	var busy: bool = _fighting or _result != null or night.is_over()
	if busy and _who == null:
		_gear_choose({})
	var items: Array[Dictionary] = []
	for e: Dictionary in CastleGear.owned(night.run):
		if int(e["chest"]) >= 0:
			items.append(e)
	_chest.set_items(items)
	_chest.visible = gear_shown() and (not busy or _who != null)
	board.chest_full = CastleGear.chest_full(night.run)
	# Left of the bench's first slot, on the wall under the traits scroll.
	var c: Vector2 = board.bench_to_screen(0)
	var step: float = BoardGeometry.bench_step() * board.stage.scale.x
	_chest.position = Vector2(c.x - step * 0.62 - _chest.size.x, c.y - _chest.size.y * 0.5 - 6.0)
	_maybe_who()


## A piece waiting from before (a buy-back, or you left at "Who gets it?"): it comes first in prep.
func _maybe_who() -> void:
	if _who != null or _fighting or _result != null or night.is_over() or night.run.gear_pending.is_empty():
		return
	_show_who(func() -> void: restore_focus())


## "Who gets it?" in the right panel, the board (your units, the ones it suits ringed) in view.
func _show_who(then: Callable) -> void:
	var run: RunState = night.run
	_who_then = then
	_gear_choose({})
	_sheet.visible = false
	if _who == null:
		_who = GearWho.new()
		_who.name = "GearWho"
		_who.to_chest.connect(func() -> void:
			if CastleGear.pending_to_chest(night.run):
				_who_done())
		_who.melt.connect(func() -> void:
			CastleGear.melt_pending(night.run)
			AudioDirector.cue(&"sell")
			_who_done())
		add_child(_who)
		# Drawn where the sheet is drawn, under the Start button.
		move_child(_who, _sheet.get_index() + 1)
		# Where the unit sheet stands, pinned to the top right so it follows the window.
		_who.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_who.offset_left = -342.0
		_who.offset_right = -22.0
		_who.offset_top = 96.0
		_who.offset_bottom = 616.0
	_who_fill()
	board.show_prep(run.board, run.bench, [] as Array[UnitPlacement] if night.is_over() else night.ghost_wave())
	board.gear_pick = true
	_chest.visible = gear_shown()
	_start.disabled = true
	_start.text = "Start\nfight"
	_who_focus.call_deferred()


func _who_fill() -> void:
	var run: RunState = night.run
	var g: GearData = CastleGear.data(run.gear_pending.get("id", &""))
	_who.gear = g
	_who.night_taken = int(run.gear_pending.get("night", 0))
	_who.chest_full = CastleGear.chest_full(run)
	_who.advisor_line = ""
	if run.gear_chest.is_empty() and CastleGear.owned(run).is_empty():
		var d: UnitData = Game.content.unit_by_id(run.advisor)
		_who.advisor_line = "%s: \"Give it to someone on the board or the bench. You can move it before any fight.\"" % (d.short_name if d != null else "Your advisor")
	_who.build()
	var rings: Array = []
	for o: OwnedUnit in run.all_units():
		if CastleGear.suits(g, o.data):
			rings.append(o)
	board.gear_rings = rings


## The pad starts on the board's cursor (pick a unit with A); B goes to the chest / melt button.
func _who_focus() -> void:
	if _who == null:
		return
	get_viewport().gui_release_focus()
	board.cursor_to(BoardView.ZONE_BOARD)


func _who_input(e: InputEvent) -> void:
	var f: Control = get_viewport().gui_get_focus_owner()
	if e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause") and f == null:
		get_viewport().set_input_as_handled()
		_who.second_button().grab_focus()
	elif e.is_action_pressed("ui_up") and f == _who.second_button():
		get_viewport().set_input_as_handled()
		_who_focus()


func _who_done() -> void:
	if _who != null and not night.run.gear_pending.is_empty():
		_who_fill()   # she wore a piece and the chest is full: choose again for that one
		return
	if _who != null:
		_who.queue_free()
		_who = null
	_sheet.visible = true
	board.gear_pick = false
	board.gear_rings = []
	var then: Callable = _who_then
	_who_then = Callable()
	if not night.is_over():
		refresh()
	if then.is_valid():
		then.call()


func _on_gear_hover(u: Variant) -> void:
	if _who != null:
		_who.show_preview(_who_preview(u))
		return
	if _gear_sel.is_empty() or _fighting or _result != null or not (u is OwnedUnit):
		return
	_sheet.show_unit(u, night.active_traits(), _gear_sel["gear"])


## "Who gets it?": what the unit under the cursor would get.
func _who_preview(u: Variant) -> String:
	var o: OwnedUnit = u as OwnedUnit
	var g: GearData = _who.gear if _who != null else null
	if o == null or g == null:
		return ""
	var t: String = "%s: %s" % [o.data.short_name, g.change_text]
	var worn: GearData = CastleGear.data(o.gear)
	if worn != null:
		if CastleGear.chest_full(night.run):
			t += ". Her %s comes off, and you choose for it next." % worn.display_name
		else:
			t += ". Her %s goes to the chest." % worn.display_name
	return t


func _on_chest_token(i: int) -> void:
	if _fighting or _result != null or i >= _chest.items.size():
		return
	if _who != null:
		return
	var e: Dictionary = _chest.items[i]
	if not _gear_sel.is_empty() and int(_gear_sel["chest"]) == i:
		_gear_choose({})   # the same piece again: put it down
		return
	_gear_choose(e)
	_chest.chosen = i
	# The pad goes on to the board's cursor to pick the unit.
	get_viewport().gui_release_focus()
	board.input_enabled = true


## The sheet's "Move it": pick up the piece a unit wears.
func _on_gear_move(o: OwnedUnit) -> void:
	if o == null or _fighting or _result != null or _who != null:
		return
	for e: Dictionary in CastleGear.owned(night.run):
		if e["unit"] == o:
			_gear_choose(e)
			get_viewport().gui_release_focus()
			board.input_enabled = true
			return


## A held worn piece clicked onto the chest goes back in (when there's room).
func _on_chest_pressed() -> void:
	if _gear_sel.is_empty() or _gear_sel["unit"] == null:
		return
	var e: Dictionary = _gear_sel
	_gear_choose({})
	if not night.unequip_gear(e["zone"], e["index"]):
		Toast.show_text(self, "Your chest is full.")


## Chooses a piece for a pick ({} = stop picking) and shows the hint over the bench.
func _gear_choose(e: Dictionary) -> void:
	_gear_sel = e
	board.gear_pick = not e.is_empty() or _who != null
	if _chest != null:
		_chest.chosen = -1
	if _gear_hint == null:
		return
	_gear_hint.visible = not e.is_empty()
	_place_bench_hint()
	if e.is_empty():
		return
	var g: GearData = e["gear"]
	var t: String = "Pick a unit to wear the %s. Drop it on the shop to melt it down for %d gold." % [g.display_name, CastleGear.MELT_GOLD]
	if e["unit"] != null:
		t = "Pick a unit to wear the %s, or the chest to put it away." % g.display_name
	_gear_hint.text = t
	_gear_hint.reset_size()
	var c: Vector2 = board.bench_to_screen(BoardGeometry.PAINTED_BENCH_SLOTS / 2)
	_gear_hint.position = Vector2(c.x - _gear_hint.size.x * 0.5, c.y + 34.0 * board.stage.scale.x)


func _on_gear_unit_picked(zone: int, index: int) -> void:
	if _who != null:
		var o: OwnedUnit = night.run.unit_at(zone, index) if zone >= 0 else null
		if o != null:
			CastleGear.give_pending(night.run, o)
			AudioDirector.cue(&"buy")
			_who_done()
		return
	if _gear_sel.is_empty():
		return
	var e: Dictionary = _gear_sel
	_gear_choose({})
	_gear_to(e, zone, index)
	restore_focus()


func _on_chest_dropped(i: int, at: Vector2) -> void:
	if _fighting or _result != null or _who != null or i >= _chest.items.size():
		return
	_gear_choose({})
	var e: Dictionary = _chest.items[i]
	var t: Array[int] = board.mine_at_global(at)
	if not t.is_empty():
		_gear_to(e, t[0], t[1])
	elif at.y > get_viewport_rect().size.y - 190.0:
		if night.melt_gear(int(e["chest"])):   # dropped on the shop: melted down
			AudioDirector.cue(&"sell")
			Toast.show_text(self, "You melted down the %s for %d gold." % [(e["gear"] as GearData).display_name, CastleGear.MELT_GOLD])


## Puts a held piece on a unit (zone -1: a worn piece goes back into the chest).
func _gear_to(e: Dictionary, zone: int, index: int) -> void:
	if zone < 0:
		if e["unit"] != null and not night.unequip_gear(e["zone"], e["index"]):
			Toast.show_text(self, "Your chest is full.")
		return
	if int(e["chest"]) >= 0:
		night.equip_gear(int(e["chest"]), zone as NightState.Zone, index)
	elif int(e["zone"]) != zone or int(e["index"]) != index:
		night.move_gear(e["zone"], e["index"], zone as NightState.Zone, index)
	var o: OwnedUnit = night.run.unit_at(zone, index)
	if o != null:
		_sheet.show_unit(o, night.active_traits())


## The pad's cursor went right off the board on a unit: on to her sheet's "Move it" (if she wears gear).
func _on_cursor_off_right() -> void:
	var mv: Control = _sheet.find_child("Move", true, false) as Control
	if mv != null and mv.is_visible_in_tree():
		mv.grab_focus()


## L1 / R1 ([ / ]) step through the four prep stops: shop, bench, board, chest. Y on a chest piece melts it.
## True when the event was used.
func _gear_pad_input(e: InputEvent) -> bool:
	var f: Control = get_viewport().gui_get_focus_owner()
	if f != null and _chest.has_token(f) and e.is_action_pressed("sell_unit"):
		var i: int = _chest.index_of(f)
		if i < _chest.items.size() and night.melt_gear(int(_chest.items[i]["chest"])):
			AudioDirector.cue(&"sell")
			if _chest.first_token() != null:
				_chest.first_token().grab_focus()
			else:
				restore_focus()
		return true
	var step: int = 0
	if ButtonPrompt.pressed(e, &"zone_next"):
		step = 1
	elif ButtonPrompt.pressed(e, &"zone_prev"):
		step = -1
	if step == 0:
		return false
	var stops: int = 4 if _chest.visible and _chest.first_token() != null else 3
	var now: int = 0
	if f != null and _chest.has_token(f):
		now = 3
	elif f == null and board.input_enabled:
		now = 1 if board._cursor_zone == BoardView.ZONE_BENCH else 2
	var next: int = posmod(now + step, stops)
	match next:
		0:
			restore_focus()
		1, 2:
			get_viewport().gui_release_focus()
			board.cursor_to(BoardView.ZONE_BENCH if next == 1 else BoardView.ZONE_BOARD)
		3:
			_chest.first_token().grab_focus()
	return true


# ---------------------------------------------------------------- the boss

## The boss card before a boss fight (and again before the Final stand), once per prep.
func _maybe_boss_card() -> void:
	if _fighting or _result != null or not night.is_boss_fight() or night.is_over():
		return
	var key: String = "%d:%d:%s" % [night.run.night, night.fight, night.final_stand]
	if _boss_card_for == key:
		return
	_boss_card_for = key
	var boss: UnitData = night.run.boss_for(night.run.night)
	if boss == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 12
	layer.name = "BossCardLayer"
	add_child(layer)
	_boss_card = BossCard.new()
	_boss_card.boss_name = boss.full_name
	_boss_card.kicker = "The Final stand" if night.final_stand else "Boss fight"
	_boss_card.rule = BossLines.rule(boss)
	_boss_card.answer = BossLines.answer(boss)
	_boss_card.quote = BossLines.malgrave(boss, night.final_stand, night.run.run_seed)
	_boss_card.speaker = BossLines.speaker(boss, night.final_stand)
	_boss_card.closed.connect(func() -> void:
		_boss_card = null
		layer.queue_free()
		restore_focus())
	layer.add_child(_boss_card)
	AudioDirector.boss_card()


func _close_boss_card() -> void:
	if _boss_card != null and is_instance_valid(_boss_card):
		_boss_card.close()
	_boss_card = null


## Makes the boss stand out on the field with a name plate over the bars (BoardUnit draws bosses bigger).
func _mark_boss(boss: UnitData) -> void:
	if boss == null:
		return
	for n: Node in board.units_layer.get_children():
		var bu := n as BoardUnit
		if bu == null or not bu.enemy or bu.data == null or bu.data.id != boss.id:
			continue
		if bu.get_node_or_null("BossPlate") == null:
			var plate := _BossPlate.new()
			plate.name = "BossPlate"
			plate.unit = bu
			plate.text = boss.short_name
			bu.add_child(plate)


## The bench-full hint on the wall under the bench, before a buy fails.
func _place_bench_hint() -> void:
	var full: bool = night.run.bench.find(null) < 0
	_bench_hint.visible = full and not _fighting and _result == null and not night.is_over() and _gear_sel.is_empty()
	if not _bench_hint.visible:
		return
	_bench_hint.reset_size()
	var c: Vector2 = board.bench_to_screen(BoardGeometry.PAINTED_BENCH_SLOTS / 2)
	_bench_hint.position = Vector2(c.x - _bench_hint.size.x * 0.5, c.y + 34.0 * board.stage.scale.x)


## The boss's name over its bars on the field.
class _BossPlate extends Node2D:
	var unit: BoardUnit
	var text: String = ""

	func _ready() -> void:
		z_index = 60

	func _process(_d: float) -> void:
		visible = unit != null and not unit.dead
		queue_redraw()

	func _draw() -> void:
		var d: float = unit.depth
		var font: Font = Period.XBOLD_FONT
		var fs: int = int(20.0 * d)
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y: float = unit.head_y() - 34.0 * d
		var r := Rect2(-tw * 0.5 - 10.0 * d, y - fs, tw + 20.0 * d, fs + 8.0 * d)
		var pts := Period.round_rect(r, 8.0 * d)
		Period.fill(self, pts, Period.Mat.CLOTH_RED)
		Period.outline(self, pts, Color("120a05"), 2.0)
		draw_string(font, Vector2(-tw * 0.5, y + 1.0 * d), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Period.CREAM)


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

