## The castle grounds (GDD section 6). By day: walk the buildings and buy what they sell with gold.
## Between runs: build and upgrade buildings, and raise the castle level, with Renown.
## Mouse: click a building. Controller: the stick steps to the nearest building in that direction on the
## map, accept opens its panel, back returns to the buildings, then to the wall (or the title). While the
## panel (or anything else that isn't a building) has the focus, the stick moves inside it as usual.
class_name CastleGrounds
extends Control

## The building to open on (the day screen sets it for buys where you pick something).
static var open_at: StringName = &""

const YARD: Texture2D = preload("res://art/ui/plates/yard.jpg")
const YARD_EMPTY: Texture2D = preload("res://art/castle/yard_empty.jpg")
const PANEL_W: float = 380.0
## The castle level "building" in the walk order (between runs only).
const CASTLE: StringName = &"castle"

var run: RunState
var profile: Profile
## True in the day of a run; false between runs.
var day: bool = false

var _bg: TextureRect
var _plots: Control
var _spots: Array[CastleSpot] = []
var _castle_btn: IronButton
var _sel: StringName = &""
var _panel: PeriodPanel
var _body: VBoxContainer
var _money: Coin
var _renown_mark: RenownMark
var _hint: Label
var _money_label: Label
var _head: Label
var _back: Control
var _start: WaxSeal
## A buy waiting for its pick, or null.
var _picking: DayBuy


func _ready() -> void:
	profile = Game.profile
	if profile == null:
		profile = Profile.new()
	run = Game.run
	day = run != null and run.is_day()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = TextureRect.new()
	_bg.texture = YARD
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_bg)
	_plots = Control.new()
	_plots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_plots)
	for b: BuildingData in Castle.all():
		var s := CastleSpot.new()
		s.building = b
		s.blue = not day
		s.pressed.connect(_on_spot.bind(b.id))
		s.focus_entered.connect(_on_spot_focus.bind(b.id))
		_spots.append(s)
		add_child(s)
	_spots.sort_custom(func(a: CastleSpot, b: CastleSpot) -> bool: return a.building.spot.x < b.building.spot.x)
	_build_header()
	_build_panel()
	_build_footer()
	resized.connect(_layout)
	_refresh_spots()
	_layout()
	var first: StringName = open_at if open_at != &"" else &"keep"
	open_at = &""
	if not day and Tutorial.building(profile) and Tutorial.next_build(profile) != &"":   # r3tut: the build tutorial
		first = Tutorial.next_build(profile)   # r3tut
	_select(first)
	if first != &"keep":
		_focus_panel()
	else:
		_spot(first).grab_focus()
	CastleTips.check(self)   # r3tut


## r3tut: a tip closed; the next one may be due.
func tips_next() -> void:
	CastleTips.check(self)


# ---------------------------------------------------------------- the picture

## The yard covers the screen (cropped like CSS cover); building spots and plots follow it.
func _cover() -> Array:
	var ts: Vector2 = YARD.get_size()
	var k: float = maxf(size.x / ts.x, size.y / ts.y)
	var off: Vector2 = (size - ts * k) * 0.5
	return [k, off]


func _to_screen(p: Vector2) -> Vector2:
	var c: Array = _cover()
	return p * float(c[0]) + (c[1] as Vector2)


func _layout() -> void:
	var c: Array = _cover()
	_bg.position = c[1]
	_bg.size = YARD.get_size() * float(c[0])
	for s: CastleSpot in _spots:
		s.position = _to_screen(s.building.spot) - s.center_offset()
	_draw_plots()
	_place_panel()


## Buildings you haven't built: their plot shows bare ground (from the empty yard picture). Buildings
## that are part of the walls stay standing but go grey.
func _draw_plots() -> void:
	for ch: Node in _plots.get_children():
		ch.queue_free()
	for b: BuildingData in Castle.all():
		if Castle.level(profile, b.id) > 0 or b.plot.is_empty():
			continue
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		for p: Vector2 in b.plot:
			pts.append(_to_screen(p))
		poly.polygon = pts
		poly.uv = b.plot
		poly.texture = YARD_EMPTY
		_plots.add_child(poly)


# ---------------------------------------------------------------- header, footer, panel

