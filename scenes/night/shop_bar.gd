## The bottom bar in prep, like TFT: level and Level Up, Reroll, the 5 shop cards, gold and the lock.
## Works with the controller cursor (PrepBoard.Zone.SHOP) and with the mouse (hover + click).
## Shows state only; every action goes back to the night screen through signals.
class_name ShopBar
extends Control

signal card_hovered(slot: int)
signal card_clicked(slot: int)
signal reroll_pressed
signal level_pressed
signal lock_pressed

const CARD: Vector2 = Vector2(164, 112)
const CARD_X: float = 206.0
const GAP: float = 8.0

var state: NightState
var prep: PrepBoard
var portraits: PortraitCache
var good_pick_glow: bool = true
var px: int = 16
var hints: Dictionary[String, String] = {"level": "", "reroll": "", "lock": ""}
## Tutorial: the card or button to point at ("" = none), e.g. "card2", "reroll", "level".
var highlight: String = ""

var _cards: Array[Control] = []
var _level_btn: Button
var _reroll_btn: Button
var _lock_btn: Button
var _level_lbl: Label
var _units_lbl: Label
var _gold_lbl: Label
var _free_lbl: Label
var _pulse: float = 0.0
var _fx: Control


func _ready() -> void:
	position = Vector2(0, 652)
	size = Vector2(1280, 124)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := Panel.new()
	strip.position = Vector2(8, 0)
	strip.size = Vector2(1264, 124)
	strip.add_theme_stylebox_override("panel", UiTheme.panel_box(Color(0.09, 0.07, 0.06, 0.92), UiTheme.GOLD_DIM, 2, 10, 6))
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	# Level + buttons (left)
	_level_lbl = UiTheme.label("", 18, UiTheme.GOLD, "title")
	_level_lbl.position = Vector2(22, 4)
	add_child(_level_lbl)
	_units_lbl = UiTheme.label("", 15, UiTheme.MUTED)
	_units_lbl.position = Vector2(118, 8)
	add_child(_units_lbl)
	_level_btn = _button("level", func() -> void: level_pressed.emit())
	_level_btn.position = Vector2(18, 32)
	_reroll_btn = _button("reroll", func() -> void: reroll_pressed.emit())
	_reroll_btn.position = Vector2(18, 76)
	# Cards
	for s: int in 5:
		var c := Control.new()
		c.position = Vector2(CARD_X + float(s) * (CARD.x + GAP), 6)
		c.size = CARD
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.draw.connect(_draw_card.bind(c, s))
		c.mouse_entered.connect(func() -> void: card_hovered.emit(s))
		c.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				card_clicked.emit(s)
				accept_event())
		add_child(c)
		_cards.append(c)
	# Gold + lock (right)
	var coin: TextureRect = UiTheme.icon_rect("gold", 40)
	coin.position = Vector2(1080, 10)
	add_child(coin)
	_gold_lbl = UiTheme.label("", 34, UiTheme.GOLD, "title")
	_gold_lbl.position = Vector2(1126, 4)
	add_child(_gold_lbl)
	_lock_btn = _button("lock", func() -> void: lock_pressed.emit())
	_lock_btn.position = Vector2(1076, 60)
	_lock_btn.custom_minimum_size = Vector2(184, 40)
	_free_lbl = UiTheme.label("", 14, UiTheme.GOOD)
	_free_lbl.position = Vector2(1080, 102)
	add_child(_free_lbl)
	if portraits != null:
		portraits.portrait_ready.connect(func(_id: StringName) -> void: refresh())
	_fx = Control.new()
	_fx.size = size
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)


