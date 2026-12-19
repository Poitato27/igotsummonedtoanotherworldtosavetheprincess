## Start a run (GDD section 4): pick your advisor (one of the 8 heroines) and one difficulty from the
## single row (Story, Normal, levels 1-5), then "Start the run" begins night 0.
## The selected heroine shows big on the left of the panel, with her name, title, cost, role, traits,
## stats and the writer's line about her on the right. The words come from data/text/advisors.json.
extends Control

const TEXT_PATH := "res://data/text/advisors.json"
const STORY := RunState.STORY
const NORMAL := RunState.NORMAL
const LEVELS := RunState.MAX_DIFFICULTY

## Her title under her name (GDD section 8).
const TITLES := {
	&"isolde": "Knight-Commander", &"maren": "Court Mage", &"greta": "Mercenary Captain",
	&"elodie": "Royal Physician", &"sera": "Flame Spellblade", &"wren": "Gate Warden",
	&"kes": "Wildfire Scout", &"astrid": "Winter Duchess",
}
## Used until the writer's file is on main.
const FALLBACK_INTRO := "Your advisor gives you a tip before every night, and you can Hang Out with her from the wall. She also brings one night of her own to the run, so pick whoever you like."
const FALLBACK_LINES := {
	&"isolde": "Stern and dutiful. She holds the front row and expects you to hold it too.",
	&"maren": "A book lover with a sharp tongue, fire spells and a pile of old books.",
	&"greta": "A tough old soldier who counts every coin and hides a soft heart.",
	&"elodie": "A calm healer who gets bossy about your health.",
	&"sera": "A show-off with a burning sword who hates to lose.",
	&"wren": "Shy, quiet and loyal. She only speaks up when it counts.",
	&"kes": "A teasing free spirit who hates walls and loves the woods.",
	&"astrid": "A cool, proud noble who lets her guard down, slowly.",
}
## One line per difficulty: what changes.
const RULES := {
	STORY: "Enemies have 20% less health and your castle has 20 more health. You get the same Renown and bond.",
	NORMAL: "The normal game, with no extra rules.",
	1: "Enemies have 5% more health.",
	2: "Night buys take 1 night longer to be ready again.",
	3: "Rerolls cost 3 gold.",
	4: "Enemies have 5% more health again, and hard nights get a third modifier.",
	5: "No Final stand against Malgrave, and your castle starts with 10 less health.",
}

## The last choices on this screen, so coming back keeps them.
static var last_advisor: StringName = &"isolde"
static var last_difficulty: int = NORMAL

## Called with (advisor, difficulty) by "Start the run". Tests swap it out.
var starter: Callable = _start_run

var _advisor: StringName = &"isolde"
var _difficulty: int = NORMAL
var _picks: Array[AdvisorPick] = []
var _chips: Array[DifficultyChip] = []
var _start: WaxSeal
var _back_button: IronButton
var _arrival: EveningPlayer
var _intro: Label
var _picture: HeroPicture
var _name: Label
var _title: Label
var _role: Label
var _cost: Coin
var _traits: HBoxContainer
var _stats: HBoxContainer
var _skill_name: Label
var _skill: Label
var _blurb: Label
## Her heroine night (GDD section 15), under the writer's line.
var _night_line: Label
var _diff_head: Label
var _diff_body: Label
var _text: Dictionary = {}
var _config: FightConfig


func _ready() -> void:
	_config = load("res://data/config/fight.tres")
	_text = load_text()
	add_child(Period.cover(load("res://art/ui/plates/yard.jpg"), 0.3))
	var panel := PeriodPanel.new()
	panel.shape = PeriodPanel.Shape.ARCH
	panel.title = "New run"
	panel.arch_height = 60.0
	panel.pad = Vector4(40, 0, 40, 22)
	panel.custom_minimum_size = Vector2(1180, 0)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 10
	center.add_child(panel)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	_intro = Period.label(intro_text(), 19, Period.INK2)
	_intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro.custom_minimum_size = Vector2(900, 0)
	_intro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_intro)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	v.add_child(gap)
	# the 8 heroines
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	for id: StringName in Game.HEROINES:
		var d: UnitData = Game.content.unit_by_id(id)
		if d == null:
			continue
		var p := AdvisorPick.new()
		p.unit = d
		p.focus_entered.connect(_pick.bind(id))
		p.pressed.connect(_to_difficulty)
		row.add_child(p)
		_picks.append(p)
	v.add_child(_details())
	v.add_child(_bottom_row())
	var start_id: StringName = last_advisor if Game.HEROINES.has(last_advisor) else &"isolde"
	_difficulty = last_difficulty if is_open(last_difficulty) else NORMAL
	_pick(start_id)
	_choose(_difficulty)
	restore_focus()


