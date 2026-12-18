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
signal fight_pressed

const CARD: Vector2 = Vector2(164, 128)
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
var _income_lbl: Label
var _pulse: float = 0.0
var _fx: Control
var _seal: Control
var _seal_hover: bool = false
## Shown under the seal: how to start the fight with keys or pad (set by the night screen).
var seal_hint: String = "Hold C"


func _ready() -> void:
	position = Vector2(0, 644)
	size = Vector2(1280, 156)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := Panel.new()
	strip.position = Vector2(8, 0)
	strip.size = Vector2(1264, 156)
	strip.add_theme_stylebox_override("panel", UiTheme.panel_box(UiTheme.INK, Color("4a4350"), 2, 0, 6))
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	# Purse (bottom-left on every screen that spends gold), level and Level Up (left)
	var coin: TextureRect = UiTheme.icon_rect("gold", 40)
	coin.position = Vector2(20, 12)
	add_child(coin)
	_gold_lbl = UiTheme.label("", 44, UiTheme.GOLD, "number")
	_gold_lbl.position = Vector2(66, 0)
	add_child(_gold_lbl)
	_level_lbl = UiTheme.label("", 16, UiTheme.PARCH, "tag")
	_level_lbl.position = Vector2(124, 10)
	add_child(_level_lbl)
	_units_lbl = UiTheme.label("", 16, UiTheme.MUTED)
	_units_lbl.position = Vector2(124, 30)
	add_child(_units_lbl)
	# Income under the purse (GDD §4): what the next fight pays.
	_income_lbl = UiTheme.label("", 16, UiTheme.PARCH)
	_income_lbl.position = Vector2(20, 50)
	add_child(_income_lbl)
	_level_btn = _button("level", func() -> void: level_pressed.emit())
	_level_btn.position = Vector2(16, 76)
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
	# Reroll and Lock pennants, then the red wax seal (the one main action, bottom right)
	_reroll_btn = _button("reroll", func() -> void: reroll_pressed.emit())
	_reroll_btn.position = Vector2(1066, 12)
	_reroll_btn.custom_minimum_size = Vector2(112, 40)
	_reroll_btn.size = Vector2(112, 40)
	_lock_btn = _button("lock", func() -> void: lock_pressed.emit())
	_lock_btn.position = Vector2(1066, 62)
	_lock_btn.custom_minimum_size = Vector2(112, 40)
	_lock_btn.size = Vector2(112, 40)
	_free_lbl = UiTheme.label("", 16, UiTheme.GOOD)
	_free_lbl.position = Vector2(1068, 106)
	add_child(_free_lbl)
	_seal = Control.new()
	_seal.position = Vector2(1184, 18)
	_seal.size = Vector2(88, 88)
	_seal.mouse_filter = Control.MOUSE_FILTER_STOP
	_seal.draw.connect(_draw_seal)
	_seal.mouse_entered.connect(func() -> void:
		_seal_hover = true
		_seal.queue_redraw())
	_seal.mouse_exited.connect(func() -> void:
		_seal_hover = false
		_seal.queue_redraw())
	_seal.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			fight_pressed.emit()
			accept_event())
	add_child(_seal)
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
	_level_lbl.text = "LEVEL %d" % state.level()
	_units_lbl.text = "Units %d/%d" % [state.board.size(), state.board_limit()]
	_units_lbl.add_theme_color_override("font_color", UiTheme.GOOD if state.board.size() < state.board_limit() else UiTheme.MUTED)
	var can_level: bool = state.can_level_up()
	_level_btn.text = "Level Up · ◉%d %s" % [state.level_up_price(), hints["level"]] if state.level() < state.cfg.max_level else "Max level"
	_level_btn.disabled = not can_level
	# Run 1 and the tutorial have no Level Up at all (GDD §4, D45): hide the pennant, not just grey it.
	_level_btn.visible = state.level_ups_allowed() > 0 and not state.opts.tutorial
	var free: bool = state.free_rerolls > 0
	_reroll_btn.text = "Reroll · %s" % ["free" if free else "◉%d" % state.reroll_price()]
	_reroll_btn.disabled = not free and state.gold < state.cfg.reroll_price
	_lock_btn.text = "Locked" if state.shop_locked else "Lock"
	_lock_btn.icon = UiTheme.icon_sized("lock" if state.shop_locked else "unlock", 24)
	_gold_lbl.text = str(state.gold)
	var inc: Vector2i = state.next_fight_income()
	_income_lbl.text = "Lose +◉%d · Win +◉%d" % [inc.x, inc.y]
	_free_lbl.text = "%d free reroll%s" % [state.free_rerolls, "" if state.free_rerolls == 1 else "s"] if free else ""
	for b: Button in [_level_btn, _reroll_btn, _lock_btn]:
		b.add_theme_font_size_override("font_size", mini(px, 17))
	if _seal != null:
		_seal.queue_redraw()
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