func _build_header() -> void:
	var r := Ribbon.new()
	r.blue = not day
	r.font_size = 22
	if day:
		var et: EnemyTypeData = run.enemy_type_for(run.night)
		r.text = "Castle grounds, day %d. Tonight: %s" % [run.night, et.display_name if et != null else "enemies"]
	else:
		r.text = "Castle Greywall, between runs"
	r.position = Vector2(40, 14)
	add_child(r)
	r.reset_size()
	var pill := HBoxContainer.new()
	pill.add_theme_constant_override("separation", 8)
	pill.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	pill.position = Vector2(-90, 14)
	_money = Coin.new()
	_money.radius = 26.0
	_money.visible = day
	pill.add_child(_money)
	# Renown has its own mark: never the gold coin
	_renown_mark = RenownMark.new()
	_renown_mark.radius = 26.0
	_renown_mark.visible = not day
	pill.add_child(_renown_mark)
	_money_label = Period.shadowed(Period.label("", 24, Period.GOLD, Period.XBOLD_FONT), Color(0, 0, 0, 0.9), 2)
	_money_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(_money_label)
	add_child(pill)
	_castle_btn = IronButton.new()
	_castle_btn.position = Vector2(30, 76)
	_castle_btn.pressed.connect(func() -> void:
		_select(CASTLE)
		_focus_panel())
	add_child(_castle_btn)
	_hint = Period.shadowed(Period.label(hint_text(), Period.SMALL, Period.CREAM, Period.BOLD_FONT), Color(0, 0, 0, 0.9), 2)
	_hint.position = Vector2(34, 132)
	_hint.visible = _hint.text != ""
	add_child(_hint)


## One tip for new players: in the day, what the gold dots mean; after the first run, what to build first.
func hint_text() -> String:
	if not day and Tutorial.building(profile):   # r3tut: the build tutorial's tips say it
		return ""
	if day:
		return "Buildings with a gold dot have something to buy today." if run.night <= 2 else ""
	if profile.runs_played > 1:
		return ""
	var nb: Dictionary = next_build(profile)
	if nb.is_empty() or not bool(nb["can"]):
		return ""
	return "Spend your Renown: try the %s for %d." % [nb["name"], int(nb["cost"])]


## The cheapest building you can build or upgrade now ("can": true), else the cheapest you can't afford
## yet: {"id", "name", "cost", "can"}. {} when everything open is at its top level.
static func next_build(p: Profile) -> Dictionary:
	var best: Dictionary = {}
	for b: BuildingData in Castle.all():
		var cost: int = Castle.next_cost(p, b.id)
		if cost <= 0:
			continue
		var why: String = Castle.why_not(p, b.id)
		var can: bool = why == ""
		if not can and not why.begins_with("You need"):
			continue   # locked by the castle level
		var better: bool = best.is_empty() or (can and not bool(best["can"])) or (can == bool(best["can"]) and cost < int(best["cost"]))
		if better:
			best = {"id": b.id, "name": b.display_name, "cost": cost, "can": can}
	return best