# ---------------------------------------------------------------- text

## The writer's file: {"intro": "...", "heroines": {"isolde": "...", ...}}. Empty if it isn't there.
static func load_text() -> Dictionary:
	if not FileAccess.file_exists(TEXT_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXT_PATH))
	return parsed if parsed is Dictionary else {}


func intro_text() -> String:
	var s: Variant = _text.get("intro", "")
	return s if s is String and s != "" else FALLBACK_INTRO


## "Her night: Isolde's drill. If Isolde fights, your front row has 8 more armor tonight."
static func night_line(id: StringName) -> String:
	var hn: NightModifierData = RunContent.default().heroine_night(id)
	return "" if hn == null else "Her night: %s. %s" % [hn.display_name, hn.rule_text]


func blurb(id: StringName) -> String:
	var all: Variant = _text.get("heroines", {})
	if all is Dictionary:
		var s: Variant = (all as Dictionary).get(String(id), "")
		if s is String and s != "":
			return s
	return FALLBACK_LINES.get(id, "")


# ---------------------------------------------------------------- difficulty rules

## Story and Normal are always open. Level 1 opens with a win on Normal; 2-5 need castle level 4 and
## a win on the level below (Profile.difficulty_is_open).
static func is_open(level: int) -> bool:
	return Game.profile.difficulty_is_open(level)


static func lock_line(level: int) -> String:
	var p: Profile = Game.profile
	var castle: bool = level >= 2 and p.castle_level < Profile.DIFFICULTY_CASTLE_LEVEL
	if level > p.difficulty_open:
		var win: String = "Win a run on Normal" if level == 1 else "Win a run on Danger %d" % (level - 1)
		return win + (", and build castle level %d." % Profile.DIFFICULTY_CASTLE_LEVEL if castle else " to open it.")
	return "Build castle level %d to open it." % Profile.DIFFICULTY_CASTLE_LEVEL


static func diff_name(level: int) -> String:
	if level == STORY:
		return "Story"
	if level == NORMAL:
		return "Normal"
	return "Danger %d" % level


func _diff_text(level: int) -> PackedStringArray:
	if not is_open(level):
		return PackedStringArray([diff_name(level) + " is locked", lock_line(level)])
	var body: String = RULES[level]
	if level >= 2:
		body += " Plus every level below. +%d%% Renown." % (15 * level)
	elif level == 1:
		body += " +15% Renown."
	return PackedStringArray([diff_name(level), body])


# ---------------------------------------------------------------- layout

func _details() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_picture = HeroPicture.new()
	h.add_child(_picture)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.custom_minimum_size = Vector2(620, 0)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(right)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 16)
	_name = Period.title_label("", 46, Period.INK)
	name_row.add_child(_name)
	_title = Period.label("", 22, Period.RED_TEXT, Period.ITALIC_FONT)
	_title.size_flags_vertical = Control.SIZE_SHRINK_END
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_title)
	right.add_child(name_row)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	_cost = Coin.new()
	_cost.radius = 15.0
	_cost.custom_minimum_size = Vector2(34, 34)
	_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_child(_cost)
	_role = Period.label("", 19, Period.INK, Period.BOLD_FONT)
	info.add_child(_role)
	_traits = HBoxContainer.new()
	_traits.add_theme_constant_override("separation", 6)
	info.add_child(_traits)
	right.add_child(info)
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 6)
	_stats = HBoxContainer.new()
	_stats.add_theme_constant_override("separation", 2)
	mid.add_child(_stats)
	var sk := VBoxContainer.new()
	sk.add_theme_constant_override("separation", 0)
	sk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sk.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_name = Period.label("", 19, Period.INK, Period.XBOLD_FONT)
	sk.add_child(_skill_name)
	_skill = Period.label("", 18, Period.INK2)
	_skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill.custom_minimum_size.x = 340
	sk.add_child(_skill)
	mid.add_child(sk)
	right.add_child(mid)
	var rule := HSeparator.new()
	rule.add_theme_constant_override("separation", 14)
	right.add_child(rule)
	_blurb = Period.label("", 24, Period.INK, Period.ITALIC_FONT)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_blurb)
	_night_line = Period.label("", 18, Period.INK2, Period.BOLD_FONT)
	_night_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_night_line)
	return h


