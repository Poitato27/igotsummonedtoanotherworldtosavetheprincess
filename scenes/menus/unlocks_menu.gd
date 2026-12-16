## The Unlocks page (GDD §6): spend Unlock Points between runs. One row per unlock with its price;
## A buys it (no undo: points are only spent here). Bought ones show ✓. Reads and saves the profile.
## Controller: up/down pick, A buy, B back. Mouse works too.
class_name UnlocksMenu
extends Control

signal closed

var meta: MetaContent = preload("res://data/meta/meta_content.tres")
var content: ContentSet = preload("res://data/run1_content.tres")
var day_content: DayContent = preload("res://data/day_content.tres")
var profile: Profile
var _menu: MenuList


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu = MenuList.new()
	_menu.close_on_back = true
	_menu.panel_width = 820.0
	add_child(_menu)
	_menu.closed.connect(func() -> void:
		visible = false
		closed.emit())


func open() -> void:
	profile = Profile.load_or_new(RunFlow.profile_path) if RunFlow.saving else (RunFlow.profile if RunFlow.profile != null else Profile.new())
	visible = true
	_show(0)


## The row text for one unlock: "✓ Name" when bought, else "Name · 25 points".
func row_label(u: UnlockData) -> String:
	if MetaRules.has(profile, u):
		return "✓ %s" % u.display_name
	return "%s · %d points" % [u.display_name, meta.price(u)]


## The help line: what it is, and why you can't buy it yet.
func row_help(u: UnlockData) -> String:
	var t: String = text_of(u)
	if MetaRules.has(profile, u):
		return t
	if profile.unlock_points < meta.price(u):
		return "%s Need %d more points." % [t, meta.price(u) - profile.unlock_points]
	return "%s Press A to buy." % t


## The real text of a unit, relic or building when it exists, else the unlock's own line.
func text_of(u: UnlockData) -> String:
	match u.kind:
		UnlockData.Kind.UNIT:
			var unit: UnitData = content.unit_by_id(u.target)
			if unit != null:
				return "%d-cost %s. %s" % [unit.cost, unit.title, unit.ability.text if unit.ability != null else ""]
		UnlockData.Kind.RELIC:
			var r: RelicData = day_content.relic(u.target)
			if r != null:
				return "Relic: %s" % r.card_text()
	return u.text


func _show(at: int) -> void:
	_menu.rows.clear()
	_menu.title = "Unlocks · %d points" % profile.unlock_points
	_menu.footer = "▲ ▼ pick · A buy · B back"
	if profile.free_units.size() > 0:
		var names := PackedStringArray()
		for id: StringName in profile.free_units:
			var fu: UnitData = content.unit_by_id(id)
			names.append(fu.display_name if fu != null else String(id))
		_menu.add_button("✓ Free after run 1: %s" % ", ".join(names), func() -> void: pass, "These joined the shop for good when your first run ended.")
	for i: int in meta.unlocks.size():
		var u: UnlockData = meta.unlocks[i]
		_menu.add_button(row_label(u), _buy.bind(u), row_help(u))
	if MetaRules.everything_bought(meta, profile):
		_menu.add_button("Everything is open. Title points: %d" % profile.title_points, func() -> void: pass, "Points from now on go to your Title points.")
	_menu.row = clampi(at, 0, _menu.rows.size() - 1)
	_menu._build_rows()
	_menu.visible = true
	_menu.redraw()


func _buy(u: UnlockData) -> void:
	var at: int = _menu.row
	if MetaRules.buy(meta, profile, u):
		Audio.play("buy")
		if RunFlow.saving:
			profile.save(RunFlow.profile_path)
		if RunFlow.profile != null and RunFlow.profile != profile:
			RunFlow.profile.unlock_points = profile.unlock_points
			RunFlow.profile.unlocked = profile.unlocked
	else:
		Audio.play("ui_error")
	_show(at)
