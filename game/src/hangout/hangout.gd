## The Hang Out screen (Great Hall, GDD sections 6 and 8): the 8 heroines with their bond bars and what a
## Hang Out with each plays ("Heart 2 ready" / "Short evening"), the price, then the evening plays.
## Open it from anywhere with Hangout.open(&"isolde"): it lays itself over the current screen and frees
## itself on Back (B / Esc), then calls the screen's refresh() and restore_focus() if it has them.
class_name Hangout
extends Control

signal closed

const SCENE := "res://scenes/hangout.tscn"
const COLS: int = 4

## The heroine picked when it opens (empty: one with a heart ready, else the advisor).
var preselect: StringName = &""
var selected: StringName = &""
var run: RunState
var profile: Profile
var host: Node

var _cards: Dictionary = {}   # id -> HeroineCard
var _order: Array[HeroineCard] = []
var _info: RichTextLabel
var _info_heart: HeartIcon
var _cost: Label
var _seal: WaxSeal
var _back: IronButton
var _player: EveningPlayer
var _rng := RandomNumberGenerator.new()


## Lays the Hang Out screen over the current scene (or `on`). Returns it; listen to `closed` if needed.
static func open(p_preselect: StringName = &"", on: Node = null) -> Hangout:
	var h: Hangout = (load(SCENE) as PackedScene).instantiate()
	h.preselect = p_preselect
	var tree := Engine.get_main_loop() as SceneTree
	h.host = on if on != null else tree.current_scene
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.name = "HangoutLayer"
	(h.host if h.host != null else tree.root).add_child(layer)
	layer.add_child(h)
	return h


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Period.theme()   # a CanvasLayer cuts the theme off from the screen under it
	add_to_group(&"focus_overlay")   # closing the pause menu gives focus back here (Game.close_pause)
	run = Game.run if Game.run != null and not Game.run.is_over() else null
	profile = Bond.profile()
	_rng.randomize()
	add_child(Period.cover(load("res://art/ui/plates/yard.jpg"), 0.35))
	_build()
	selected = _first_pick()
	refresh()
	if preselect != &"" and _cards.has(preselect):
		_seal.grab_focus()
	else:
		(_cards[selected] as HeroineCard).grab_focus()


func _first_pick() -> StringName:
	if preselect != &"" and _cards.has(preselect):
		return preselect
	var ready: Array[StringName] = Bond.ready_heroines(profile)
	if not ready.is_empty():
		return ready[0]
	if run != null and _cards.has(run.advisor):
		return run.advisor
	return Bond.HEROINES[0]