func _button(icon_name: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.icon = UiTheme.icon_sized(icon_name, 24)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(178, 40)
	b.size = Vector2(178, 40)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(on_press)
	add_child(b)
	return b


func refresh() -> void:
	if state == null:
		return
	_level_lbl.text = "Level %d" % state.level()
	_units_lbl.text = "Units %d/%d" % [state.board.size(), state.board_limit()]
	_units_lbl.add_theme_color_override("font_color", UiTheme.GOOD if state.board.size() < state.board_limit() else UiTheme.MUTED)
	var can_level: bool = state.can_level_up()
	_level_btn.text = "Level Up  %dg %s" % [state.cfg.level_up_price, hints["level"]] if state.level() < state.cfg.max_level else "Max level"
	_level_btn.disabled = not can_level
	var free: bool = state.free_rerolls > 0
	_reroll_btn.text = "Reroll  %s %s" % ["free" if free else "%dg" % state.cfg.reroll_price, hints["reroll"]]
	_reroll_btn.disabled = not free and state.gold < state.cfg.reroll_price
	_lock_btn.text = "%s %s" % ["Shop locked" if state.shop_locked else "Lock shop", hints["lock"]]
	_lock_btn.icon = UiTheme.icon_sized("lock" if state.shop_locked else "unlock", 24)
	_gold_lbl.text = str(state.gold)
	_free_lbl.text = "%d free reroll%s" % [state.free_rerolls, "" if state.free_rerolls == 1 else "s"] if free else ""
	for b: Button in [_level_btn, _reroll_btn, _lock_btn]:
		b.add_theme_font_size_override("font_size", mini(px, 18))
	for c: Control in _cards:
		c.queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	if highlight != "" or (prep != null and prep.zone == PrepBoard.Zone.SHOP):
		for c: Control in _cards:
			c.queue_redraw()
	if _fx != null:
		_fx.queue_redraw()


func _draw_fx() -> void:
	# Tutorial pointer around a button.
	if highlight in ["level", "reroll", "lock"]:
		var b: Button = {"level": _level_btn, "reroll": _reroll_btn, "lock": _lock_btn}[highlight]
		var a: float = 0.55 + 0.45 * sin(_pulse * 6.0)
		_fx.draw_style_box(_outline(Color(1, 0.93, 0.45, a), 4), Rect2(b.position, b.size).grow(4))


func _outline(c: Color, w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = c
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(8)
	return sb


func card_rect(slot: int) -> Rect2:
	return Rect2(position + _cards[slot].position, CARD) if slot >= 0 and slot < _cards.size() else Rect2()


func _draw_card(c: Control, s: int) -> void:
	if state == null:
		return
	var r := Rect2(Vector2.ZERO, CARD)
	var u: UnitData = state.shop[s] if s < state.shop.size() else null
	var cursor: bool = prep != null and prep.zone == PrepBoard.Zone.SHOP and prep.shop_cursor == s
	if u == null:
		c.draw_style_box(UiTheme.panel_box(Color(0.12, 0.1, 0.09, 0.8), Color(0.3, 0.26, 0.2), 2, 8, 0), r)
		if state.shop_locked:
			c.draw_texture_rect(UiTheme.icon("lock"), Rect2(CARD * 0.5 - Vector2(14, 14), Vector2(28, 28)), false, Color(1, 1, 1, 0.3))
	else:
		var cc: Color = UiTheme.cost_color(u.cost)
		var bg := UiTheme.panel_box(u.color.darkened(0.55), cc, 3, 8, 0)
		bg.shadow_size = 4
		c.draw_style_box(bg, r)
		var pic: Texture2D = portraits.get_portrait(u) if portraits != null else null
		if pic != null:
			c.draw_texture_rect(pic, Rect2(Vector2(3, 3), CARD - Vector2(6, 6)), false)
		# Bottom strip: name and cost
		c.draw_rect(Rect2(Vector2(3, CARD.y - 32), Vector2(CARD.x - 6, 29)), Color(0.05, 0.04, 0.03, 0.85))
		var f: Font = UiTheme.font("bold")
		var name_px: int = mini(px, 18)
		c.draw_string_outline(f, Vector2(10, CARD.y - 11), u.first_name(), HORIZONTAL_ALIGNMENT_LEFT, 104, name_px, 4, UiTheme.INK)
		c.draw_string(f, Vector2(10, CARD.y - 11), u.first_name(), HORIZONTAL_ALIGNMENT_LEFT, 104, name_px, UiTheme.PARCH)
		var afford: bool = state.gold >= state.price_of(u)
		c.draw_texture_rect(UiTheme.icon("gold"), Rect2(Vector2(CARD.x - 46, CARD.y - 28), Vector2(20, 20)), false)
		c.draw_string(f, Vector2(CARD.x - 24, CARD.y - 11), str(state.price_of(u)), HORIZONTAL_ALIGNMENT_LEFT, 20, name_px, UiTheme.GOLD if afford else UiTheme.BAD)
		# Traits, top left
		var y: float = 8.0
		var small: Font = UiTheme.font("bold")
		for t: TraitData in u.traits():
			var ic: Texture2D = UiTheme.trait_icon(t.id)
			c.draw_rect(Rect2(Vector2(6, y - 1), Vector2(22, 22)), Color(0, 0, 0, 0.55))
			if ic != null:
				c.draw_texture_rect(ic, Rect2(Vector2(7, y), Vector2(20, 20)), false)
			var tn: String = "Flame" if t.id == &"order_of_the_flame" else ("Guard" if t.id == &"royal_guard" else t.display_name)
			c.draw_string_outline(small, Vector2(31, y + 15), tn, HORIZONTAL_ALIGNMENT_LEFT, 90, 13, 3, UiTheme.INK)
			c.draw_string(small, Vector2(31, y + 15), tn, HORIZONTAL_ALIGNMENT_LEFT, 90, 13, UiTheme.PARCH)
			y += 24.0
		# Owned copies, romance heart, good pick
		var own: int = state.owned_count(u.id, 1)
		if own > 0:
			c.draw_style_box(UiTheme.panel_box(Color(0.1, 0.3, 0.12, 0.95), UiTheme.GOOD, 1, 5, 0), Rect2(Vector2(CARD.x - 42, 6), Vector2(36, 22)))
			c.draw_string(small, Vector2(CARD.x - 38, 23), "%d/3" % own, HORIZONTAL_ALIGNMENT_LEFT, 32, 15, UiTheme.PARCH)
		if u.is_romance():
			c.draw_texture_rect(UiTheme.icon("partner"), Rect2(Vector2(CARD.x - 30, 32), Vector2(22, 22)), false)
		if good_pick_glow and state.is_good_pick(s):
			var a: float = 0.6 + 0.4 * sin(_pulse * 4.0)
			c.draw_style_box(_outline(Color(1.0, 0.92, 0.5, a), 3), r.grow(-1))
			c.draw_texture_rect(UiTheme.icon("star"), Rect2(Vector2(CARD.x - 28, CARD.y - 58), Vector2(22, 22)), false, Color(1, 1, 1, a))
		if not afford:
			c.draw_rect(r.grow(-3), Color(0, 0, 0, 0.35))
	if cursor:
		c.draw_style_box(_outline(UiTheme.FOCUS, 4), r.grow(3))
	if highlight == "card%d" % s:
		var a2: float = 0.55 + 0.45 * sin(_pulse * 6.0)
		c.draw_style_box(_outline(Color(1, 0.93, 0.45, a2), 5), r.grow(6))
