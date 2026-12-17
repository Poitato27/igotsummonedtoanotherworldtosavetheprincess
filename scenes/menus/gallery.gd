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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu = MenuList.new()
	_menu.close_on_back = true
	_menu.panel_width = 820.0
	add_child(_menu)
	_menu.closed.connect(_on_back)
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
	_menu.title = "Gallery"
	_menu.footer = "▲ ▼ pick · A open · B back"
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
		_menu.add_button(label, _show_unit.bind(u), "%s. %s" % [u.title, "Win fights with them on the board, or Hang Out in the day, to fill the bar."])
	_menu.row = 0
	_menu._build_rows()
	_menu.visible = true
	_menu.redraw()


## "Best win: Level 2" (or "Best win: Normal").
static func best_text(level: int) -> String:
	return "Best win: " + ("Normal" if level <= 0 else "Level %d" % level)


func _show_unit(u: UnitData) -> void:
	if u == null:
		_show_list()
		return
	_unit = u
	_menu.title = "%s · %s" % [u.display_name, BondRules.bar_text(dcfg, u, _points(u))]
	_menu.footer = "▲ ▼ pick · A play · B back to the list"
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
			_menu.add_button("%s · locked" % name, func() -> void: pass, ChatBook.requirement(u, dcfg, st))
	if not BondRules.uses_hearts(dcfg, u):
		if open >= 2:
			var names := PackedStringArray(["First outfit", "Step 2 outfit"])
			_menu.add_button("Outfit · %s  (A to change)" % names[profile.outfit(u.id)], _toggle_outfit.bind(u),
				"Shown on the board and in chats. The new outfit art comes later; until then it shows other colors.")
		else:
			_menu.add_button("Outfit · Step 2 outfit locked", func() -> void: pass, "Reach Step 2 with %s to unlock a second outfit." % u.first_name())
	if u.is_romance() and u.romance_no >= dcfg.late_romance_from:
		_menu.add_button("Hearts · Story coming soon", func() -> void: pass, "Bond keeps saving up to 100.")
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
	_chat.show_chat(k, content, Settings.current().ui_px(17), ChatBook.memory(ChatBook.unit_of(k), profile))


func _on_back() -> void:
	if _unit != null:
		_show_list()
	else:
		visible = false
		closed.emit()
