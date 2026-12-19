## Run end: "The castle fell" or "The castle held", how far you got, the Renown rows (they add up to the
## total), what Renown is for and the next thing to build with it, bond gained, a short chronicle of the run,
## and your advisor's last line. The view is bright morning for a win and fire and smoke for a loss.
## New run is the wax seal at the bottom right; To the castle is at the bottom left, with the focus when you
## can build something there.
extends Control

## Until the writer's data/text/run_end_lines.json has a line for her.
const FALLBACK_WON := "We held. Ten nights, and Greywall is still standing."
const FALLBACK_LOST := "The walls are down, but we're still here. Next time we hold."
const CHRONICLE_MAX: int = 4

var _again: WaxSeal
var _castle: IronButton
var _focus_castle: bool = false
var _to_castle: bool = false   # r3tut: the tutorial run's end


func _ready() -> void:
	var run: RunState = Game.run
	var won: bool = run != null and run.won()
	add_child(Period.cover(load("res://art/ui/plates/home.jpg")))
	var grade := ViewGrade.new()
	grade.mood = ViewGrade.Mood.MORNING if won or run is TutorialRun else ViewGrade.Mood.FIRE   # r3tut
	add_child(grade)
	var p := PeriodPanel.new()
	p.shape = PeriodPanel.Shape.ARCH
	p.arch_height = 80.0
	p.title = "The castle held" if won else "The castle fell"
	p.pad = Vector4(40, 0, 40, 24)
	p.custom_minimum_size = Vector2(700, 0)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_bottom = -60
	c.add_child(p)
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var s := Period.label(story_line(run), Period.SMALL, Period.INK2)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.custom_minimum_size = Vector2(620, 0)
	v.add_child(s)
	if run is TutorialRun:   # r3tut: the tutorial run's end leads to the build tutorial
		p.title = Tips.line("end_title")   # r3tut
		s.text = Tips.line("end_line")   # r3tut
		_tutorial_end(v, run)   # r3tut
	elif run != null:
		_chronicle(v, run)
		_renown(v, run)
		_bond(v, run)
		_advisor_line(v, run, won)
	_buttons()
	if run is TutorialRun:   # r3tut: the seal goes to the castle, where the build tutorial waits
		_castle.visible = false   # r3tut
		_again.text = Tips.line("end_button")   # r3tut
		_to_castle = true   # r3tut
	Game.run = null
	Game.night = null
	restore_focus()


## The first line: how the run ended. Night 0 is the only "first night".
static func story_line(run: RunState) -> String:
	if run == null:
		return "The run is over."
	if run.won():
		return "The king's army reached Greywall at dawn. Malgrave's banners are gone from the tree line."
	if run.night <= 0:
		return "Your castle fell on the first night. Next time, fill the board before you start a fight."
	var held: int = clampi(run.nights_survived(), 0, RunState.NIGHTS)
	if held <= 0:
		return "Your castle fell on night %d. Next time, fill the board before you start a fight." % run.night
	return "Your castle fell on night %d. You held for %d %s." % [run.night, held, "night" if held == 1 else "nights"]


## The Renown rows: [name, math, value]. They always add up to renown_earned(): a "Level N" row carries the
## difficulty bonus. Uses RunState.renown_rows() when it's there and adds up.
static func renown_rows(run: RunState) -> Array:
	var total: int = run.renown_earned()
	if run.has_method("renown_rows"):
		var theirs: Variant = run.call("renown_rows")
		if theirs is Array:
			var rows: Array = []
			var sum: int = 0
			for r: Variant in theirs:
				if r is Dictionary:
					var d: Dictionary = r
					var val: int = int(d.get("value", d.get("amount", 0)))
					rows.append([String(d.get("name", d.get("label", ""))), String(d.get("math", "")), val])
					sum += val
				elif r is Array and (r as Array).size() >= 3:
					rows.append([String(r[0]), String(r[1]), int(r[2])])
					sum += int(r[2])
			if not rows.is_empty() and sum == total:
				return rows
	var nights: int = clampi(run.nights_survived(), 0, RunState.NIGHTS)
	var out: Array = [["Nights held", "%d × 8" % nights, nights * 8], ["Fights won", "%d × 1" % run.fights_won, run.fights_won]]
	var sub: int = nights * 8 + run.fights_won
	if run.won():
		out.append(["Winning the run", "", 30])
		sub += 30
	if total != sub:
		out.append(["Level %d" % run.difficulty, "+%d%%" % (RunState.econ().renown_level_pct * run.difficulty), total - sub])
	return out


func _renown(v: VBoxContainer, run: RunState) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("v_separation", 2)
	for r: Array in renown_rows(run):
		_row(grid, String(r[0]), String(r[1]), "+%d" % int(r[2]))
	v.add_child(grid)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var mark := RenownMark.new()
	mark.radius = 16.0
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(mark)
	var rl := Period.label("Renown earned", Period.LARGE, Period.BLUE, Period.XBOLD_FONT)
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rl)
	h.add_child(Period.label(str(run.renown_earned()), Period.LARGE, Period.BLUE, Period.XBOLD_FONT))
	v.add_child(h)
	if Game.profile == null:
		return
	var what := Period.label("Renown stays between runs. Spend it on castle buildings. You have %d now." % Game.profile.renown, Period.SMALL, Period.INK, Period.ITALIC_FONT)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.custom_minimum_size = Vector2(620, 0)
	v.add_child(what)
	var nb: Dictionary = CastleGrounds.next_build(Game.profile)
	if not nb.is_empty():
		var t: String = "Next: %s for %d Renown." % [nb["name"], int(nb["cost"])]
		if not bool(nb["can"]):
			t += " You need %d more." % (int(nb["cost"]) - Game.profile.renown)
		_focus_castle = bool(nb["can"])
		v.add_child(Period.label(t, Period.SMALL, Period.BLUE, Period.XBOLD_FONT))