func _bottom_row() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_back_button = IronButton.new()
	_back_button.text = "Back"
	_back_button.custom_minimum_size.x = 96
	_back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(_back)
	h.add_child(_back_button)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 2)
	mid.custom_minimum_size = Vector2(780, 0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	var cap := Period.title_label("Difficulty", 24, Period.INK)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.custom_minimum_size.x = 124
	head.add_child(cap)
	for level: int in range(STORY, LEVELS + 1):
		var c := DifficultyChip.new()
		c.level = level
		c.label = diff_name(level) if level <= NORMAL else str(level)
		if level <= NORMAL:
			c.custom_minimum_size.x = 104
		c.locked = not is_open(level)
		c.pressed.connect(_chip_pressed.bind(level))
		c.focus_entered.connect(_show_diff.bind(level))
		c.focus_exited.connect(func() -> void: _show_diff(_difficulty))
		head.add_child(c)
		_chips.append(c)
	mid.add_child(head)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_diff_head = Period.label("", 18, Period.INK, Period.XBOLD_FONT)
	line.add_child(_diff_head)
	_diff_body = Period.label("", 18, Period.INK2)
	line.add_child(_diff_body)
	mid.add_child(line)
	h.add_child(mid)
	_start = WaxSeal.new()
	_start.text = "Start\nthe run"
	_start.radius = 54.0
	_start.font_size = 24
	_start.pressed.connect(start_run)
	h.add_child(_start)
	return h


# ---------------------------------------------------------------- picking

func _pick(id: StringName) -> void:
	_advisor = id
	last_advisor = id
	var d: UnitData = Game.content.unit_by_id(id)
	for p: AdvisorPick in _picks:
		p.chosen = p.unit.id == id
	_picture.set_unit(d)
	_name.text = d.short_name
	_title.text = TITLES.get(id, "")
	_cost.value = str(d.cost)
	_role.text = "%s  ·" % Period.role_name(d.role)
	for c: Node in _traits.get_children():
		_traits.remove_child(c)
		c.queue_free()
	for t: TraitData in d.traits:
		var b := TraitBadge.make(t, false, true)
		_traits.add_child(b)
		var l := Period.label(t.display_name, 17, Period.INK2)
		_traits.add_child(l)
	var s: Dictionary = Period.unit_stats(_config, d, 1)
	for c: Node in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	_stats.add_child(StatDisc.new(str(s.health), "Health"))
	_stats.add_child(StatDisc.new(str(s.attack), "Attack"))
	_stats.add_child(StatDisc.new(str(s.range), "Range"))
	_skill_name.text = ""
	_skill.text = ""
	if d.ability != null:
		_skill_name.text = d.ability.display_name if d.ability.display_name != "" else "Her skill"
		_skill.text = d.ability.text
	_blurb.text = blurb(id)
	_night_line.text = night_line(id)
	_link_focus()


func _choose(level: int) -> void:
	if not is_open(level):
		return
	_difficulty = level
	last_difficulty = level
	for c: DifficultyChip in _chips:
		c.chosen = c.level == level
	_show_diff(level)
	_link_focus()


func _show_diff(level: int) -> void:
	var t: PackedStringArray = _diff_text(level)
	_diff_head.text = t[0] + ":"
	_diff_body.text = t[1]


func _chip_pressed(level: int) -> void:
	if is_open(level):
		_choose(level)
		_start.grab_focus()


func _to_difficulty() -> void:
	var c: DifficultyChip = _chip(_difficulty)
	if c != null:
		c.grab_focus()


func _chip(level: int) -> DifficultyChip:
	for c: DifficultyChip in _chips:
		if c.level == level:
			return c
	return null


func _chosen_pick() -> AdvisorPick:
	for p: AdvisorPick in _picks:
		if p.chosen:
			return p
	return _picks[0] if not _picks.is_empty() else null


## Up and down go to the chosen heroine and the chosen difficulty, so moving between the rows never
## changes a pick by itself.
func _link_focus() -> void:
	var c: DifficultyChip = _chip(_difficulty)
	var p: AdvisorPick = _chosen_pick()
	if c == null or p == null:
		return
	for a: AdvisorPick in _picks:
		a.focus_neighbor_bottom = a.get_path_to(c)
		a.focus_neighbor_top = a.get_path()
	for k: DifficultyChip in _chips:
		k.focus_neighbor_top = k.get_path_to(p)
		k.focus_neighbor_bottom = k.get_path_to(_start)
	_start.focus_neighbor_top = _start.get_path_to(c)
	_back_button.focus_neighbor_top = _back_button.get_path_to(c)
	_start.focus_neighbor_left = _start.get_path_to(_chips[_chips.size() - 1])
	_back_button.focus_neighbor_right = _back_button.get_path_to(_chips[0])
	_chips[0].focus_neighbor_left = _chips[0].get_path_to(_back_button)
	_chips[_chips.size() - 1].focus_neighbor_right = _chips[_chips.size() - 1].get_path_to(_start)


func selected_advisor() -> StringName:
	return _advisor


func selected_difficulty() -> int:
	return _difficulty


## Tests and the mouse: pick a heroine or a difficulty directly.
func pick(id: StringName) -> void:
	_pick(id)


func choose(level: int) -> bool:
	_choose(level)
	return _difficulty == level


func start_run() -> void:
	if _arrival != null:
		return
	if plays_arrival():
		# Your first run: the arrival scene (data/text/arrival.json) plays before night 0.
		var scene: Array[Dictionary] = StoryText.arrival()
		_arrival = EveningPlayer.play_over(self, EveningPlayer.first_speaker(scene), scene, "Greywall")
		_arrival.finished.connect(func() -> void:
			StoryText.mark_seen("arrival")
			starter.call(_advisor, _difficulty))
		return
	starter.call(_advisor, _difficulty)


## True on your first run when the writer's arrival scene exists and you haven't seen it.
static func plays_arrival() -> bool:
	var prof: Variant = Game.get("profile")
	if prof is Profile and (prof as Profile).runs_played > 0:
		return false
	return not StoryText.arrival().is_empty() and not StoryText.seen("arrival")


static func _start_run(advisor: StringName, difficulty: int) -> void:
	Game.new_run(advisor, difficulty)


func restore_focus() -> void:
	var p: AdvisorPick = _chosen_pick()
	if p != null:
		p.grab_focus()


func _back() -> void:
	Game.goto(Game.TITLE)


func _unhandled_input(e: InputEvent) -> void:
	if _arrival != null:
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()


## A round heroine medal with her name under it. Focus picks her. The chosen one lifts and grows a
## little, gets a gold rim, and her name sits on a small red cloth ribbon.
class AdvisorPick extends PeriodButton:
	const R := 40.0
	var unit: UnitData
	var chosen: bool = false:
		set(v):
			chosen = v
			_por_ring()
			queue_redraw()
	var _por := Portrait.new()
	var _up: float = 0.0

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(118, 128)

	func _ready() -> void:
		_por.radius = R
		_por.set_unit(unit)
		_por.size = Vector2(R * 2.0 + 10.0, R * 2.0 + 10.0)
		_por.pivot_offset = _por.size * 0.5
		_por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_por)
		_por_ring()
		_place()
		resized.connect(_place)

	func _por_ring() -> void:
		_por.ring = Period.GOLD if chosen else Color("8a6a3a")
		_por.dim = false

	func _medal_center() -> Vector2:
		return Vector2(size.x * 0.5, 52.0)

	func _place() -> void:
		var s: float = 1.0 + 0.14 * _up
		_por.scale = Vector2(s, s)
		_por.position = _medal_center() - _por.size * 0.5 + Vector2(0, -8.0 * _up)

	func _process(d: float) -> void:
		var target: float = 1.0 if chosen else (0.35 if lit() else 0.0)
		if not is_equal_approx(_up, target):
			_up = move_toward(_up, target, d * 6.0)
			_place()
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = _medal_center() + Vector2(0, -8.0 * _up)
		var r: float = (R + 5.0) * (1.0 + 0.14 * _up)
		# soft shadow on the parchment, further away as she lifts
		draw_circle(_medal_center() + Vector2(0, 10), R + 3.0, Color(0.25, 0.14, 0.05, 0.10 + 0.10 * _up))
		if chosen:
			# a hammered gold rim just outside the iron ring
			draw_arc(c, r + 3.0, 0, TAU, 64, Period.GOLD_DARK, 4.0, true)
			draw_arc(c, r + 2.0, 0, TAU, 64, Period.GOLD, 2.0, true)
			for i: int in 12:
				var a: float = TAU * i / 12.0
				draw_circle(c + Vector2(cos(a), sin(a)) * (r + 3.0), 1.6, Color("fbe7a8"))
			_name_ribbon(Vector2(size.x * 0.5, 112))
		else:
			Period.text_centered(self, Period.XBOLD_FONT, 16, unit.short_name, Vector2(size.x * 0.5, 112), Period.INK if lit() else Period.INK2)

	func _name_ribbon(at: Vector2) -> void:
		var w: float = Period.XBOLD_FONT.get_string_size(unit.short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 26.0
		var h: float = 22.0
		var x0: float = at.x - w * 0.5
		var x1: float = at.x + w * 0.5
		var y0: float = at.y - h * 0.5
		# tails behind, folded down, with a notch
		var tl := PackedVector2Array([Vector2(x0 + 4, y0 + 4), Vector2(x0 - 12, y0 + 6), Vector2(x0 - 6, y0 + h * 0.5 + 5), Vector2(x0 - 12, y0 + h + 4), Vector2(x0 + 4, y0 + h + 4)])
		var tr := PackedVector2Array([Vector2(x1 - 4, y0 + 4), Vector2(x1 + 12, y0 + 6), Vector2(x1 + 6, y0 + h * 0.5 + 5), Vector2(x1 + 12, y0 + h + 4), Vector2(x1 - 4, y0 + h + 4)])
		for t: PackedVector2Array in [tl, tr]:
			Period.fill(self, t, Period.Mat.CLOTH_RED, 1.0, Color(0.7, 0.7, 0.7))
		var band := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y0 + h), Vector2(x0, y0 + h)])
		Period.fill(self, band, Period.Mat.CLOTH_RED)
		draw_line(Vector2(x0 + 3, y0 + 3), Vector2(x1 - 3, y0 + 3), Color(Period.GOLD, 0.6), 1.0)
		draw_line(Vector2(x0 + 3, y0 + h - 3), Vector2(x1 - 3, y0 + h - 3), Color(Period.GOLD, 0.6), 1.0)
		Period.text_centered(self, Period.XBOLD_FONT, 16, unit.short_name, at, Period.CREAM, Color(0, 0, 0, 0.6))