func _build_panel() -> void:
	_panel = PeriodPanel.new()
	_panel.ribbon_blue = not day
	_panel.pad = Vector4(24, 16, 24, 22)
	_panel.custom_minimum_size = Vector2(PANEL_W, 0)
	add_child(_panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_panel.add_child(_body)


func _place_panel() -> void:
	if _panel == null:
		return
	var at: Vector2 = Vector2(size.x * 0.3, 0)
	if _sel != CASTLE and _sel != &"":
		at = _to_screen(Castle.by_id(_sel).spot)
	var right: bool = at.x < size.x * 0.62
	_panel.position = Vector2(size.x - PANEL_W - 28.0 if right else 28.0, 96.0 if right else 150.0)


func _build_footer() -> void:
	if day:
		var back := IronButton.new()
		back.text = "Back to the wall"
		back.font_size = 21
		back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		back.position = Vector2(34, -78)
		back.pressed.connect(_leave)
		add_child(back)
		_back = back
	else:
		# the main action is the wax seal at the bottom right, Back (the title) at the bottom left
		_start = WaxSeal.new()
		_start.text = "New\nrun"
		_start.radius = 60.0
		_start.font_size = 26
		_start.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_start.position = Vector2(-170, -170)
		_start.pressed.connect(func() -> void: Game.ask_new_run(self))
		add_child(_start)
		var title := IronButton.new()
		title.text = "Title"
		title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		title.position = Vector2(34, -78)
		title.pressed.connect(_leave)
		add_child(title)
		_back = title


func _leave() -> void:
	if day:
		Game.goto(Game.DAY)
	else:
		Game.quit_to_title()


# ---------------------------------------------------------------- picking a building

func _spot(id: StringName) -> CastleSpot:
	for s: CastleSpot in _spots:
		if s.building.id == id:
			return s
	return null


## The walk order for left / right: the castle level first (between runs), then left to right.
func _order() -> Array[StringName]:
	var out: Array[StringName] = []
	if not day:
		out.append(CASTLE)
	for s: CastleSpot in _spots:
		out.append(s.building.id)
	return out


func _on_spot(id: StringName) -> void:
	_select(id)
	_focus_panel()


func _on_spot_focus(id: StringName) -> void:
	if _sel != id:
		_select(id)


func _select(id: StringName) -> void:
	_sel = id
	_picking = null
	for s: CastleSpot in _spots:
		s.selected = s.building.id == id
	_refresh_panel()
	_place_panel()


func _input(e: InputEvent) -> void:
	if Game.top_overlay() != null:   # a Hang Out or a yes / no box is open over the grounds
		return
	var dir := Vector2.ZERO
	if e.is_action_pressed("ui_left"):
		dir = Vector2.LEFT
	elif e.is_action_pressed("ui_right"):
		dir = Vector2.RIGHT
	elif e.is_action_pressed("ui_up"):
		dir = Vector2.UP
	elif e.is_action_pressed("ui_down"):
		dir = Vector2.DOWN
	if dir == Vector2.ZERO:
		return
	# Only while a building (or the castle level) has the focus: the panel keeps its own moves.
	var f: Control = get_viewport().gui_get_focus_owner()
	if f == null or not (f is CastleSpot or f == _castle_btn):
		return
	var next: StringName = step_from(_sel, dir)
	if next == &"":
		if dir == Vector2.DOWN or dir == Vector2.UP:
			return   # nothing that way: let the focus go to the buttons below as usual
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	_select(next)
	if next == CASTLE:
		_castle_btn.grab_focus()
	else:
		_spot(next).grab_focus()


## Where each stop of the walk is on screen: the buildings' spots, and the castle level button.
func _points() -> Dictionary:
	var out: Dictionary = {}
	if not day:
		out[CASTLE] = _castle_btn.position + _castle_btn.size * 0.5
	for s: CastleSpot in _spots:
		out[s.building.id] = _to_screen(s.building.spot)
	return out


## The stop nearest to `from` in direction `dir`, or &"" when there's none that way.
func step_from(from: StringName, dir: Vector2) -> StringName:
	return nearest_in(_points(), from, dir)


## Pure: among `points` (id -> position), the one in direction `dir` from `from` that is closest, counting
## sideways distance double so the step goes the way you pushed.
static func nearest_in(points: Dictionary, from: StringName, dir: Vector2) -> StringName:
	if not points.has(from):
		return &""
	var at: Vector2 = points[from]
	var best: StringName = &""
	var best_score: float = INF
	for id: Variant in points:
		if id == from:
			continue
		var d: Vector2 = (points[id] as Vector2) - at
		var along: float = d.dot(dir)
		if along <= 1.0:
			continue
		var side: float = absf(d.dot(Vector2(-dir.y, dir.x)))
		if side > along * 2.0:
			continue   # more sideways than the way you pushed
		var score: float = along + side * 2.0
		if score < best_score:
			best_score = score
			best = id
	return best


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	var f: Control = get_viewport().gui_get_focus_owner()
	if _picking != null:
		_picking = null
		_refresh_panel()
		_focus_panel()
	elif f != null and _panel.is_ancestor_of(f):
		if _sel == CASTLE:
			_castle_btn.grab_focus()
		else:
			_spot(_sel).grab_focus()
	else:
		_leave()


func _focus_panel() -> void:
	await get_tree().process_frame
	for c: Node in _all_children(_body):
		var b := c as BaseButton
		if b != null and b.focus_mode != Control.FOCUS_NONE and b.is_visible_in_tree():
			b.grab_focus()
			return


func _all_children(n: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c: Node in n.get_children():
		out.append(c)
		out.append_array(_all_children(c))
	return out


## Restores focus after the pause menu closes.
func restore_focus() -> void:
	if _sel == CASTLE:
		_castle_btn.grab_focus()
	elif _spot(_sel) != null:
		_spot(_sel).grab_focus()


# ---------------------------------------------------------------- refresh

func _refresh_spots() -> void:
	_castle_btn.text = "Castle level %d" % profile.castle_level
	if _start != null:   # r3tut: run 1 waits for the build tutorial
		_start.disabled = Tutorial.building(profile)   # r3tut
	if day:
		_money.value = ""
		_money_label.text = "%d gold" % run.gold
	else:
		_money_label.text = "%d Renown" % profile.renown
		if _hint != null:
			_hint.text = hint_text()
			_hint.visible = _hint.text != ""
	for s: CastleSpot in _spots:
		var id: StringName = s.building.id
		var lvl: int = run.building_level(id) if day else Castle.level(profile, id)
		s.built = lvl > 0
		if day:
			s.dot = false
			for d: DayBuy in CastleBuys.for_building(run, id):
				if d.can_buy and Pacing.is_open(profile, d.id):   # r3tut
					s.dot = true
		else:
			s.dot = Castle.why_not(profile, id) == ""
		s.queue_redraw()


func _refresh() -> void:
	_refresh_spots()
	_refresh_panel()
	_draw_plots()


func _clear_body() -> void:
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _refresh_panel() -> void:
	_clear_body()
	if _sel == CASTLE:
		_castle_panel()
	elif _picking != null:
		_pick_panel()
	elif day:
		_day_panel(Castle.by_id(_sel))
	else:
		_meta_panel(Castle.by_id(_sel))
	_panel.reset_size()
	CastleTips.check(self)   # r3tut


func _sub(text: String) -> Label:
	var l := Period.label(text, 18, Period.INK3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _text(text: String, size: int = 17, col: Color = Period.INK, font: Font = Period.BODY_FONT) -> Label:
	var l := Period.label(text, size, col, font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(PANEL_W - 52.0, 0)
	return l


# ---------------------------------------------------------------- in the day

func _day_panel(b: BuildingData) -> void:
	_panel.title = b.display_name
	var lvl: int = run.building_level(b.id)
	if lvl <= 0:
		_body.add_child(_sub("Not built yet"))
		_body.add_child(_text(b.about))
		_body.add_child(_text("Build it with Renown between runs.", 17, Period.INK2, Period.ITALIC_FONT))
		return
	_body.add_child(_sub("Level %d" % lvl))
	match b.id:
		&"walls":
			_body.add_child(_text("Your builders fix %d health every dawn. Your castle has %d more max health." % [lvl, RunState.WALLS_HEALTH * lvl], 16, Period.INK2))
		&"barracks":
			_body.add_child(_text(b.level_texts[lvl - 1], 16, Period.INK2))
		&"watchtower":
			_scout_lines()
	var lines: Array[DayBuy] = CastleBuys.for_building(run, b.id)
	for bd: BuyData in b.buys:
		var row := BuyLine.new()
		row.title = bd.display_name
		row.kind = bd.kind
		if bd.level_needed > lvl:
			row.locked = true
			row.effect = bd.text_at(lvl)
			row.why = "Needs %s level %d." % [b.display_name, bd.level_needed]
			row.focus_mode = Control.FOCUS_NONE
		else:
			var line: DayBuy = null
			for d: DayBuy in lines:
				if d.id == bd.id:
					line = d
			if not Pacing.is_open(profile, bd.id):   # r3tut: opens on a later day (GDD rule 11)
				row.locked = true
				row.effect = bd.text_at(lvl)
				row.why = Tips.line("later_why")
				row.focus_mode = Control.FOCUS_NONE
			elif line == null:
				row.locked = true
				row.effect = bd.text_at(lvl)
				row.why = "All bought for this run." if bd.id != &"upgrade_keep" else "Your shop already sells every unit."
				row.focus_mode = Control.FOCUS_NONE
			else:
				row.effect = line.effect_text
				row.price = line.price
				row.short = not line.can_buy
				row.why = _why_text(bd, line)
				row.pressed.connect(_buy.bind(line))
				row.set_meta(&"buy_id", String(bd.id))   # r3tut: its first-time tip
		_body.add_child(row)
	if b.id == &"great_hall":
		var hang := BuyLine.new()
		hang.title = "Hang Out"
		hang.kind = &""
		hang.effect = "Spend the evening with one of the heroines."
		hang.price = Bond.price(Bond.profile(), run)
		hang.pressed.connect(_hang_out)
		_body.add_child(hang)


func _why_text(bd: BuyData, line: DayBuy) -> String:
	if not line.can_buy:
		return line.why_not
	var parts: PackedStringArray = []
	var wait: int = CastleBuys.wait_for(run, bd)
	if bd.kind == &"night" and wait > 0:
		parts.append("After use, rests %d night%s" % [wait, "" if wait == 1 else "s"])
	if bd.camp:
		parts.append("one Camp order a night")
	if line.power and run.power_today >= CastleBuys.SURCHARGE_FROM - 1:
		parts.append("+%d gold: it's your %s power buy tonight" % [CastleBuys.surcharge(run.power_today), _nth(run.power_today + 1)])
	var t: String = ", ".join(parts)
	return t.substr(0, 1).to_upper() + t.substr(1) if t != "" else ""


func _nth(n: int) -> String:
	match n:
		1:
			return "1st"
		2:
			return "2nd"
		3:
			return "3rd"
	return "%dth" % n


func _scout_lines() -> void:
	var ahead: int = CastleBuys.scout_nights(run)
	for n: int in range(run.night + 1, mini(RunState.NIGHTS, run.night + ahead) + 1):
		var et: EnemyTypeData = run.enemy_type_for(n)
		var mods: PackedStringArray = []
		for m: NightModifierData in run.modifiers_for(n):
			mods.append(m.display_name)
		var t: String = "Night %d: %s" % [n, et.display_name if et != null else "?"]
		if not mods.is_empty():
			t += " with " + " and ".join(mods)
		_body.add_child(_text(t, 16, Period.INK2))


func _buy(line: DayBuy) -> void:
	if line.pick != &"" and line.can_buy:
		_picking = line
		_refresh_panel()
		_focus_panel()
		return
	if not run.buy_day(line.id):
		Toast.show_text(self, _no_text(line))
		return
	AudioDirector.cue(&"gold")
	Toast.show_text(self, "Bought. %d gold left." % run.gold)
	_after_buy()


func _no_text(line: DayBuy) -> String:
	if line.need_gold > 0 or line.price > run.gold:
		return CastleBuys.need_gold_text(line.price - run.gold)
	return line.why_not if line.why_not != "" else "You can't buy that now."


func _after_buy() -> void:
	var f: Control = get_viewport().gui_get_focus_owner()
	var idx: int = f.get_index() if f != null and f.get_parent() == _body else 0
	_refresh()
	await get_tree().process_frame
	var kids: Array[Node] = _body.get_children()
	for i: int in range(mini(idx, kids.size() - 1), kids.size()):
		var b := kids[i] as BaseButton
		if b != null and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return
	_focus_panel()


func _pick_panel() -> void:
	var line: DayBuy = _picking
	_panel.title = line.display_name
	var what: String = "Pick one"
	match line.pick:
		&"hire", &"guard":
			what = "Pick 1. It joins your bench right away."
		&"unit_1star":
			what = "Pick a 1-star unit. It becomes a 2-star."
		&"trait":
			what = "Pick a trait."
		&"heroine":
			what = "Pick a heroine."
		&"boon":
			what = "Your boon for the rest of the run." if run.building_level(&"chapel") <= 1 else "Pick a boon for the rest of the run."
	_body.add_child(_sub(what))
	for o: Dictionary in CastleBuys.options(run, line.id):
		var row := BuyLine.new()
		row.title = String(o["label"])
		row.kind = &""
		row.effect = String(o["sub"])
		row.price = int(o["price"])
		row.short = run.gold < row.price
		row.pressed.connect(_buy_pick.bind(line, o["value"]))
		_body.add_child(row)
	var back := IronButton.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void:
		_picking = null
		_refresh_panel()
		_focus_panel())
	_body.add_child(back)


func _buy_pick(line: DayBuy, value: Variant) -> void:
	if not run.buy_day(line.id, value):
		var need: int = 0
		for o: Dictionary in CastleBuys.options(run, line.id):
			if o["value"] == value:
				need = int(o["price"]) - run.gold
		Toast.show_text(self, "You need %d more gold." % need if need > 0 else "You can't buy that now.")
		return
	_picking = null
	AudioDirector.cue(&"gold")
	Toast.show_text(self, "Bought. %d gold left." % run.gold)
	_after_buy()


## The Great Hall's Hang Out: the Hang Out screen (src/hangout/) over the grounds.
func _hang_out() -> void:
	Hangout.open(&"", self)


## Called when a Hang Out closes (it may have cost gold).
func refresh() -> void:
	_refresh()


# ---------------------------------------------------------------- between runs

func _meta_panel(b: BuildingData) -> void:
	_panel.title = b.display_name
	var lvl: int = Castle.level(profile, b.id)
	var top: int = b.max_level()
	_body.add_child(_sub("Not built yet" if lvl <= 0 else ("Level %d" % lvl if lvl < top else "Level %d. It can't go higher." % lvl)))
	_body.add_child(_text(b.about))
	if top > 1 or not b.free:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 6)
		for i: int in top:
			var done: bool = i < lvl
			var font: Font = Period.XBOLD_FONT if i == lvl else Period.BODY_FONT
			var col: Color = Period.INK3 if done else Period.INK
			grid.add_child(Period.label("Level %d" % (i + 1), 16, col, Period.XBOLD_FONT))
			var t := Period.label(b.level_texts[i] if i < b.level_texts.size() else "", 15, col, font)
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.custom_minimum_size = Vector2(190, 0)
			grid.add_child(t)
			var cost: String = "Built" if done else ("Free" if b.costs[i] == 0 else "%d" % b.costs[i])
			var c := Period.label(cost, 16, Period.BLUE if not done else Period.INK3, Period.XBOLD_FONT)
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c.custom_minimum_size = Vector2(44, 0)
			grid.add_child(c)
		_body.add_child(grid)
	var sells: PackedStringArray = []
	for bd: BuyData in b.buys:
		sells.append(bd.display_name)
	if b.id == &"great_hall":
		sells.insert(0, "Hang Out")
	if not sells.is_empty():
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.custom_minimum_size = Vector2(PANEL_W - 52.0, 0)
		rt.add_theme_color_override("default_color", Period.INK)
		rt.add_theme_font_size_override("normal_font_size", 16)
		rt.add_theme_font_size_override("bold_font_size", 16)
		rt.text = "[b]In a run it sells:[/b] %s." % ", ".join(sells)
		_body.add_child(rt)
	var cost: int = Castle.next_cost(profile, b.id)
	if cost < 0:
		return
	var why: String = Castle.why_not(profile, b.id)
	if why != "":
		var w := _text(why + ".", 16, Period.RED_TEXT, Period.BOLD_FONT)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(w)
	var seal := WaxSeal.new()
	seal.blue = true
	seal.radius = 50.0
	seal.font_size = 22
	seal.text = "%s\n%d" % ["Build" if lvl <= 0 else "Upgrade", cost]
	if cost == 0:   # r3tut: the build tutorial's free buildings
		seal.text = Tips.line("build_free")   # r3tut
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seal.disabled = why != ""
	seal.focus_mode = Control.FOCUS_ALL
	seal.pressed.connect(_raise.bind(b.id))
	_body.add_child(seal)


func _raise(id: StringName) -> void:
	if Tutorial.building(profile):   # r3tut: the build tutorial builds them in order, free
		if not Tutorial.build(profile, id):   # r3tut
			Toast.show_text(self, Castle.why_not(profile, id) + ".")   # r3tut
			return   # r3tut
		AudioDirector.cue(&"build")
		var nb: StringName = Tutorial.next_build(profile)   # r3tut
		Toast.show_text(self, "%s built." % Castle.by_id(id).display_name)   # r3tut
		if nb != &"":   # r3tut
			_select(nb)   # r3tut
		_refresh()   # r3tut
		_focus_panel()   # r3tut
		return   # r3tut
	var was: int = Castle.level(profile, id)
	if not Castle.raise(profile, id):
		Toast.show_text(self, Castle.why_not(profile, id) + ".")
		return
	AudioDirector.cue(&"build")
	var b: BuildingData = Castle.by_id(id)
	Toast.show_text(self, ("%s built." if was <= 0 else "%s is level %d now.") % ([b.display_name] if was <= 0 else [b.display_name, was + 1]))
	_refresh()
	_focus_panel()


func _castle_panel() -> void:
	_panel.title = "Castle"
	var lvl: int = profile.castle_level
	_body.add_child(_sub("Castle level %d" % lvl))
	_body.add_child(_text("A bigger castle opens new buildings. You raise it with Renown.", 16, Period.INK2))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	for i: int in Castle.MAX_LEVEL:
		var done: bool = i < lvl
		var col: Color = Period.INK3 if done else Period.INK
		grid.add_child(Period.label("Level %d" % (i + 1), 16, col, Period.XBOLD_FONT))
		var t := Period.label(Castle.LEVEL_TEXTS[i], 15, col, Period.XBOLD_FONT if i == lvl else Period.BODY_FONT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(190, 0)
		grid.add_child(t)
		var c := Period.label("Free" if i == 0 else ("Built" if done else str(Castle.LEVEL_PRICES[i - 1])), 16, Period.BLUE if not done else Period.INK3, Period.XBOLD_FONT)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c.custom_minimum_size = Vector2(44, 0)
		grid.add_child(c)
	_body.add_child(grid)
	var price: int = Castle.castle_price(profile)
	if price < 0:
		return
	var needs: String = Castle.castle_needs(profile)
	if needs != "":
		_body.add_child(_text("Level %d also needs: %s" % [lvl + 1, needs], 16, Period.INK2, Period.ITALIC_FONT))
	if day:
		_body.add_child(_text("Raise it between runs.", 16, Period.INK2, Period.ITALIC_FONT))
		return
	var why: String = Castle.castle_why_not(profile)
	if why != "" and why != needs:
		_body.add_child(_text(why + ".", 16, Period.RED_TEXT, Period.BOLD_FONT))
	var seal := WaxSeal.new()
	seal.blue = true
	seal.radius = 50.0
	seal.font_size = 22
	seal.text = "Raise\n%d" % price
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seal.disabled = why != ""
	seal.pressed.connect(func() -> void:
		if not Castle.raise_castle(profile):
			Toast.show_text(self, Castle.castle_why_not(profile))
			return
		Toast.show_text(self, "Your castle is level %d now." % profile.castle_level)
		_refresh()
		_focus_panel())
	_body.add_child(seal)


## A line in a building's panel: moon (night buy) or banner (run buy), name, price, what it does,
## and a red line for waits and locks.
class BuyLine extends PeriodButton:
	var title: String = ""
	var effect: String = ""
	var why: String = ""
	var kind: StringName = &"night"
	var price: int = -1
	var short: bool = false
	var locked: bool = false

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(CastleGrounds.PANEL_W - 52.0, 0)

	func _get_minimum_size() -> Vector2:
		var w: float = CastleGrounds.PANEL_W - 52.0
		var lines: int = _lines(effect, w - 30.0, 15)
		return Vector2(w, 40.0 + lines * 18.0 + (20.0 if why != "" else 0.0))

	func _lines(t: String, w: float, fs: int) -> int:
		if t == "":
			return 0
		return maxi(1, ceili(Period.BODY_FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / maxf(1.0, w)) + 0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var box: PackedVector2Array = Period.round_rect(r, 10.0)
		var bg: Color = Color(1, 1, 1, 0.28) if not locked else Color(1, 1, 1, 0.12)
		if lit():
			bg = Color(1, 0.95, 0.8, 0.5)
		draw_colored_polygon(box, bg)
		if lit():
			Period.outline(self, box, Period.GOLD_DARK, 2.0)
		var ink: Color = Period.INK if not locked and not short else Period.INK3
		var x: float = 14.0
		if kind == &"night":
			draw_circle(Vector2(x + 6, 20), 8.0, ink)
			draw_circle(Vector2(x + 10, 17), 7.0, Color("efe2c2"))
			x += 24.0
		elif kind == &"run":
			draw_line(Vector2(x + 2, 12), Vector2(x + 2, 29), ink, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 3, 12), Vector2(x + 16, 15), Vector2(x + 3, 21)]), ink)
			x += 24.0
		elif locked:
			x += 0.0
		if locked:
			draw_rect(Rect2(x, 15, 12, 10), ink)
			draw_arc(Vector2(x + 6, 15), 4.5, PI, TAU, 12, ink, 2.0)
			x += 20.0
		draw_string(Period.XBOLD_FONT, Vector2(x, 26), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Period.RED_TEXT if lit() else ink)
		if price >= 0:
			Coin.paint(self, Vector2(size.x - 46, 20), 10.0, "", false)   # can't buy: red price, same gold coin
			draw_string(Period.XBOLD_FONT, Vector2(size.x - 32, 27), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Period.GOLD_DARK if not short else Period.RED_TEXT)
		draw_multiline_string(Period.BODY_FONT, Vector2(14, 50), effect, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 15, -1, Period.INK2 if not locked else Period.INK3)
		if why != "":
			draw_string(Period.BOLD_FONT, Vector2(14, size.y - 10), why, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 15, Period.RED_TEXT if (short or locked) else Period.GOLD_DARK)