## The red wax seal: START FIGHT, with the hold hint on a small linen tag.
func _draw_seal() -> void:
	var c := Vector2(44, 44)
	var lift: Vector2 = Vector2(0, -4) if _seal_hover else Vector2.ZERO
	_seal.draw_circle(c + Vector2(4, 4), 42, Color(0.03, 0.02, 0.04, 0.85))
	var pts := PackedVector2Array()
	for k: int in 28:
		var a: float = TAU * float(k) / 28.0
		pts.append(c + lift + Vector2(cos(a), sin(a)) * (42.0 if k % 2 == 0 else 39.0))
	_seal.draw_colored_polygon(pts, UiTheme.RED)
	_seal.draw_arc(c + lift, 31, 0, TAU, 40, Color("8c1c24"), 3.0)
	if _seal_hover:
		_seal.draw_arc(c + lift, 44, 0, TAU, 48, UiTheme.FOCUS, 3.0)
	var f: Font = UiTheme.font("number")
	_seal.draw_string(f, c + lift + Vector2(-40, -2), "START", HORIZONTAL_ALIGNMENT_CENTER, 80, 16, UiTheme.PARCH)
	_seal.draw_string(f, c + lift + Vector2(-40, 16), "FIGHT", HORIZONTAL_ALIGNMENT_CENTER, 80, 16, UiTheme.PARCH)
	var tf: Font = UiTheme.font("tag")
	var tw: float = tf.get_string_size(seal_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
	var tag := Rect2(c + Vector2(-tw * 0.5, 30), Vector2(tw, 18))
	_seal.draw_rect(tag, UiTheme.PARCH)
	_seal.draw_rect(tag, UiTheme.INK, false, 1.5)
	_seal.draw_string(tf, tag.position + Vector2(5, 14), seal_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiTheme.INK)


func card_rect(slot: int) -> Rect2:
	return Rect2(position + _cards[slot].position, CARD) if slot >= 0 and slot < _cards.size() else Rect2()


const CARD_ART: String = "res://art/cards/%s.jpg"
static var _art: Dictionary[StringName, Texture2D] = {}


static func card_art(u: UnitData) -> Texture2D:
	if not _art.has(u.id):
		var p: String = CARD_ART % String(u.id)
		_art[u.id] = load(p) as Texture2D if ResourceLoader.exists(p) else null
	return _art[u.id]


## Heraldry card (docs/look/ui-style.md): tier-colored field, painted art or a big shield charge,
## cost shield top-left, trait charges top-right, linen name strip.
func _draw_heraldry_card(c: Control, u: UnitData) -> void:
	var r := Rect2(Vector2.ZERO, CARD)
	var tier: Color = UiTheme.cost_color(u.cost)
	c.draw_style_box(UiTheme.panel_box(tier, UiTheme.INK, 3, 0, 0), r)
	var art_r := Rect2(Vector2(6, 6), Vector2(CARD.x - 12, CARD.y - 40))
	var art: Texture2D = card_art(u)
	if art != null:
		# Cover the art box, keep aspect.
		var ts: Vector2 = art.get_size()
		var k: float = maxf(art_r.size.x / ts.x, art_r.size.y / ts.y)
		var src_size: Vector2 = art_r.size / k
		var src := Rect2((ts - src_size) * Vector2(0.5, 0.2), src_size)
		c.draw_texture_rect_region(art, art_r, src)
	else:
		c.draw_rect(art_r, tier.darkened(0.35))
		var tok: Texture2D = UnitModel.token_texture(u, false)
		var th: float = art_r.size.y - 14.0
		var tw: float = th * 0.8
		c.draw_texture_rect(tok, Rect2(art_r.position + Vector2((art_r.size.x - tw) * 0.5, 7), Vector2(tw, th)), false)
	c.draw_rect(art_r, UiTheme.INK, false, 2.0)
	# Name strip (linen)
	var strip := Rect2(Vector2(6, CARD.y - 32), Vector2(CARD.x - 12, 26))
	c.draw_rect(strip, UiTheme.PARCH)
	c.draw_rect(strip, UiTheme.INK, false, 2.0)
	var f: Font = UiTheme.font("bold")
	c.draw_string(f, strip.position + Vector2(8, 20), u.first_name(), HORIZONTAL_ALIGNMENT_LEFT, strip.size.x - 50, mini(px, 18), UiTheme.INK)
	# Price with coin, right of the strip
	var afford: bool = state.gold >= state.price_of(u)
	var nf: Font = UiTheme.font("number")
	c.draw_texture_rect(UiTheme.icon("gold"), Rect2(strip.position + Vector2(strip.size.x - 40, 4), Vector2(18, 18)), false)
	c.draw_string(nf, strip.position + Vector2(strip.size.x - 19, 20), str(state.price_of(u)), HORIZONTAL_ALIGNMENT_LEFT, 18, 18, UiTheme.INK if afford else UiTheme.RED)
	# Cost shield, top-left
	var sh := PackedVector2Array([Vector2(2, 2), Vector2(30, 2), Vector2(30, 22), Vector2(16, 34), Vector2(2, 22)])
	c.draw_colored_polygon(sh, UiTheme.PARCH)
	c.draw_polyline(sh + PackedVector2Array([sh[0]]), UiTheme.INK, 2.0)
	c.draw_string(nf, Vector2(2, 24), str(u.cost), HORIZONTAL_ALIGNMENT_CENTER, 28, 18, UiTheme.INK)
	# Trait charges, top-right (small linen shields with the trait icon)
	var y: float = 4.0
	for t: TraitData in u.traits():
		var ic: Texture2D = UiTheme.trait_badge(t.id, 1)
		if ic != null:
			c.draw_texture_rect(ic, Rect2(Vector2(CARD.x - 28, y), Vector2(22, 26)), false)
		y += 28.0
	# A heroine's card shows her own arms (GDD §9a), not a heart.
	var her_arms: Texture2D = UiTheme.arms(u.id) if u.is_romance() else null
	if her_arms != null:
		c.draw_texture_rect(her_arms, Rect2(Vector2(8, 40), Vector2(22, 26)), false)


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
		_draw_heraldry_card(c, u)
		# Owned copies, romance heart, good pick
		var small: Font = UiTheme.font("bold")
		if s < state.shop_back.size() and state.shop_back[s]:
			# Last night's unit (first shop of nights 2-4): a small linen "Back" tag.
			var tag := Rect2(Vector2(CARD.x * 0.5 - 24, 4), Vector2(48, 20))
			c.draw_rect(tag, UiTheme.PARCH)
			c.draw_rect(tag, UiTheme.INK, false, 2.0)
			c.draw_string(UiTheme.font("tag"), tag.position + Vector2(0, 15), "Back", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 14, UiTheme.INK)
		var afford: bool = state.gold >= state.price_of(u)
		var own: int = state.owned_count(u.id, 1)
		if own > 0:
			c.draw_style_box(UiTheme.panel_box(UiTheme.GREEN, UiTheme.INK, 2, 0, 0), Rect2(Vector2(CARD.x - 44, CARD.y - 64), Vector2(38, 22)))
			c.draw_string(small, Vector2(CARD.x - 40, CARD.y - 47), "%d / 3" % own, HORIZONTAL_ALIGNMENT_LEFT, 40, 16, UiTheme.PARCH)
		# Buying this one makes a 2★ (GDD §4 Preview): a linen ★★ pennant. ★ only ever means star level.
		if own == 2:
			var pen := Rect2(Vector2(CARD.x - 92, CARD.y - 64), Vector2(44, 22))
			c.draw_style_box(HeraldryStyle.pennant(UiTheme.PARCH, false, 2.0), pen)
			c.draw_string(small, pen.position + Vector2(4, 17), "★★", HORIZONTAL_ALIGNMENT_LEFT, 36, 16, UiTheme.INK)
		# Fits your team: the card edge glows linen (no star, no gold).
		if good_pick_glow and state.is_good_pick(s):
			var a: float = 0.5 + 0.4 * sin(_pulse * 4.0)
			c.draw_style_box(_outline(Color(UiTheme.PARCH.r, UiTheme.PARCH.g, UiTheme.PARCH.b, a), 3), r.grow(-1))
		if not afford:
			c.draw_rect(r.grow(-3), Color(0, 0, 0, 0.35))
	if cursor:
		c.draw_style_box(_outline(UiTheme.FOCUS, 4), r.grow(3))
	if highlight == "card%d" % s:
		var a2: float = 0.55 + 0.45 * sin(_pulse * 6.0)
		c.draw_style_box(_outline(Color(1, 0.93, 0.45, a2), 5), r.grow(6))
