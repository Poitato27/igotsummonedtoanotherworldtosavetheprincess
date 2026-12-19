## Title: the wall at dusk with the torches lit, the game's name, and the Greywall menu. The Gallery plays
## again every story scene you've seen; Tips explains the game's words in plain English.
extends Control

## The game's words (GDD section 3), in plain words.
const TIPS: Array = [
	["Run", "One try at holding the castle. A run is 10 nights long."],
	["Night", "Five fights in a row. The fifth fight has a tougher enemy, or a boss on nights 5 and 10."],
	["Night 0", "The short first night of a run: three fights against wild animals, before your first day."],
	["Day", "The time between two nights, on the wall at dawn. You spend gold on buys in your buildings."],
	["Gold", "The only money in a run. Fights and your castle give it to you. It doesn't carry over to the next run."],
	["Renown", "What a run earns you. It stays between runs, and you spend it on castle buildings."],
	["Castle health", "Your life in a run. Lost fights take it down. When it hits 0, the run ends."],
	["Unit", "Anyone who fights for you. Three copies of a unit make a 2-star, and three 2-stars make a 3-star."],
	["Team size", "How many units can stand on your board. It grows as the nights go on."],
	["Bench", "Nine slots under the board for units that aren't fighting."],
	["Hex", "One space on the board. Range is counted in hexes."],
	["Reroll", "Pay 2 gold for five new units in the shop."],
	["Trait", "A group units belong to, like Knight. More of them on the board gives a bigger bonus."],
	["Upgrade Keep", "A gold buy in a run. Your shop starts to sell units that cost more."],
	["Power buy", "A buy that makes your team stronger for the night. Your 3rd, 4th and 5th power buy on the same night cost more gold."],
	["Camp order", "Feast, Drill or Shield wall. You can give one a night, and each is best against one enemy type."],
	["Enemy type", "The kind of army that attacks tonight: Raiders, Brutes, Casters or Ambushers."],
	["Elite", "A tougher enemy with a \"!\" mark in the last fight of a night. Beating it pays more gold, and on some nights it wears gear you can win."],
	["Night modifier", "A rule for one night, like Fog or Full moon."],
	["Boon", "A bonus for the rest of the run. You pick a small one after nights 2 and 7, and a bigger one after you beat the boss of night 5."],
	["Castle level", "How big your castle is. You raise it with Renown, and it opens new buildings."],
	["Danger", "Harder ways to play, from Danger 1 to Danger 5. Each one adds a rule, and you get more Renown for it."],
	["Bond", "How close you are to a unit. It grows when you win fights together and when you Hang Out."],
	["Heart", "A mark on a heroine's bond bar. Each heart opens a scene with her."],
	["Hang Out", "Spend an evening with one of the heroines. It costs a little gold, and you don't need any building for it."],
	["Advisor", "The heroine you pick at the start of a run. She gives you a tip every morning."],
]

var _menu: VBoxContainer
var _panel: PeriodPanel
var _settings: SettingsPanel
var _continue: PaperItem
var _settings_item: PaperItem
var _gallery_item: PaperItem
var _tips_item: PaperItem
var _sub: PeriodPanel
var _sub_back: IronButton
var _sub_from: PaperItem