## r3tut: what Renown is, and the build tutorial next (GDD section 7, steps 2 and 3).
func _tutorial_end(v: VBoxContainer, run: RunState) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var mark := RenownMark.new()
	mark.radius = 16.0
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(mark)
	var what := Period.label(Tips.line("end_renown"), Period.SMALL, Period.INK, Period.ITALIC_FONT)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.custom_minimum_size = Vector2(580, 0)
	h.add_child(what)
	v.add_child(h)
	var nx := Period.label(Tips.line("end_next"), Period.SMALL, Period.BLUE, Period.XBOLD_FONT)
	nx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nx.custom_minimum_size = Vector2(620, 0)
	v.add_child(nx)
	_bond(v, run)


## "+12 bond with Isolde, +6 with Kes" for the heroines this run brought closer.
func _bond(v: VBoxContainer, run: RunState) -> void:
	var parts: PackedStringArray = []
	for id: StringName in Bond.HEROINES:
		var g: int = int(run.bond_run.get(id, 0))
		if g > 0:
			var d: UnitData = Game.content.unit_by_id(id)
			parts.append("+%d with %s" % [g, d.short_name if d != null else String(id)])
	if parts.is_empty():
		return
	var l := Period.label("Bond this run: %s." % ", ".join(parts), Period.SMALL, Color("a02a44"), Period.BOLD_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	v.add_child(l)


## The last few lines of the run's log (RunState.log), when the run keeps one.
func _chronicle(v: VBoxContainer, run: RunState) -> void:
	var lines: PackedStringArray = chronicle(run)
	if lines.is_empty():
		return
	var cap := Period.title_label("The run", Period.BODY, Period.RED_TEXT)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	for t: String in lines:
		var l := Period.label(t, Period.CAPTION, Period.INK2)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		v.add_child(l)
	v.add_child(HSeparator.new())


static func chronicle(run: RunState) -> PackedStringArray:
	var out: PackedStringArray = []
	var log_v: Variant = run.get("log")
	if not (log_v is Array):
		return out
	for e: Variant in log_v:
		var t: String = ""
		if e is String:
			t = e
		elif e is Dictionary:
			t = String((e as Dictionary).get("text", (e as Dictionary).get("line", "")))
		if t != "":
			out.append(t)
	if out.size() > CHRONICLE_MAX:
		out = out.slice(out.size() - CHRONICLE_MAX)
	return out


## Her own line from the writer's file (won or lost), else a plain one.
static func advisor_line(id: StringName, won: bool) -> String:
	var l: String = StoryText.run_end_line(id, won)
	if l != "":
		return l
	return FALLBACK_WON if won else FALLBACK_LOST


func _advisor_line(v: VBoxContainer, run: RunState, won: bool) -> void:
	var d: UnitData = Game.content.unit_by_id(run.advisor)
	if d == null:
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var por := Portrait.new()
	por.radius = 34.0
	por.set_unit(d)
	h.add_child(por)
	var q := Period.label("%s: \"%s\"" % [d.short_name, advisor_line(run.advisor, won)], Period.SMALL, Period.INK, Period.ITALIC_FONT)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.custom_minimum_size = Vector2(540, 0)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(q)
	v.add_child(h)


## New run: the wax seal, bottom right. To the castle: bottom left.
func _buttons() -> void:
	_castle = IronButton.new()
	_castle.text = "To the castle grounds"
	_castle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_castle.position = Vector2(34, -78)
	_castle.pressed.connect(func() -> void: Game.goto(Game.CASTLE))
	add_child(_castle)
	_again = WaxSeal.new()
	_again.text = "New\nrun"
	_again.radius = 60.0
	_again.font_size = 26
	_again.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_again.position = Vector2(-170, -170)
	_again.pressed.connect(func() -> void: Game.goto(Game.CASTLE if _to_castle else Game.NEW_RUN))   # r3tut
	add_child(_again)
	_castle.focus_neighbor_right = _castle.get_path_to(_again)
	_again.focus_neighbor_left = _again.get_path_to(_castle)


func _row(grid: GridContainer, name: String, math: String, value: String) -> void:
	var l := Period.label(name, Period.SMALL, Period.INK)
	l.custom_minimum_size.x = 340
	grid.add_child(l)
	var m := Period.label(math, Period.CAPTION, Period.INK2)
	m.custom_minimum_size.x = 160
	grid.add_child(m)
	var r := Period.label(value, Period.SMALL, Period.INK, Period.XBOLD_FONT)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.custom_minimum_size.x = 110
	grid.add_child(r)


## The castle has the focus when you can build something there now, else New run (also after pause).
func restore_focus() -> void:
	if _focus_castle and _castle != null:
		_castle.grab_focus()
	elif _again != null:
		_again.grab_focus()