## One choice on the difficulty row. Locked ones are dim with a padlock and can't be chosen; the
## chosen one sits a little higher with a gold rim and a red bookmark ribbon.
class DifficultyChip extends PeriodButton:
	var level: int = 0
	var label: String = ""
	var locked: bool = false:
		set(v):
			locked = v
			queue_redraw()
	var chosen: bool = false:
		set(v):
			chosen = v
			queue_redraw()

	func _init() -> void:
		super._init()
		custom_minimum_size = Vector2(70, 66)

	func _draw() -> void:
		var up: float = -4.0 if chosen else 0.0
		var r := Rect2(Vector2(3, 8 + up), Vector2(size.x - 6, size.y - 16))
		var pts := Period.round_rect(r, 9.0)
		if chosen:
			# red bookmark ribbon hanging below
			var bx: float = r.get_center().x
			var tail := PackedVector2Array([Vector2(bx - 9, r.end.y - 6), Vector2(bx + 9, r.end.y - 6), Vector2(bx + 9, r.end.y + 12), Vector2(bx, r.end.y + 6), Vector2(bx - 9, r.end.y + 12)])
			Period.fill(self, tail, Period.Mat.CLOTH_RED)
		Period.shadow(self, pts, Vector2(0, 3 if not chosen else 6), 5.0, 0.35)
		var tint: Color = Color(1, 1, 1)
		if locked:
			tint = Color(0.78, 0.74, 0.68)
		elif chosen:
			tint = Color(1.0, 0.92, 0.74)
		Period.fill(self, pts, Period.Mat.PARCH, 1.0, tint)
		Period.inner_shade(self, pts, Color("7a4a1e"), 8.0)
		if chosen:
			Period.outline(self, Period.grow(pts, 1.5), Period.GOLD_DARK, 3.0)
			Period.outline(self, pts, Period.GOLD, 1.5)
		else:
			Period.outline(self, pts, Color(Period.OAK, 0.55), 1.5)
		if has_focus():
			Period.outline(self, Period.grow(pts, 4.5), Period.GOLD, 2.5)
		var ink: Color = Color(Period.INK2, 0.75) if locked else (Period.RED_TEXT if chosen else Period.INK)
		var fs: int = 30 if label.length() == 1 else 21
		var c: Vector2 = r.get_center() + Vector2(0, -1)
		if locked:
			c.x += 7.0
			_padlock(Vector2(r.position.x + 16, c.y + 1))
		Period.text_centered(self, Period.TITLE_FONT, fs, label, c, ink)

	func _padlock(c: Vector2) -> void:
		var col := Color("6a5640")
		draw_arc(c + Vector2(0, -3), 5.0, PI, TAU, 12, col, 2.0, true)
		draw_line(c + Vector2(-5, -3), c + Vector2(-5, 0), col, 2.0)
		draw_line(c + Vector2(5, -3), c + Vector2(5, 0), col, 2.0)
		draw_colored_polygon(Period.round_rect(Rect2(c + Vector2(-7, 0), Vector2(14, 10)), 2.0), col)
		draw_circle(c + Vector2(0, 5), 1.5, Color("e8d8b4"))