func _ready() -> void:
	add_child(Period.cover(load("res://art/ui/plates/home.jpg")))
	var grade := ViewGrade.new()
	grade.mood = ViewGrade.Mood.DUSK
	add_child(grade)
	var head := VBoxContainer.new()
	head.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	head.position = Vector2(-500, 62)
	head.size = Vector2(1000, 120)
	head.add_theme_constant_override("separation", -6)
	var small := Period.shadowed(Period.title_label("I Got Summoned to Another World", 30, Period.GOLD), Color("2a1408"), 2)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(small)
	var big := Period.shadowed(Period.title_label("to Save the Princess", 64, Color("fbf1da")), Color("2a1408"), 3)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(big)
	add_child(head)

	_panel = PeriodPanel.new()
	_panel.title = "Greywall"
	_panel.pad = Vector4(30, 18, 30, 26)
	_panel.custom_minimum_size = Vector2(420, 0)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 190
	center.add_child(_panel)
	add_child(center)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 0)
	_panel.add_child(_menu)
	_continue = _item("Continue", _on_continue)
	_continue.disabled = not Game.has_run()
	_continue.focus_mode = Control.FOCUS_NONE if _continue.disabled else Control.FOCUS_ALL
	_continue.sub = Game.continue_line()
	_item("New run", func() -> void: Game.ask_new_run(self))
	var castle := _item("Castle grounds", func() -> void: Game.goto(Game.CASTLE))
	castle.sub = "%d Renown to spend" % Game.profile.renown
	if Tutorial.needed(Game.profile):   # r3tut: the castle comes after your first night
		castle.disabled = true   # r3tut
		castle.focus_mode = Control.FOCUS_NONE   # r3tut
		castle.sub = Tips.line("castle_first")   # r3tut
	_gallery_item = _item("Gallery", _open_gallery)
	_tips_item = _item("Tips", _open_tips)
	_settings_item = _item("Settings", _open_settings)
	var quit := _item("Quit", func() -> void: get_tree().quit())
	quit.rule = false

	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	var c2 := CenterContainer.new()
	c2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c2.offset_top = 190
	c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c2.add_child(_settings)
	add_child(c2)
	restore_focus()


func _item(text: String, cb: Callable) -> PaperItem:
	var b := PaperItem.new()
	b.text = text
	b.font_size = 30
	b.pressed.connect(cb)
	_menu.add_child(b)
	return b


func restore_focus() -> void:
	if _sub != null and _sub_back != null:
		_sub_back.grab_focus()
		return
	for c: Node in _menu.get_children():
		var b := c as PaperItem
		if not b.disabled:
			b.grab_focus()
			return


func _on_continue() -> void:
	Game.continue_run()


func _open_settings() -> void:
	_panel.visible = false
	_settings.visible = true
	_settings.focus_first()


func _close_settings() -> void:
	_settings.visible = false
	_panel.visible = true
	_settings_item.grab_focus()


# ---------------------------------------------------------------- Gallery and Tips

## A page in place of the menu: a parchment panel with a title, its rows, and Back at the bottom.
func _open_page(title: String, from: PaperItem) -> VBoxContainer:
	_close_page()
	_sub_from = from
	_panel.visible = false
	_sub = PeriodPanel.new()
	_sub.title = title
	_sub.pad = Vector4(34, 18, 34, 22)
	_sub.custom_minimum_size = Vector2(760, 0)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_top = 190
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_sub)
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_sub.add_child(v)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	v.add_child(body)
	_sub_back = IronButton.new()
	_sub_back.text = "Back"
	_sub_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sub_back.pressed.connect(_close_page)
	v.add_child(_sub_back)
	return body


func _close_page() -> void:
	if _sub == null:
		return
	_sub.get_parent().queue_free()
	_sub = null
	_sub_back = null
	_tips_scroll = null
	_panel.visible = true
	if _sub_from != null:
		_sub_from.grab_focus()


## The Gallery: every heart scene you've seen, per heroine, and the arrival. Each plays again.
func _open_gallery() -> void:
	var body := _open_page("Gallery", _gallery_item)
	var any: bool = false
	var first: Control = null
	if StoryText.seen("arrival") and not StoryText.arrival().is_empty():
		var row := _gallery_row("Greywall")
		var b := _scene_button("The arrival", func() -> void: _play(null, StoryText.arrival(), "Greywall"))
		row.add_child(b)
		body.add_child(row)
		first = b
		any = true
	var prof: Profile = Bond.profile()
	for id: StringName in Bond.HEROINES:
		var n: int = Bond.hearts_seen(prof, id)
		if n <= 0:
			continue
		var d: UnitData = Game.content.unit_by_id(id)
		if d == null:
			continue
		var row := _gallery_row(d.short_name)
		for k: int in range(1, n + 1):
			var b := _scene_button("Heart %d" % k, _play_heart.bind(id, k))
			row.add_child(b)
			if first == null:
				first = b
		body.add_child(row)
		any = true
	if not any:
		var empty := Period.label("No scenes yet. Hang Out with a heroine in the day to see her heart scenes. Every scene you see waits here, so you can play it again.", Period.SMALL, Period.INK2, Period.ITALIC_FONT)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(680, 0)
		body.add_child(empty)
	if first != null:
		first.grab_focus()
	else:
		_sub_back.grab_focus()


