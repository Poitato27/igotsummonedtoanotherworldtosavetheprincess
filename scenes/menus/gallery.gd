## The Gallery (GDD §7, M3 stub): one row per unit with its bond bar; open a unit to see every chat (and
## heart scene) with ✓ when open, "new" when it hasn't played yet, or the exact requirement when locked.
## Open chats play again from here. Reads the profile; changes only which chats count as seen.
## Controller: up/down pick, A open / play, B back. Mouse works too.
class_name Gallery
extends Control

signal closed

var content: ContentSet = preload("res://data/run1_content.tres")
var dcfg: DayConfig = preload("res://data/day/day_config.tres")
var profile: Profile
var _menu: MenuList
var _chat: ChatView
var _unit: UnitData
## Her trophy page beside the list (GDD §9a): her arms, heart pips and the 5 heart stills.
var _trophy: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu = MenuList.new()
	_menu.close_on_back = true
	_menu.panel_width = 820.0
	add_child(_menu)
	_menu.closed.connect(_on_back)
	_trophy = PanelContainer.new()
	_trophy.visible = false
	_trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_trophy)
	_chat = ChatView.new()
	add_child(_chat)
	_chat.finished.connect(func(k: String) -> void:
		if profile != null and k != "" and not profile.seen_chats.has(k):
			profile.seen_chats.append(k)
			if _chat.last_pick >= 0 and k.ends_with("_heart2"):
				profile.remember_heart2(ChatBook.unit_of(k), _chat.last_pick)
			if RunFlow.saving:
				profile.save(RunFlow.profile_path)
		_menu.visible = true
		_show_unit(_unit))


func open() -> void:
	profile = Profile.load_or_new(RunFlow.profile_path) if RunFlow.saving else (RunFlow.profile if RunFlow.profile != null else Profile.new())
	visible = true
	_show_list()


func _points(u: UnitData) -> int:
	return profile.bond(u.id)


func _open_stage(u: UnitData) -> int:
	return BondRules.open_stage(dcfg, u, _points(u), profile.heart3_done.has(u.id), profile.heart5_done.has(u.id))


func _show_list() -> void:
	_unit = null
	_trophy.visible = false
	_menu.panel_width = 820.0
	_menu.offset_x = 0.0
	_menu.title = "Gallery"
	_menu.footer = "▲ ▼ pick · {A} open · {B} back"
	_menu.rows.clear()
	var units: Array[UnitData] = content.romance_options()
	var rest: Array[UnitData] = content.units.filter(func(u: UnitData) -> bool: return not u.is_romance())
	rest.sort_custom(func(a: UnitData, b: UnitData) -> bool: return a.cost < b.cost or (a.cost == b.cost and a.display_name < b.display_name))
	units.append_array(rest)
	for u: UnitData in units:
		var waiting: int = 0
		for st: int in range(1, _open_stage(u) + 1):
			var k: String = ChatBook.key(u, dcfg, st)
			if not profile.seen_chats.has(k) and not ChatBook.row(k).is_empty():
				waiting += 1
		var label: String = "%s%s   %s%s" % ["♥ " if u.is_romance() else "", u.display_name, BondRules.bar_text(dcfg, u, _points(u)), "   · new" if waiting > 0 else ""]
		if profile.best_difficulty.has(u.id):
			label += "   · " + best_text(profile.best_difficulty[u.id])
		_menu.add_button(label, _show_unit.bind(u), "%s. %s" % [u.title, "Win fights with %s on the board, or Hang Out in the day, to fill the bar." % ("her" if u.is_romance() else "them")])
	_menu.row = 0
	_menu._build_rows()
	_menu.visible = true
	_menu.redraw()


## A locked heart or step, exactly (GDD §7): "needs 40 bond · you have 36", or the challenge left.
func need_text(u: UnitData, st: int) -> String:
	var size: int = dcfg.romance_heart if BondRules.uses_hearts(dcfg, u) else dcfg.normal_step
	var pts: int = _points(u)
	if pts < st * size:
		var t: String = "needs %d bond · you have %d" % [st * size, pts]
		if BondRules.uses_hearts(dcfg, u) and st == 3 and not profile.heart3_done.has(u.id):
			t += " · and the Heart 3 challenge"
		return t
	if BondRules.uses_hearts(dcfg, u) and st >= 3 and not profile.heart3_done.has(u.id):
		if u.heart3_trait != null:
			return "Heart 3 challenge: win a fight with her and 3 other %s units" % u.heart3_trait.display_name
		return "Heart 3 challenge left"
	if BondRules.uses_hearts(dcfg, u) and st == 5:
		return "win a run with her as partner"
	return "locked"