## The big picture of the chosen heroine: her talk plate (or fight figure for a unit with no plate) in a
## framed card with her house color behind her; a big medal if she has no painted art yet.
class HeroPicture extends Control:
	var _tex: Texture2D
	var _region: Rect2
	var _color: Color = Period.RED
	var _medal := Portrait.new()

	func _init() -> void:
		custom_minimum_size = Vector2(300, 330)
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_medal.radius = 96.0
		_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_medal.visible = false
		add_child(_medal)
		resized.connect(_place_medal)

	func _place_medal() -> void:
		_medal.size = Vector2(202, 202)
		_medal.position = (size - _medal.size) * 0.5

	func set_unit(d: UnitData) -> void:
		_color = d.color
		_tex = null
		var inner: Vector2 = custom_minimum_size - Vector2(24, 24)
		var aspect: float = inner.y / inner.x
		if TalkPlate.has_plate(d.id):
			_tex = TalkPlate.texture(d.id, &"smile")
			var ts: Vector2 = _tex.get_size()
			# head to waist: the top of the plate, as wide as the plate
			_region = Rect2(0, ts.y * 0.03, ts.x, minf(ts.y * 0.97, ts.x * aspect))
		else:
			var f: Dictionary = HeroPicture.frames(d.id)
			if not f.is_empty():
				var idle: Dictionary = f.facings.front.idle
				_tex = load("res://art/units/%s/%s" % [d.id, idle.img])
				var foot := Vector2(idle.foot[0], idle.foot[1])
				var fig: float = float(f.get("fig_h", 260))
				var h: float = fig * 1.12
				var w: float = h / aspect
				_region = Rect2(foot.x - w * 0.5, foot.y - fig - fig * 0.08, w, h)
		_medal.visible = _tex == null
		if _tex == null:
			_medal.set_unit(d)
		_place_medal()
		queue_redraw()

	## frames.json of a unit with a painted set, or {} for stand-ins.
	static func frames(id: StringName) -> Dictionary:
		var p: String = "res://art/units/%s/frames.json" % id
		if not FileAccess.file_exists(p):
			return {}
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if v is Dictionary and (v as Dictionary).has("facings"):
			return v
		return {}

	func _draw() -> void:
		var outer := Rect2(Vector2.ZERO, size)
		var pts := Period.round_rect(outer, 14.0)
		Period.shadow(self, pts, Vector2(0, 8), 12.0, 0.5)
		Period.fill(self, pts, Period.Mat.WOOD, 1.0, Color(0.55, 0.42, 0.34))
		Period.outline(self, pts, Period.OAK_DARK, 2.0)
		var inner := outer.grow(-12.0)
		var ip := Period.round_rect(inner, 8.0)
		Period.fill(self, ip, Period.Mat.PARCH, 1.0, Color(0.92, 0.88, 0.8))
		# her house color as a soft wash behind her, darker at the bottom
		var steps: int = 12
		for i: int in steps:
			var t: float = float(i) / steps
			var band := Rect2(inner.position.x, inner.position.y + inner.size.y * t, inner.size.x, inner.size.y / steps + 1.0)
			draw_rect(band, Color(_color, 0.10 + 0.30 * t))
		if _tex != null:
			# keep the source rect inside the picture, and shrink the target to match
			var src: Rect2 = _region.intersection(Rect2(Vector2.ZERO, _tex.get_size()))
			var k: Vector2 = inner.size / _region.size
			var dst := Rect2(inner.position + (src.position - _region.position) * k, src.size * k)
			draw_texture_rect_region(_tex, dst, src)
		Period.inner_shade(self, ip, Color("3a2416"), 18.0)
		Period.outline(self, ip, Color(Period.GOLD_DARK, 0.9), 2.0)