func _build() -> void:
	var p := PeriodPanel.new()
	p.shape = PeriodPanel.Shape.ARCH
	p.arch_height = 70.0
	p.title = "Hang out tonight"
	p.ribbon_blue = true
	p.pad = Vector4(60, 0, 60, 26)
	p.custom_minimum_size = Vector2(1080, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var sub := HBoxContainer.new()
	sub.alignment = BoxContainer.ALIGNMENT_CENTER
	sub.add_theme_constant_override("separation", 6)
	sub.add_child(Period.label("Spend the evening with someone. It costs", 19, Period.INK2))
	var coin := Coin.new()
	coin.radius = 10.0
	coin.value = ""
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub.add_child(coin)
	_cost = Period.label("3", 19, Period.GOLD_DARK, Period.XBOLD_FONT)
	sub.add_child(_cost)
	sub.add_child(Period.label("and gives +%d bond." % Bond.HANG_OUT, 19, Period.INK2))
	v.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for id: StringName in Bond.HEROINES:
		var d: UnitData = Game.content.unit_by_id(id)
		if d == null:
			continue
		var card := HeroineCard.new()
		card.unit = d
		card.pressed.connect(_on_card.bind(id))
		card.focus_entered.connect(_on_card_focus.bind(id))
		grid.add_child(card)
		_cards[id] = card
		_order.append(card)
	v.add_child(grid)
	var info_row := HBoxContainer.new()
	info_row.alignment = BoxContainer.ALIGNMENT_CENTER
	info_row.add_theme_constant_override("separation", 6)
	_info_heart = HeartIcon.new()
	_info_heart.heart_size = 16.0
	_info_heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_row.add_child(_info_heart)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_theme_color_override("default_color", Period.INK)
	_info.add_theme_font_size_override("normal_font_size", 18)
	info_row.add_child(_info)
	v.add_child(info_row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 22)
	_back = IronButton.new()
	_back.text = "Back"
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(close)
	buttons.add_child(_back)
	_seal = WaxSeal.new()
	_seal.radius = 54.0
	_seal.font_size = 24
	_seal.pressed.connect(_hang_out)
	buttons.add_child(_seal)
	v.add_child(buttons)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_top = 40
	c.add_child(p)
	add_child(c)
	_wire_focus()


## Explicit focus links, so a controller never leaves the overlay for the screen under it.
func _wire_focus() -> void:
	var n: int = _order.size()
	for i: int in n:
		var card: HeroineCard = _order[i]
		var row: int = i / COLS
		var col: int = i % COLS
		var left: HeroineCard = _order[row * COLS + (col - 1 + COLS) % COLS] if row * COLS + (col - 1 + COLS) % COLS < n else card
		var right: HeroineCard = _order[row * COLS + (col + 1) % COLS] if row * COLS + (col + 1) % COLS < n else card
		card.focus_neighbor_left = card.get_path_to(left)
		card.focus_neighbor_right = card.get_path_to(right)
		card.focus_neighbor_top = card.get_path_to(_order[i - COLS]) if i - COLS >= 0 else card.get_path_to(card)
		card.focus_neighbor_bottom = card.get_path_to(_order[i + COLS]) if i + COLS < n else card.get_path_to(_seal)
		card.focus_next = card.get_path_to(_order[i + 1]) if i + 1 < n else card.get_path_to(_back)
		card.focus_previous = card.get_path_to(_order[i - 1]) if i > 0 else card.get_path_to(_seal)
	_back.focus_neighbor_left = _back.get_path_to(_back)
	_back.focus_neighbor_right = _back.get_path_to(_seal)
	_back.focus_neighbor_bottom = _back.get_path_to(_back)
	_back.focus_next = _back.get_path_to(_seal)
	_back.focus_previous = _back.get_path_to(_order[n - 1])
	_seal.focus_neighbor_left = _seal.get_path_to(_back)
	_seal.focus_neighbor_right = _seal.get_path_to(_seal)
	_seal.focus_neighbor_bottom = _seal.get_path_to(_seal)
	_seal.focus_next = _seal.get_path_to(_order[0])
	_seal.focus_previous = _seal.get_path_to(_back)
	_relink_up()


## Back and the seal go up to the heroine you picked.
func _relink_up() -> void:
	if selected == &"" or not _cards.has(selected):
		return
	var card: HeroineCard = _cards[selected]
	_back.focus_neighbor_top = _back.get_path_to(card)
	_seal.focus_neighbor_top = _seal.get_path_to(card)


func refresh() -> void:
	var price: int = Bond.price(profile, run)
	_cost.text = str(Bond.PRICE_FIRST) if run == null else (str(price) if price > 0 else "nothing today")
	for id: StringName in _cards:
		var card: HeroineCard = _cards[id]
		card.bond = Bond.bond_of(profile, id)
		card.seen = Bond.hearts_seen(profile, id)
		card.ready_hearts = Bond.hearts_ready(profile, id)
		card.status = Bond.status_text(profile, run, id)
		card.done = Bond.done_today(run, id)
		card.picked = id == selected
		card.queue_redraw()
	_relink_up()
	var d: UnitData = Game.content.unit_by_id(selected)
	var name: String = d.short_name if d != null else String(selected)
	var why: String = Bond.blocked_reason(profile, run, selected)
	var heart: int = Bond.next_heart(profile, selected)
	_info_heart.visible = heart > 0
	if run == null:
		_info.text = "[i]Hang Out costs gold, so you can do it in the day during a run.[/i]"
	elif Bond.done_today(run, selected):
		_info.text = "You already spent today's evening with [b]%s[/b]. Pick someone else." % name
	elif heart > 0:
		_info.text = "[b]%s[/b] has heart %d ready. Hanging out with her plays it." % [name, heart]
	elif Bond.full_this_run(run, selected):
		_info.text = "[b]%s[/b]: bond is full for this run. A Hang Out still plays a short evening." % name
	else:
		var b: int = Bond.bond_of(profile, selected)
		if b >= Bond.HEROINE_MAX:
			_info.text = "[b]%s[/b]: all 5 hearts. A Hang Out plays a short evening." % name
		else:
			var next_at: int = (b / Bond.HEART_STEP + 1) * Bond.HEART_STEP
			_info.text = "[b]%s[/b]: bond %d of %d. Her next heart comes at %d." % [name, b, Bond.HEROINE_MAX, next_at]
	if why != "" and run != null and not Bond.done_today(run, selected):
		_info.text += " [color=#9a2a20]%s[/color]" % why
	var p_text: String = "free" if price == 0 else str(price)
	_seal.text = "Hang out\n%s" % p_text
	_seal.disabled = run == null


func _on_card(id: StringName) -> void:
	selected = id
	refresh()
	_seal.grab_focus()


func _on_card_focus(id: StringName) -> void:
	if _player != null:
		return
	selected = id
	refresh()


func _hang_out() -> void:
	if _player != null:
		return
	var id: StringName = selected
	var d: UnitData = Game.content.unit_by_id(id)
	var r: Dictionary = Bond.hang_out(profile, run, id)
	if not bool(r.get("ok", false)):
		Toast.show_text(self, String(r.get("why", "")))
		return
	var heart: int = int(r["heart"])
	var lines: Array[String] = []
	var heading: String = d.short_name
	if heart > 0:
		heading = "Heart %d · %s" % [heart, d.short_name]
		lines.append("[Heart %d for %s is being written]" % [heart, d.short_name])
	else:
		lines = ShortEvenings.lines_for(ShortEvenings.pick_for(id, _rng), d.short_name)
	_player = EveningPlayer.make(d, lines, heading)
	_player.finished.connect(_after_evening.bind(id, r))
	add_child(_player)
	if host != null and host.has_method("refresh"):
		host.call("refresh")


func _after_evening(id: StringName, r: Dictionary) -> void:
	if _player != null:
		_player.queue_free()
		_player = null
	var d: UnitData = Game.content.unit_by_id(id)
	var note: String = "+%d bond with %s." % [int(r["gained"]), d.short_name]
	if int(r["gained"]) == 0:
		note = "%s's bond is full for this run." % d.short_name
	if int(r["hearts"]) > 0:
		note += " Heart %d is ready!" % (Bond.hearts_seen(profile, id) + Bond.hearts_ready(profile, id))
	refresh()
	Toast.show_text(self, note)
	(_cards[id] as HeroineCard).grab_focus()


func close() -> void:
	if is_queued_for_deletion():
		return
	remove_from_group(&"focus_overlay")
	var layer: Node = get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	else:
		queue_free()
	closed.emit()
	if host != null and is_instance_valid(host):
		if host.has_method("refresh"):
			host.call("refresh")
		if host.has_method("restore_focus"):
			host.call_deferred("restore_focus")


func restore_focus() -> void:
	if _player != null:
		_player.grab_focus()
	elif _cards.has(selected):
		(_cards[selected] as HeroineCard).grab_focus()


func _unhandled_input(e: InputEvent) -> void:
	if _player == null and e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## One heroine: her medal, name, what a Hang Out plays, and her bond bar with 5 hearts.
class HeroineCard extends PeriodButton:
	var unit: UnitData
	var bond: int = 0
	var seen: int = 0
	var ready_hearts: int = 0
	var status: String = ""
	var done: bool = false
	var picked: bool = false
	var _medal: Portrait
	var _t: float = 0.0

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(220, 196)

	func _ready() -> void:
		_medal = Portrait.new()
		_medal.radius = 50.0
		_medal.set_unit(unit)
		_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_medal.position = Vector2((custom_minimum_size.x - 110.0) * 0.5, 4)
		_medal.size = Vector2(110, 110)
		add_child(_medal)

	func _process(d: float) -> void:
		if ready_hearts > 0:
			_t += d
			queue_redraw()
		if _medal != null:
			_medal.position.x = (size.x - 110.0) * 0.5
			_medal.dim = done

	func _draw() -> void:
		var cx: float = size.x * 0.5
		if picked or lit():
			var a: float = 0.2 if picked else 0.1
			draw_colored_polygon(Period.round_rect(Rect2(Vector2(6, 0), size - Vector2(12, 0)), 14.0), Color(0.55, 0.36, 0.12, a))
		if picked:
			Period.outline(self, Period.round_rect(Rect2(Vector2(6, 0), size - Vector2(12, 0)), 14.0), Color(Period.GOLD_DARK, 0.8), 2.0)
		if ready_hearts > 0 and not done:
			var pulse: float = 0.5 + 0.5 * sin(_t * 3.2)
			for i: int in 6:
				draw_circle(Vector2(cx, 59), 60.0 + 10.0 * float(6 - i) / 6.0 + 2.0 * pulse, Color(1.0, 0.45, 0.6, 0.05 + 0.03 * pulse))
		var ink: Color = Period.INK if not done else Period.INK3
		Period.text_centered(self, Period.TITLE_FONT, 26, unit.short_name, Vector2(cx, 130), Period.RED_TEXT if lit() else ink)
		var st_col: Color = Period.INK2
		if ready_hearts > 0 and not done:
			st_col = Color("b0304e")
		Period.text_centered(self, Period.BOLD_FONT, 15, status, Vector2(cx, 152), st_col)
		# bond bar
		var bar := Rect2(cx - 80.0, 166.0, 160.0, 8.0)
		draw_colored_polygon(Period.round_rect(bar.grow(1.5), 5.0), Color(Period.OAK, 0.8))
		draw_colored_polygon(Period.round_rect(bar, 4.0), Color(0.2, 0.13, 0.08, 0.5))
		var f: float = clampf(float(bond) / Bond.HEROINE_MAX, 0.0, 1.0)
		if f > 0.0:
			draw_colored_polygon(Period.round_rect(Rect2(bar.position, Vector2(maxf(8.0, bar.size.x * f), bar.size.y)), 4.0), unit.color.lightened(0.1))
		for k: int in range(1, Bond.HEARTS):
			var x: float = bar.position.x + bar.size.x * k / Bond.HEARTS
			draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(0, 0, 0, 0.35), 1.0)
		var pulse2: float = 0.5 + 0.5 * sin(_t * 3.2)
		for k: int in Bond.HEARTS:
			var st: HeartIcon.State = HeartIcon.State.EMPTY
			if k < seen:
				st = HeartIcon.State.FULL
			elif k < seen + ready_hearts:
				st = HeartIcon.State.READY
			var x: float = bar.position.x + bar.size.x * (k + 0.5) / Bond.HEARTS
			HeartIcon.paint(self, Vector2(x, 186), 11.0, st, pulse2)
