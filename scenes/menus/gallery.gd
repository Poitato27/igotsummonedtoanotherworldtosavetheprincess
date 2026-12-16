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
	if u.is_romance() and u.romance_no >= dcfg.late_romance_from:
		_menu.add_button("Hearts · Story coming soon", func() -> void: pass, "Bond keeps saving up to 100.")
	_menu.row = 0
	_menu._build_rows()
	_menu.visible = true
	_menu.redraw()


func _play(k: String) -> void:
	_menu.visible = false
	_chat.show_chat(k, content, Settings.current().ui_px(17))


func _on_back() -> void:
	if _unit != null:
		_show_list()
	else:
		visible = false
		closed.emit()
