## The Roll of Arms (GDD §6, §9a): spend Unlock Points between runs. Row 1 Castle Works (a rank each), row 2
## relics, row 3 starting perks, each with its price; A buys (no undo: points are only spent here).
## Bought ones show ✓. Reads and saves the profile. Your 20 units are never bought.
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
	return "%s · %d points · %s" % [u.display_name, meta.price(u), _can(meta.price(u))]


## "can buy" / "need 13 more".
func _can(price: int) -> String:
	return "can buy" if profile.unlock_points >= price else "need %d more" % (price - profile.unlock_points)


## The help line: what it is, and why you can't buy it yet.
func row_help(u: UnlockData) -> String:
	var t: String = text_of(u)
	if MetaRules.has(profile, u):
		return t
	if profile.unlock_points < meta.price(u):
		return "%s Need %d more points." % [t, meta.price(u) - profile.unlock_points]
	return "%s Press %s to buy." % [t, KeyBindings.shown("A", "Enter", KeyBindings.pad_in_use)]


## The real text of a unit, relic or building when it exists, else the unlock's own line.
func text_of(u: UnlockData) -> String:
	match u.kind:
		UnlockData.Kind.RELIC:
			var r: RelicData = day_content.relic(u.target)
			if r != null:
				return "Relic: %s" % r.card_text()
	return u.text


func _show(at: int) -> void:
	_menu.rows.clear()
	_menu.title = "Roll of Arms · %d Unlock Points" % profile.unlock_points
	_menu.footer = "▲ ▼ pick · {A} buy · {B} back"
	for w: CastleWorkData in meta.castle_works:
		_menu.add_button("Castle Works · " + work_label(w), _buy_work.bind(w), work_help(w))
	# Row 2 relics, then row 3 perks.
	for kind: int in [UnlockData.Kind.RELIC, -1]:
		for u: UnlockData in meta.unlocks:
			if (u.kind == UnlockData.Kind.RELIC) == (kind == UnlockData.Kind.RELIC):
				_menu.add_button(("Relic · " if kind == UnlockData.Kind.RELIC else "Perk · ") + row_label(u), _buy.bind(u), row_help(u))
	if MetaRules.everything_bought(meta, profile):
		_menu.add_button("Everything is open. Title points: %d" % profile.title_points, func() -> void: pass, "Points from now on go to your Title points.")
	_menu.row = clampi(at, 0, _menu.rows.size() - 1)
	_menu._build_rows()
	_menu.visible = true
	_menu.redraw()


## "Walls 1 / 2 · 80 points", or "✓ Walls 2 / 2" when every rank is bought.
func work_label(w: CastleWorkData) -> String:
	var rank: int = MetaRules.work_rank(profile, w)
	if rank >= w.max_rank():
		return "✓ %s %d / %d" % [w.display_name, rank, w.max_rank()]
	var price: int = MetaRules.work_next_price(profile, w)
	return "%s %d / %d · %d points · %s" % [w.display_name, rank, w.max_rank(), price, _can(price)]


func work_help(w: CastleWorkData) -> String:
	var price: int = MetaRules.work_next_price(profile, w)
	if price == 0:
		return "Castle Works: %s." % w.text
	if profile.unlock_points < price:
		return "Castle Works: %s. Need %d more points." % [w.text, price - profile.unlock_points]
	return "Castle Works: %s. Press %s to buy." % [w.text, KeyBindings.shown("A", "Enter", KeyBindings.pad_in_use)]


func _buy_work(w: CastleWorkData) -> void:
	var at: int = _menu.row
	if MetaRules.buy_work(profile, w):
		Audio.play("buy")
		_save_profile()
	else:
		Audio.play("ui_error")
	_show(at)


func _save_profile() -> void:
	if RunFlow.saving:
		profile.save(RunFlow.profile_path)
	if RunFlow.profile != null and RunFlow.profile != profile:
		RunFlow.profile.unlock_points = profile.unlock_points
		RunFlow.profile.unlocked = profile.unlocked
		RunFlow.profile.works = profile.works


func _buy(u: UnlockData) -> void:
	var at: int = _menu.row
	if MetaRules.buy(meta, profile, u):
		Audio.play("buy")
		_save_profile()
	else:
		Audio.play("ui_error")
	_show(at)