func _gallery_row(name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Period.title_label(name, Period.HEADING, Period.BLUE)
	l.custom_minimum_size.x = 170
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


func _scene_button(text: String, cb: Callable) -> IronButton:
	var b := IronButton.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _play_heart(id: StringName, n: int) -> void:
	var scene: Array[Dictionary] = StoryText.heart(id, n)
	if scene.is_empty():
		scene = [{"who": "", "line": StoryText.NOT_WRITTEN}]
	var d: UnitData = Game.content.unit_by_id(id)
	_play(d, scene, "Heart %d with %s" % [n, d.short_name if d != null else String(id)], "heart_%d" % n)


func _play(d: UnitData, scene: Array[Dictionary], heading: String, voice_key: String = "") -> void:
	var f: Control = get_viewport().gui_get_focus_owner()
	var p := EveningPlayer.play_over(self, d if d != null else EveningPlayer.first_speaker(scene), scene, heading, voice_key)
	p.finished.connect(func() -> void:
		if f != null and is_instance_valid(f):
			f.grab_focus())


## Tips: the game's words in plain words.
func _open_tips() -> void:
	var body := _open_page("Tips", _tips_item)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(690, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	# r3tut: the tips you've seen on the screens come first, then the game's words
	var seen: Array[Array] = Tips.seen_list()
	if not seen.is_empty():
		list.add_child(_tips_head("Tips you've seen"))
		for t: Array in seen:
			list.add_child(_tip_row(String(t[0]), String(t[1])))
		list.add_child(_tips_head("The game's words"))
	for t: Array in TIPS:
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.custom_minimum_size = Vector2(660, 0)
		rt.add_theme_color_override("default_color", Period.INK)
		for k: String in ["normal_font_size", "bold_font_size"]:
			rt.add_theme_font_size_override(k, Period.SMALL)
		rt.text = "[b]%s:[/b] %s" % [t[0], t[1]]
		list.add_child(rt)
	_sub_back.grab_focus()
	# the stick scrolls the list while Back has the focus
	_sub_back.focus_neighbor_top = _sub_back.get_path()
	_sub_back.focus_neighbor_bottom = _sub_back.get_path()
	_tips_scroll = scroll


var _tips_scroll: ScrollContainer


## r3tut: a heading on the Tips page.
func _tips_head(text: String) -> Label:
	var l := Period.title_label(text, Period.HEADING, Period.RED_TEXT)
	return l


## r3tut: one "Name: sentence" row on the Tips page.
func _tip_row(name: String, text: String) -> RichTextLabel:
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.custom_minimum_size = Vector2(660, 0)
	rt.add_theme_color_override("default_color", Period.INK)
	for k: String in ["normal_font_size", "bold_font_size"]:
		rt.add_theme_font_size_override(k, Period.SMALL)
	rt.text = "[b]%s:[/b] %s" % [name, text]
	return rt


func _unhandled_input(e: InputEvent) -> void:
	if _sub != null and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_page()


func _input(e: InputEvent) -> void:
	if _sub == null or _tips_scroll == null or not is_instance_valid(_tips_scroll):
		return
	if e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_tips_scroll.scroll_vertical += 80 if e.is_action_pressed("ui_down") else -80