## The same need, short enough for a still slot: "40 bond", "60 bond + challenge", "a won run".
func short_need(u: UnitData, st: int) -> String:
	var pts: int = _points(u)
	var t: String = "%d bond" % (st * dcfg.romance_heart) if pts < st * dcfg.romance_heart else ""
	if st >= 3 and not profile.heart3_done.has(u.id):
		t = (t + " + " if t != "" else "") + "Heart 3 challenge"
	elif st == 5 and t == "":
		t = "a won run as partner"
	return t if t != "" else "locked"


## Her trophy page (romance options): her arms, 5 heart pips, and 5 stills (Heart 1-2 are talk stills,
## Hearts 3-5 painted CGs). Stand-in stills are her card art until the PC paints them.
func _show_trophy(u: UnitData) -> void:
	for c: Node in _trophy.get_children():
		_trophy.remove_child(c)
		c.queue_free()
	if not u.is_romance():
		_trophy.visible = false
		_menu.panel_width = 820.0
		_menu.offset_x = 0.0
		return
	_menu.panel_width = 580.0
	_menu.offset_x = -250.0
	var house: Color = UiTheme.house(u.id)
	_trophy.add_theme_stylebox_override("panel", HeraldryStyle.banner(house.darkened(0.45)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_trophy.add_child(col)
	var arms := TextureRect.new()
	arms.texture = UiTheme.arms(u.id)
	arms.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arms.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arms.custom_minimum_size = Vector2(120, 144)
	col.add_child(arms)
	var open: int = _open_stage(u)
	var pips := Label.new()
	pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pips.add_theme_color_override("font_color", UiTheme.PINK)
	pips.add_theme_font_size_override("font_size", 28)
	pips.text = " ".join(PackedStringArray(range(5).map(func(i: int) -> String: return "♥" if i < open else "♡")))
	col.add_child(pips)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	var card: Texture2D = null
	if ResourceLoader.exists("res://art/cards/%s.jpg" % u.id):
		card = load("res://art/cards/%s.jpg" % u.id)
	for st: int in range(1, 6):
		grid.add_child(_still(u, st, st <= open, card))
	_trophy.visible = true
	_place_trophy.call_deferred()


## One still slot: the picture when open (Heart 1 still = her card art for now), else the exact need.
func _still(u: UnitData, st: int, is_open: bool, card: Texture2D) -> Control:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(160, 100)
	slot.add_theme_stylebox_override("panel", HeraldryStyle.sheet(Color(0.07, 0.06, 0.09, 0.95), false, 4.0, UiTheme.PARCH if is_open else UiTheme.GOLD_DIM))
	var stack := Control.new()
	slot.add_child(stack)
	if is_open and card != null and st == 1:
		var pic := TextureRect.new()
		pic.texture = card
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		stack.add_child(pic)
	var lbl := Label.new()
	lbl.theme_type_variation = "Small"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if is_open and st == 1 else VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", UiTheme.PARCH if is_open else UiTheme.MUTED)
	lbl.add_theme_color_override("font_outline_color", UiTheme.INK)
	lbl.add_theme_constant_override("outline_size", 4)
	if is_open:
		lbl.text = "Heart %d" % st if st == 1 else "Heart %d · still comes later" % st
	else:
		lbl.text = "Heart %d\n%s" % [st, short_need(u, st)]
	stack.add_child(lbl)
	return slot


func _place_trophy() -> void:
	if not _trophy.visible:
		return
	var vp: Vector2 = get_viewport_rect().size
	_trophy.reset_size()
	var sz: Vector2 = _trophy.get_combined_minimum_size()
	_trophy.size = sz
	_trophy.position = Vector2(vp.x * 0.5 + 60.0, maxf(16.0, (vp.y - sz.y) * 0.5))


## "Best win: Level 2" (or "Best win: Normal").
static func best_text(level: int) -> String:
	return "Best win: " + ("Normal" if level <= 0 else "Level %d" % level)


func _show_unit(u: UnitData) -> void:
	if u == null:
		_show_list()
		return
	_unit = u
	_show_trophy(u)
	_menu.title = "%s · %s" % [u.display_name, BondRules.bar_text(dcfg, u, _points(u))]
	_menu.footer = "▲ ▼ pick · {A} play · {B} back to the list"
	_menu.rows.clear()
	var open: int = _open_stage(u)
	_menu.add_button("About %s" % u.first_name(), func() -> void: pass, about_text(u))
	for st: int in range(1, ChatBook.stage_count(u, dcfg) + 1):
		var k: String = ChatBook.key(u, dcfg, st)
		var name: String = ("Heart %d" if BondRules.uses_hearts(dcfg, u) else "Step %d") % st
		if ChatBook.row(k).is_empty():
			_menu.add_button("%s · not written yet" % name, func() -> void: pass)
		elif st <= open:
			var tag: String = "new" if not profile.seen_chats.has(k) else "✓"
			_menu.add_button("%s · chat%s  %s" % [name, " + scene" if BondRules.uses_hearts(dcfg, u) else "", tag], _play.bind(k),
				"Rewards (art comes later): %s" % ("a new portrait" if st == 1 and not BondRules.uses_hearts(dcfg, u) else ("a new outfit" if not BondRules.uses_hearts(dcfg, u) else "a scene")))
		else:
			_menu.add_button("%s · %s" % [name, need_text(u, st)], func() -> void: pass, ChatBook.requirement(u, dcfg, st))
	if not BondRules.uses_hearts(dcfg, u):
		if open >= 2:
			var names := PackedStringArray(["First outfit", "Step 2 outfit"])
			_menu.add_button("Outfit · %s  (A to change)" % names[profile.outfit(u.id)], _toggle_outfit.bind(u),
				"Shown on the board and in chats. The new outfit art comes later; until then it shows other colors.")
		else:
			_menu.add_button("Outfit · Step 2 outfit locked", func() -> void: pass, "Reach Step 2 with %s to unlock a second outfit." % u.first_name())
	_menu.row = 0
	_menu._build_rows()
	_menu.visible = true
	_menu.redraw()


## The unit page text (GDD §7 Gallery): who she is, from writing/roster.csv.
static func about_text(u: UnitData) -> String:
	var w: Dictionary = WritingTable.find("roster.csv", "id", String(u.id))
	if w.is_empty():
		return u.title
	var head: String = "%s, %s. Age %s. %s." % [w.get("name", u.display_name), w.get("title", u.title), w.get("age", "?"), str(w.get("classes", "")).replace(";", ", ")]
	var pitch: String = str(w.get("pitch", ""))
	return "%s\n%s\n%s" % [head, pitch, str(w.get("bio", ""))]


## Switch between the first and the Step 2 outfit (Step 2 must be open).
func _toggle_outfit(u: UnitData) -> void:
	set_outfit(profile, dcfg, u, 1 - profile.outfit(u.id))
	if RunFlow.saving:
		profile.save(RunFlow.profile_path)
	var keep: int = _menu.row
	_show_unit(u)
	_menu.row = keep
	_menu.redraw()


## Sets the outfit if it is open; also updates the board models. Returns false when locked.
static func set_outfit(p: Profile, cfg: DayConfig, u: UnitData, which: int) -> bool:
	if which == 1 and (BondRules.uses_hearts(cfg, u) or BondRules.open_stage(cfg, u, p.bond(u.id), p.heart3_done.has(u.id)) < 2):
		return false
	if which == 0:
		p.outfits.erase(u.id)
	else:
		p.outfits[u.id] = which
	UnitModel.outfits = p.outfits.duplicate()
	return true


func _play(k: String) -> void:
	_menu.visible = false
	_trophy.visible = false
	_chat.show_chat(k, content, Settings.current().ui_px(17), ChatBook.memory(ChatBook.unit_of(k), profile))


func _on_back() -> void:
	if _unit != null:
		_show_list()
	else:
		visible = false
		closed.emit()
