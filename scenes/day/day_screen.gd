## The day (GDD §5): dawn -> event (from run 3) -> day shop in 2 tabs -> Start Night. Also shows the
## run-end screen. Controller first; keyboard and mouse do the same.
##
## | Action          | Controller | Keyboard   | Day shop                                   |
## |-----------------|------------|------------|--------------------------------------------|
## | cursor up/down  | D-pad      | Arrows     | pick a row                                 |
## | zone_prev/next  | L1 / R1    | Q / E      | Castle tab / Units tab                     |
## | confirm         | A          | Space      | buy the row (Units tab: Hire)              |
## | lock_sell       | Y          | F          | Hang Out (Units tab)                       |
## | cancel          | B          | Backspace  | undo the last buy on the row               |
## | reroll          | X          | R          | Units tab: Tonight / All filter            |
## | ready_speed     | R2 (hold)  | C (hold)   | Start Night                                |
## | pause           | Start      | Esc        | pause menu                                 |
## Mouse: click a row = A, right click = B, the Hire / Hang Out / Start Night buttons work too.
##
## Editor wiring: none. day_screen.tscn is a Node with this script; it builds its 3D castle and HUD in code.
## RunFlow (scripts/day/run_flow.gd) holds the run and the day while scenes change.
class_name DayScreen
extends Node

enum Stage { RELIC, SAVED, CHATS, PERK, DAWN, EVENT, EVENT_RESULT, SHOP, SCOUT, RUN_END }

const MENU_SCENE: String = "res://scenes/menus/start_menu.tscn"
const LIST_W: float = 760.0

var _voiced: String = ""
var run: RunState
var day: DayState
var stage: Stage = Stage.DAWN
var tab: DayState.Tab = DayState.Tab.CASTLE
var all_units: bool = false
var cursor: int = 0
var event_pick: int = 0
var settings: Settings

var _castle: Castle3D
var _ui: Control
var _rows_data: Array[Dictionary] = []
var _row_nodes: Array[PanelContainer] = []
var _last_was_pad: bool = false
var _hold_time: float = 0.0
var _holding: bool = false
var _message_left: float = 0.0
var _tip_shown: bool = false

var _title: Label
var _castle_bar: ProgressBar
var _castle_val: Label
var _gold_lbl: Label
var _home_lbl: Label
var _tabs: HBoxContainer
var _tab_castle: Button
var _tab_units: Button
var _filter_lbl: Label
var _shop_box: PanelContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _card: PanelContainer
var _card_text: RichTextLabel
var _start_btn: Button
var _start_info: Label
var _hold_bar: ProgressBar
var _legend: Label
var _modal_dim: ColorRect
## Run end is her screen (GDD §9a, fix list R2-META-55): full screen, she stands on her banner on the
## left, the result on the right. Built when the run ends.
var _end_layer: CanvasLayer
var _end_back: TalkBackdrop
var _end_page: Control
var _modal: PanelContainer
var _modal_title: Label
var _modal_body: RichTextLabel
## Run-end screen: "More" open (Y).
var _run_end_more: bool = false
var _modal_opts: VBoxContainer
var _modal_hint: Label
var _msg_box: PanelContainer
var _msg: Label
var _pause: MenuList
var _chat: ChatView
## Chats still to play at this dawn.
var _chat_queue: PackedStringArray = PackedStringArray()
var relic_pick: int = 0
var perk_pick: int = 0


func _ready() -> void:
	settings = Settings.current()
	settings.apply_audio()
	run = RunFlow.run
	if run == null:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	Audio.music("day")
	Audio.ambience("amb_day")
	_castle = Castle3D.new()
	_castle.partner = run.content.unit_by_id(run.partner)
	add_child(_castle)
	_build_hud()
	if run.is_over():
		# Hearts and steps filled on the last night have no next dawn: they play here (GDD §7).
		_start_dawn()
		return
	else:
		day = RunFlow.day if RunFlow.day != null else DayState.new(run)
		RunFlow.day = day
		if not run.relic_choices.is_empty():
			stage = Stage.RELIC
		elif day.actions.is_empty():
			_start_dawn()
			return
		else:
			stage = Stage.EVENT if day.event_pending() else Stage.SHOP
	_refresh()


## Dawn (GDD §5 step 1): waiting hearts and chats in the dawn order, then the dawn card. At the run
## end the same queue plays before the run-end card.
func _start_dawn() -> void:
	var seen: PackedStringArray = RunFlow.profile.seen_chats if RunFlow.profile != null else PackedStringArray()
	# "Skip scenes automatically": nothing plays by itself; it all waits in the Gallery (GDD §10).
	_chat_queue = ChatBook.dawn_queue(run, seen) if not settings.skip_scenes else PackedStringArray()
	stage = Stage.CHATS
	_next_chat()


func _next_chat() -> void:
	while not _chat_queue.is_empty():
		var k: String = _chat_queue[0]
		_chat_queue.remove_at(0)
		if _chat.show_chat(k, run.content, settings.ui_px(17), ChatBook.memory(ChatBook.unit_of(k), RunFlow.profile, run)):
			_refresh()
			return
	if run.is_over():
		stage = Stage.RUN_END
		_refresh()
		return
	# Dawn of day 3: pick a partner perk (GDD §7), if one is open.
	stage = Stage.PERK if not run.perk_choices().is_empty() else Stage.DAWN
	perk_pick = 0
	if stage == Stage.PERK:
		_show_tip("partner_perk")
	_refresh()


func _on_chat_done(chat_key: String) -> void:
	RunFlow.mark_chat_seen(chat_key, _chat.last_pick)
	if stage == Stage.CHATS:
		_next_chat()
	else:
		_refresh()


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	KeyBindings.note_device(event)
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_last_was_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_last_was_pad = false
	if _pause.visible or _chat.is_open():
		return
	if event.is_action_pressed(InputActions.PAUSE) and stage != Stage.RUN_END:
		_pause.row = 0
		_pause.visible = true
		_pause.redraw()
		return
	match stage:
		Stage.RELIC:
			var n: int = run.relic_choices.size()
			if event.is_action_pressed(InputActions.CURSOR_UP):
				relic_pick = (relic_pick + n - 1) % n
				_refresh()
			elif event.is_action_pressed(InputActions.CURSOR_DOWN):
				relic_pick = (relic_pick + 1) % n
				_refresh()
			elif event.is_action_pressed(InputActions.CONFIRM):
				_pick_relic(relic_pick)
		Stage.PERK:
			var pn: int = run.perk_choices().size()
			if event.is_action_pressed(InputActions.CURSOR_UP) or event.is_action_pressed(InputActions.CURSOR_DOWN):
				perk_pick = (perk_pick + 1) % maxi(1, pn)
				_refresh()
			elif event.is_action_pressed(InputActions.CONFIRM):
				_pick_perk(perk_pick)
		Stage.SAVED:
			if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				_start_dawn()
			elif event.is_action_pressed(InputActions.CANCEL):
				_quit_to_menu()
		Stage.DAWN:
			if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				stage = Stage.EVENT if day.event_pending() else Stage.SHOP
				_refresh()
		Stage.EVENT:
			if event.is_action_pressed(InputActions.CURSOR_UP) or event.is_action_pressed(InputActions.CURSOR_DOWN):
				event_pick = 1 - event_pick if _event_options() > 1 else 0
				_refresh()
			elif event.is_action_pressed(InputActions.CONFIRM):
				_answer_event(event_pick)
		Stage.EVENT_RESULT, Stage.SCOUT:
			if event.is_action_pressed(InputActions.CONFIRM) or event.is_action_pressed(InputActions.CANCEL) or _is_click(event):
				stage = Stage.SHOP
				_refresh()
		Stage.SHOP:
			_shop_input(event)
		Stage.RUN_END:
			if event.is_action_pressed(InputActions.REROLL) and story_offer(run, RunFlow.profile):
				RunFlow.profile.story_next = not RunFlow.profile.story_next
				RunFlow.save_profile()
				Audio.play("ui_toggle")
				_refresh()
			elif event.is_action_pressed(InputActions.LOCK_SELL):
				_run_end_more = not _run_end_more
				Audio.play("ui_toggle")
				_refresh()
			elif event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				RunFlow.close_run()
				get_tree().change_scene_to_file(MENU_SCENE)


func _shop_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.CURSOR_UP, true):
		_move(-1)
	elif event.is_action_pressed(InputActions.CURSOR_DOWN, true):
		_move(1)
	elif event.is_action_pressed(InputActions.ZONE_PREV) or event.is_action_pressed(InputActions.ZONE_NEXT):
		_switch_tab()
	elif event.is_action_pressed(InputActions.REROLL) and tab == DayState.Tab.UNITS:
		all_units = not all_units
		cursor = 0
		_refresh()
	elif event.is_action_pressed(InputActions.CONFIRM):
		_press_a(cursor)
	elif event.is_action_pressed(InputActions.LOCK_SELL):
		_press_y(cursor)
	elif event.is_action_pressed(InputActions.CANCEL):
		_press_b(cursor)
	elif event.is_action_pressed(InputActions.READY_SPEED):
		_holding = true
		_hold_time = 0.0


func _process(delta: float) -> void:
	UiTheme.center_ui(_ui)
	if _end_layer != null:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		_end_back.size = vp
		_end_page.position = Vector2(floorf(maxf(0.0, vp.x - 1280.0) * 0.5), floorf(maxf(0.0, vp.y - 800.0) * 0.5))
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_msg_box.visible = false
	if _holding and stage == Stage.SHOP:
		if Input.is_action_pressed(InputActions.READY_SPEED):
			_hold_time += delta
			_hold_bar.value = clampf(_hold_time / (float(settings.hold_ms) / 1000.0), 0.0, 1.0) * 100.0
			if _hold_time >= float(settings.hold_ms) / 1000.0:
				_holding = false
				_start_night()
		else:
			_holding = false
			if settings.press_twice and _hold_time < 0.3:
				_flash("Hold R2 to start the night.")
	if not _holding and _hold_bar != null:
		_hold_bar.value = 0.0


func _move(d: int) -> void:
	if _rows_data.is_empty():
		return
	var before: int = cursor
	cursor = clampi(cursor + d, 0, _rows_data.size() - 1)
	if cursor != before:
		Audio.play("ui_move")
	_refresh()


func _switch_tab() -> void:
	tab = DayState.Tab.UNITS if tab == DayState.Tab.CASTLE else DayState.Tab.CASTLE
	Audio.play("ui_open")
	cursor = 0
	_refresh()
	_show_tip("hire" if tab == DayState.Tab.UNITS else "buildings")


## A: buy the row (Units tab: Hire). On a Scout row that is done: show the waves again.
func _press_a(i: int) -> void:
	if i < 0 or i >= _rows_data.size():
		return
	var r: Dictionary = _rows_data[i]
	if r["tab"] == DayState.Tab.UNITS:
		_buy(r["hire_row"])
		return
	if r["row"] == DayState.ROW_SCOUT and day.scouted():
		stage = Stage.SCOUT
		_refresh()
		return
	if _buy(r["row"]) and r["row"] == DayState.ROW_SCOUT:
		stage = Stage.SCOUT
		_show_tip("scout")
		_refresh()


func _press_y(i: int) -> void:
	if i < 0 or i >= _rows_data.size() or _rows_data[i]["tab"] != DayState.Tab.UNITS:
		return
	var r: Dictionary = _rows_data[i]
	if _buy(r["hang_row"]):
		_play_step_chat(r["unit"])
		if r["partner"]:
			_show_tip("rested")
		else:
			_show_tip("hang_out")
		_say_hang_out(r["unit"], bool(r["partner"]))


## A normal unit's step chat plays right away when a Hang Out fills the step (GDD §7).
func _play_step_chat(u: UnitData) -> void:
	if BondRules.uses_hearts(day.dcfg, u):
		return   # hearts play at the next dawn
	var st: int = BondRules.open_stage(day.dcfg, u, day.bond_after_today(u), run.heart3_done.has(u.id), run.heart5_done.has(u.id))
	var k: String = ChatBook.key(u, day.dcfg, st)
	if st > 0 and RunFlow.profile != null and not RunFlow.profile.seen_chats.has(k) and day.buys[-1]["locked"]:
		_chat.show_chat(k, run.content, settings.ui_px(17))


## B: undo the last buy on this row (a unit row: whichever of Hire / Hang Out was bought last).
func _press_b(i: int) -> void:
	if i < 0 or i >= _rows_data.size():
		return
	var r: Dictionary = _rows_data[i]
	var key: String = r.get("row", "")
	if r["tab"] == DayState.Tab.UNITS:
		key = ""
		for b: Dictionary in day.buys:
			if b["row"] == r["hire_row"] or b["row"] == r["hang_row"]:
				key = b["row"]
		if key == "":
			_flash("Nothing to undo here")
			return
	if day.undo(key):
		Audio.play("sell")
		RunFlow.save_day()
		_flash("Undone: gold back")
	else:
		_flash(day.last_message)
	_refresh()


func _buy(row: String) -> bool:
	var ok: bool = day.buy(row)
	if ok:
		Audio.play("buy")
		RunFlow.save_day()
	else:
		Audio.play("ui_error")
		_flash(day.last_message)
	_refresh()
	return ok


func _pick_relic(i: int) -> void:
	if i < 0 or i >= run.relic_choices.size():
		return
	RunFlow.pick_relic(run.relic_choices[i])
	# War Drums asks for a trait next, and a Bounty win gives one more pick.
	stage = Stage.RELIC if not run.relic_choices.is_empty() else Stage.SAVED
	relic_pick = 0
	_refresh()


func _pick_perk(i: int) -> void:
	var ch: Array[PartnerPerkData] = run.perk_choices()
	if i < 0 or i >= ch.size():
		return
	RunFlow.pick_perk(ch[i].id)
	stage = Stage.DAWN
	_refresh()


func _quit_to_menu() -> void:
	RunFlow.save_day()
	RunFlow.run = null
	RunFlow.day = null
	get_tree().change_scene_to_file(MENU_SCENE)


func _answer_event(choice: int) -> void:
	if day.choose_event(choice):
		Audio.play("ui_confirm")
		RunFlow.save_day()
		stage = Stage.EVENT_RESULT
	else:
		_flash(day.last_message)
	_refresh()


func _start_night() -> void:
	if day == null or day.event_pending():
		return
	get_tree().change_scene_to_file(RunFlow.start_night())


func _is_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT


## A button name for HUD text, following the player's button map (Settings > Controls).
func _btn(pad: String, key: String) -> String:
	return KeyBindings.shown(pad, key, _last_was_pad)


# ================================================================ HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.size = Vector2(1280, 800)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UiTheme.make(settings)
	layer.add_child(_ui)

	# Top left: castle health and gold.
	var top := PanelContainer.new()
	top.position = Vector2(14, 12)
	_ui.add_child(top)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	top.add_child(trow)
	trow.add_child(UiTheme.icon_rect("castle", 34))
	_castle_bar = ProgressBar.new()
	_castle_bar.custom_minimum_size = Vector2(186, 30)
	_castle_bar.show_percentage = false
	_castle_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(_castle_bar)
	_castle_val = Label.new()
	_castle_val.set_anchors_preset(Control.PRESET_FULL_RECT)
	_castle_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_castle_val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_castle_bar.add_child(_castle_val)
	trow.add_child(UiTheme.icon_rect("gold", 34))
	_gold_lbl = UiTheme.label("", settings.ui_px(28), UiTheme.GOLD, "title")
	trow.add_child(_gold_lbl)
	# War Chest (GDD §3): "◉13 stays home" next to the purse when you hold more than you can carry.
	_home_lbl = UiTheme.label("", settings.ui_px(17), UiTheme.PARCH)
	_home_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(_home_lbl)

	_title = Label.new()
	_title.theme_type_variation = "Heading"
	_title.position = Vector2(0, 14)
	_title.size = Vector2(1280, 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_title)

	# The day shop (left).
	_shop_box = PanelContainer.new()
	_shop_box.position = Vector2(14, 70)
	_shop_box.custom_minimum_size = Vector2(LIST_W, 668)
	_shop_box.size = Vector2(LIST_W, 668)
	_ui.add_child(_shop_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_shop_box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	_tabs = head
	_tab_castle = Button.new()
	_tab_castle.focus_mode = Control.FOCUS_NONE
	_tab_castle.icon = UiTheme.icon_sized("castle", 22)
	_tab_castle.pressed.connect(func() -> void:
		if tab != DayState.Tab.CASTLE:
			_switch_tab())
	head.add_child(_tab_castle)
	_tab_units = Button.new()
	_tab_units.focus_mode = Control.FOCUS_NONE
	_tab_units.icon = UiTheme.icon_sized("partner", 22)
	_tab_units.pressed.connect(func() -> void:
		if tab != DayState.Tab.UNITS:
			_switch_tab())
	head.add_child(_tab_units)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_filter_lbl = Label.new()
	_filter_lbl.theme_type_variation = "Small"
	_filter_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	_filter_lbl.gui_input.connect(func(e: InputEvent) -> void:
		if _is_click(e) and tab == DayState.Tab.UNITS:
			all_units = not all_units
			cursor = 0
			_refresh())
	head.add_child(_filter_lbl)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(LIST_W - 24, 586)
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

	# The dawn card (right, pinned).
	_card = PanelContainer.new()
	_card.position = Vector2(894, 70)
	_card.custom_minimum_size = Vector2(372, 0)
	_card.add_theme_stylebox_override("panel", HeraldryStyle.banner(Color("1f2e5a")))
	_ui.add_child(_card)
	_card_text = RichTextLabel.new()
	_card_text.bbcode_enabled = true
	_card_text.fit_content = true
	_card_text.custom_minimum_size = Vector2(344, 0)
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_text)

	# Start Night (bottom right).
	var sbox := PanelContainer.new()
	sbox.position = Vector2(894, 666)
	sbox.custom_minimum_size = Vector2(372, 0)
	_ui.add_child(sbox)
	var scol := VBoxContainer.new()
	scol.add_theme_constant_override("separation", 4)
	sbox.add_child(scol)
	_start_btn = Button.new()
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.icon = UiTheme.icon_sized("moon", 26)
	_start_btn.custom_minimum_size = Vector2(344, 46)
	_start_btn.pressed.connect(_start_night)
	# Start Night is the one red wax seal on the hub (GDD §9a).
	for st: String in ["normal", "hover", "pressed"]:
		_start_btn.add_theme_stylebox_override(st, HeraldryStyle.seal(st != "normal"))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		_start_btn.add_theme_color_override(c, UiTheme.PARCH)
	scol.add_child(_start_btn)
	_hold_bar = ProgressBar.new()
	_hold_bar.custom_minimum_size = Vector2(344, 6)
	_hold_bar.show_percentage = false
	scol.add_child(_hold_bar)
	_start_info = Label.new()
	_start_info.theme_type_variation = "Small"
	_start_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scol.add_child(_start_info)

	_legend = Label.new()
	_legend.theme_type_variation = "Small"
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.visible = settings.button_legend
	col.add_child(_legend)

	# Modal (dawn, event, Scout, run end).
	_modal_dim = ColorRect.new()
	_modal_dim.color = Color(0.02, 0.02, 0.03, 0.55)
	_modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_modal_dim)
	_modal = PanelContainer.new()
	_modal.add_theme_stylebox_override("panel", HeraldryStyle.banner(Color("1f2e5a")))
	_ui.add_child(_modal)
	var mcol := VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 12)
	_modal.add_child(mcol)
	_modal_title = Label.new()
	_modal_title.theme_type_variation = "Heading"
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mcol.add_child(_modal_title)
	_modal_body = RichTextLabel.new()
	_modal_body.bbcode_enabled = true
	_modal_body.fit_content = true
	_modal_body.custom_minimum_size = Vector2(620, 0)
	mcol.add_child(_modal_body)
	_modal_opts = VBoxContainer.new()
	_modal_opts.add_theme_constant_override("separation", 6)
	mcol.add_child(_modal_opts)
	_modal_hint = Label.new()
	_modal_hint.theme_type_variation = "Small"
	_modal_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mcol.add_child(_modal_hint)

	_msg_box = PanelContainer.new()
	_msg_box.add_theme_stylebox_override("panel", UiTheme.panel_box(Color(0.16, 0.12, 0.08, 0.97), UiTheme.GOLD_DIM, 2, 8, 10))
	_msg_box.visible = false
	_msg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_msg_box)
	_msg = Label.new()
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.custom_minimum_size = Vector2(430, 0)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_box.add_child(_msg)

	_pause = MenuList.new()
	_pause.title = "Paused"
	_pause.footer = "{A} confirm · {B} back"
	_pause.add_button("Back to the day", func() -> void: _pause.visible = false)
	# Change Assist at any dawn (GDD §6). Stored on the run, never in Settings. Any Assist puts the run on Normal.
	var castle_i: int = maxi(0, RunState.ASSIST_CASTLE.find(run.assist_castle))
	var enemy_i: int = maxi(0, RunState.ASSIST_ENEMY.find(run.assist_enemy_pm))
	_pause.add_choice("Assist · Castle health", PackedStringArray(["+0", "+20", "+40"]), castle_i,
		func(i: int) -> void: _change_assist(RunState.ASSIST_CASTLE[i], run.assist_enemy_pm, run.assist_retry),
		"Extra castle health (on top of Walls). Any Assist puts the run on Normal.")
	_pause.add_choice("Assist · Enemy strength", PackedStringArray(["100%", "85%", "70%", "55%"]), enemy_i,
		func(i: int) -> void: _change_assist(run.assist_castle, RunState.ASSIST_ENEMY[i], run.assist_retry),
		"Starts with tonight's fights.")
	_pause.add_choice("Assist · Retry a lost night", PackedStringArray(["Off", "Once", "Every night"]), run.assist_retry,
		func(i: int) -> void: _change_assist(run.assist_castle, run.assist_enemy_pm, i),
		"When the castle falls, play that night again from its start.")
	_pause.add_button("Quit to menu (the run is saved)", _quit_to_menu)
	_ui.add_child(_pause)
	_chat = ChatView.new()
	_ui.add_child(_chat)
	_chat.finished.connect(_on_chat_done)
	_pause.visible = false
	_pause.closed.connect(func() -> void: _pause.visible = false)


func _refresh() -> void:
	if _ui == null:
		return
	_castle.levels = run.buildings.duplicate()
	if day != null:
		var today: Dictionary = day.building_levels_today()
		for id: Variant in today:
			_castle.levels[id] = run.level_of(id) + int(today[id])
	var castle_hp: int = day.castle_now() if day != null else run.castle_health
	_castle_bar.max_value = run.castle_max
	_castle_bar.value = castle_hp
	_castle_val.text = "%d / %d" % [castle_hp, run.castle_max]
	_castle_val.add_theme_font_size_override("font_size", settings.ui_px(17))
	_gold_lbl.text = str(day.gold_now() if day != null else run.gold)
	var home: int = day.stays_home() if day != null and stage != Stage.RUN_END else 0
	_home_lbl.text = "· ◉%d stays home" % home if home > 0 else ""
	var in_day: bool = stage != Stage.RUN_END and day != null
	_shop_box.visible = in_day
	_card.visible = in_day
	_start_btn.get_parent().get_parent().visible = in_day
	if in_day:
		_title.text = "Day %d  ·  Night %d tonight" % [day.day, run.night]
		_refresh_shop()
		_refresh_card()
		_refresh_start()
	else:
		_title.text = ""
	_refresh_modal()
	_castle.refresh()


func _refresh_shop() -> void:
	_tab_castle.text = "Castle"
	_tab_units.text = "Units"
	_tab_castle.add_theme_color_override("font_color", UiTheme.INK if tab == DayState.Tab.CASTLE else Color("6b6458"))
	_tab_units.add_theme_color_override("font_color", UiTheme.INK if tab == DayState.Tab.UNITS else Color("6b6458"))
	_filter_lbl.text = ("%s  %s" % [_btn("X", "R"), "Showing: All units" if all_units else "Showing: Tonight's units"]) if tab == DayState.Tab.UNITS else "%s / %s  switch tab" % [_btn("L1", "Q"), _btn("R1", "E")]
	_rows_data = day.castle_rows() if tab == DayState.Tab.CASTLE else day.unit_rows(all_units)
	cursor = clampi(cursor, 0, maxi(0, _rows_data.size() - 1))
	for n: Node in _list.get_children():
		n.queue_free()
	_row_nodes.clear()
	for i: int in _rows_data.size():
		var node: PanelContainer = _make_row(i, _rows_data[i])
		_list.add_child(node)
		_row_nodes.append(node)
	if cursor < _row_nodes.size():
		_scroll.ensure_control_visible.call_deferred(_row_nodes[cursor])
	_castle.focus = StringName(DayState._target(_rows_data[cursor]["row"])) if tab == DayState.Tab.CASTLE and not _rows_data.is_empty() and str(_rows_data[cursor]["row"]).begins_with("b:") else &""
	var a: String = _btn("A", "Space")
	var b: String = _btn("B", "Backspace")
	if tab == DayState.Tab.CASTLE:
		_legend.text = "%s Buy   ·   %s Undo   ·   %s Units tab   ·   hold %s Start Night" % [a, b, _btn("R1", "E"), _btn("R2", "C")]
	else:
		_legend.text = "%s Hire   ·   %s Hang Out   ·   %s Undo   ·   %s filter   ·   hold %s Start Night" % [a, _btn("Y", "F"), b, _btn("X", "R"), _btn("R2", "C")]


func _make_row(i: int, r: Dictionary) -> PanelContainer:
	var on: bool = i == cursor and stage == Stage.SHOP
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiTheme.focus_box(Color(0.13, 0.11, 0.09, 0.92), 8) if on else UiTheme.panel_box(Color(0.13, 0.11, 0.09, 0.92), UiTheme.GOLD_DIM, 1, 8, 8))
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			var mb: InputEventMouseButton = e
			if mb.button_index == MOUSE_BUTTON_LEFT:
				cursor = i
				_press_a(i)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				cursor = i
				_press_b(i))
	box.mouse_entered.connect(func() -> void:
		if cursor != i and stage == Stage.SHOP:
			cursor = i
			_restyle_rows())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	box.add_child(h)
	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.add_theme_constant_override("separation", 2)
	if r["tab"] == DayState.Tab.CASTLE:
		h.add_child(UiTheme.icon_rect(str(r.get("icon", "castle")), 40))
		h.add_child(txt)
		var title: String = r["title"]
		if r.has("max_level"):
			title += "  " + "◆".repeat(int(r["level"])) + "◇".repeat(maxi(0, int(r["max_level"]) - int(r["level"])))
		if int(r["bought"]) > 0:
			title += "   ✓ bought" + (" ×%d" % int(r["bought"]) if int(r["bought"]) > 1 else "")
		txt.add_child(UiTheme.label(title, settings.ui_px(19), UiTheme.PARCH, "bold"))
		txt.add_child(UiTheme.label(str(r["tonight"]), settings.ui_px(16), UiTheme.GOOD if r["can_buy"] else UiTheme.MUTED))
		if not r["can_buy"] and str(r["why_not"]) != "":
			txt.add_child(UiTheme.label(str(r["why_not"]), settings.ui_px(16), UiTheme.BAD if r["why_not"] == "Not enough gold" else UiTheme.MUTED))
		h.add_child(_price_label(int(r["price"]), r["can_buy"]))
		if r["can_undo"]:
			h.add_child(_small_button("Undo", func() -> void: cursor = i; _press_b(i)))
	else:
		var u: UnitData = r["unit"]
		var chip := ColorRect.new()
		chip.color = UiTheme.cost_color(u.cost)
		chip.custom_minimum_size = Vector2(8, 52)
		h.add_child(chip)
		h.add_child(txt)
		var name: String = u.display_name
		if r["partner"]:
			name = "♥ " + name + "  (partner)"
		var nrow := HBoxContainer.new()
		nrow.add_theme_constant_override("separation", 6)
		nrow.add_child(UiTheme.label(name, settings.ui_px(18), UiTheme.PARCH, "bold"))
		for t: TraitData in u.traits():
			var tb := TextureRect.new()
			tb.texture = UiTheme.trait_badge(t.id, 1)
			tb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tb.custom_minimum_size = Vector2(18, 22)
			nrow.add_child(tb)
		nrow.add_child(UiTheme.label("Cost %d" % u.cost, settings.ui_px(16), UiTheme.cost_color(u.cost)))
		txt.add_child(nrow)
		# Bond bar.
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 8)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(180, 12)
		bar.show_percentage = false
		bar.max_value = BondRules.bar_size(day.dcfg, u)
		bar.value = int(r["bond"])
		var fill := UiTheme.panel_box(UiTheme.PINK, Color(0, 0, 0, 0), 0, 3, 0)
		fill.shadow_size = 0
		bar.add_theme_stylebox_override("fill", fill)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		brow.add_child(bar)
		var bt: String = str(r["bond_text"])
		if r["bar_full"]:
			bt += " · Bar full"
		elif r["full_for_run"]:
			bt += " · Full for this run"
		brow.add_child(UiTheme.label(bt, settings.ui_px(16), UiTheme.MUTED))
		txt.add_child(brow)
		txt.add_child(UiTheme.label(str(r["tonight"]), settings.ui_px(16), UiTheme.GOOD if r["hang_ok"] or r["hire_ok"] else UiTheme.MUTED))
		# Hire and Hang Out buttons.
		var hire_txt: String = "Hire —" if int(r["hire_price"]) < 0 else ("Hired ✓" if int(r["hire_bought"]) > 0 else "Hire ◉%d" % int(r["hire_price"]))
		var hb: Button = _small_button(hire_txt, func() -> void: cursor = i; _press_a(i))
		hb.disabled = not r["hire_ok"]
		hb.tooltip_text = str(r["hire_why"])
		h.add_child(hb)
		var gb: Button = _small_button("Hang Out ✓" if int(r["hang_bought"]) > 0 else "Hang Out ◉%d" % int(r["hang_price"]), func() -> void: cursor = i; _press_y(i))
		gb.disabled = not r["hang_ok"]
		gb.tooltip_text = str(r["hang_why"])
		h.add_child(gb)
		if i == cursor:
			var why := PackedStringArray()
			if not r["hire_ok"] and str(r["hire_why"]) != "" and int(r["hire_bought"]) == 0:
				why.append("Hire: " + str(r["hire_why"]))
			if not r["hang_ok"] and str(r["hang_why"]) != "" and int(r["hang_bought"]) == 0:
				why.append("Hang Out: " + str(r["hang_why"]))
			if not why.is_empty():
				txt.add_child(UiTheme.label("  ·  ".join(why), settings.ui_px(16), UiTheme.MUTED))
	return box


func _restyle_rows() -> void:
	for k: int in _row_nodes.size():
		var on: bool = k == cursor
		_row_nodes[k].add_theme_stylebox_override("panel", UiTheme.focus_box(Color(0.13, 0.11, 0.09, 0.92), 8) if on else UiTheme.panel_box(Color(0.13, 0.11, 0.09, 0.92), UiTheme.GOLD_DIM, 1, 8, 8))


func _price_label(price: int, ok: bool) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.custom_minimum_size = Vector2(70, 0)
	if price > 0:
		h.add_child(UiTheme.icon_rect("gold", 22))
		h.add_child(UiTheme.label(str(price), settings.ui_px(20), UiTheme.GOLD if ok else UiTheme.MUTED, "title"))
	return h


func _small_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", settings.ui_px(16))
	b.pressed.connect(on_press)
	return b


func _refresh_card() -> void:
	var d: Dictionary = day.dawn_card()
	var lines := PackedStringArray()
	lines.append("[font_size=%d][b]TONIGHT · NIGHT %d[/b][/font_size]" % [settings.ui_px(20), run.night])
	lines.append("[b]%s[/b]" % d["effect"])
	if str(d.get("effect_text", "")) != "":
		lines.append("[i]%s[/i]" % d["effect_text"])
	if str(d.get("effect_buff", "")) != "":
		lines.append("▲ %s" % d["effect_buff"])
	lines.append("Enemies: [b]%s[/b]" % d["enemies"])
	lines.append("Start level %d  ·  night pay +◉%d" % [day.night_options().start_level, day.night_options().night_pay])
	if run.night > 1:
		lines.append("Last night: lost %d castle health · Castle: [b]%s[/b]" % [int(d["last_night"]), d["castle_state"]])
	var ask: int = day.night_options().ask
	if ask != 0 and day.partner() != null:
		lines.append("[color=#ff7099]♥[/color] %s asks: %s" % [day.partner().first_name(), AskRules.text(ask, day.partner())])
	if bool(d["breach"]):
		lines.append("[b]Breach:[/b] first Heal ◉%d for +%d, partner Rested for free" % [day.dcfg.breach_heal_price, day.dcfg.breach_heal_amount])
	if int(d["healed"]) > 0:
		lines.append("Chapel: +%d castle health at dawn" % int(d["healed"]))
	if day.is_rested():
		lines.append("%s is Rested: +%d mana every fight" % [day.partner().first_name(), day.dcfg.rested_mana])
	for hline: String in d["hearts"]:
		lines.append("%s" % hline)
	if day.event != null and day.event_choice >= 0:
		lines.append("")
		lines.append("[i]%s: %s[/i]" % [day.event_text.get("title", ""), day.event_result])
	if not run.relics.is_empty():
		var rn := PackedStringArray()
		for id: StringName in run.relics:
			rn.append(run.day_content.relic(id).display_name)
		lines.append("Relics: %s" % ", ".join(rn))
	if run.partner_perk != &"":
		var pk: PartnerPerkData = run.day_content.perk(run.partner_perk)
		if pk != null:
			lines.append("Partner perk: %s" % pk.display_name)
	var hired: PackedStringArray = day.night_options().hired
	if not hired.is_empty():
		var names := PackedStringArray()
		for id: String in hired:
			names.append(run.content.unit_by_id(StringName(id)).first_name())
		lines.append("On tonight's bench: %s" % ", ".join(names))
	_card_text.text = "\n".join(lines)


func _refresh_start() -> void:
	var o: NightOptions = day.night_options()
	_start_btn.text = "Start Night  (hold %s)" % _btn("R2", "C")
	_start_btn.disabled = day.event_pending()
	_start_info.text = "Carry ◉%d → tonight +◉%d pay" % [day.carry(), o.night_pay]
	if day.stays_home() > 0:
		_start_info.text += " · ◉%d stays home" % day.stays_home()


func _event_options() -> int:
	return 1 if str(day.event_text.get("option_b", "")) == "" else 2


func _refresh_modal() -> void:
	var show: bool = stage != Stage.SHOP and stage != Stage.CHATS
	_modal_dim.visible = show
	_modal.visible = show
	for n: Node in _modal_opts.get_children():
		_modal_opts.remove_child(n)
		n.queue_free()
	if not show:
		return
	var a: String = _btn("A", "Space")
	match stage:
		Stage.RELIC:
			_modal_title.text = "Night %d survived · pick a relic" % (run.night - 1)
			_modal_body.text = "[center]A relic is a rule for the rest of the run.[/center]"
			for k: int in run.relic_choices.size():
				var rel: RelicData = run.day_content.relic(run.relic_choices[k])
				var b: Button = _small_button(("▶ " if k == relic_pick else "   ") + RelicData.choice_label(rel, run.relic_choices[k], run.content), func() -> void: relic_pick = k; _pick_relic(k))
				b.icon = UiTheme.icon_sized(rel.icon, 26)
				b.custom_minimum_size = Vector2(620, 50)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				if k == relic_pick:
					UiTheme.mark_focus(b)
				_modal_opts.add_child(b)
			_modal_hint.text = "▲ ▼ pick  ·  %s take it" % a
		Stage.PERK:
			var pu: UnitData = run.content.unit_by_id(run.partner)
			var ch: Array[PartnerPerkData] = run.perk_choices()
			_modal_title.text = "Pick a partner perk"
			_modal_body.text = "[center]%s's perk works for the rest of the run, from tonight.[/center]" % (pu.first_name() if pu != null else "Your partner")
			for k: int in ch.size():
				var pk: PartnerPerkData = ch[k]
				var b: Button = _small_button(("▶ " if k == perk_pick else "   ") + "%s: %s" % [pk.display_name, pk.card_text()], func() -> void: perk_pick = k; _pick_perk(k))
				b.icon = UiTheme.icon_sized(pk.icon, 26)
				b.custom_minimum_size = Vector2(620, 50)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				if k == perk_pick:
					UiTheme.mark_focus(b)
				_modal_opts.add_child(b)
			_modal_hint.text = ("▲ ▼ pick  ·  %s take it" % a) if ch.size() > 1 else ("%s take it" % a)
		Stage.SAVED:
			_modal_title.text = "Run saved"
			var names := PackedStringArray()
			for id: StringName in run.relics:
				names.append(run.day_content.relic(id).display_name)
			var gold_note: String = "No new relic tonight · +◉%d\n\n" % run.dcfg.empty_relic_gold if run.relic_gold_note else ""
			_modal_body.text = "[center]%sGood place to stop.\n\nRelics: %s[/center]" % [gold_note, ", ".join(names)]
			_modal_hint.text = "%s Go on  ·  %s Quit to Menu" % [a, _btn("B", "Backspace")]
		Stage.DAWN:
			var d: Dictionary = day.dawn_card()
			_modal_title.text = "Dawn · Day %d" % day.day
			var body := PackedStringArray()
			var line: Dictionary = d["dawn_line"]
			if not line.is_empty() and settings.shows_line("dawn"):
				body.append("[center][b]%s:[/b] “%s”[/center]" % [line["name"], line["text"]])
				var tag: String = "%d:%s" % [day.day, line["key"]]
				if _voiced != tag:
					_voiced = tag
					Audio.voice(str(line["speaker"]), str(line["key"]))
				body.append("")
			if run.night > 1:
				body.append("[center]Last night the castle lost %d health. The castle is %s.[/center]" % [int(d["last_night"]), str(d["castle_state"]).to_lower()])
			if int(d["healed"]) > 0:
				body.append("[center]The Chapel heals the walls: +%d castle health.[/center]" % int(d["healed"]))
			for hline: String in d["hearts"]:
				body.append("[center]%s[/center]" % hline)
			body.append("")
			body.append("[center]Tonight: [b]%s[/b]  ·  Enemies: [b]%s[/b][/center]" % [d["effect"], d["enemies"]])
			_modal_body.text = "\n".join(body)
			_modal_hint.text = "%s Go to the day shop" % a
		Stage.EVENT, Stage.EVENT_RESULT:
			var w: Dictionary = day.event_text
			_modal_title.text = str(w.get("title", "Event"))
			var t: String = str(w.get("text", ""))
			if str(w.get("worry", "")) != "":
				t = str(w["worry"])
			if stage == Stage.EVENT:
				_modal_body.text = "[center]%s[/center]" % t
				for k: int in _event_options():
					var opt: String = str(w.get("option_a" if k == 0 else "option_b", ""))
					var res: String = str(w.get("result_a" if k == 0 else "result_b", ""))
					var b: Button = _small_button(("▶ " if k == event_pick else "   ") + opt, func() -> void: event_pick = k; _answer_event(k))
					b.custom_minimum_size = Vector2(620, 44)
					b.alignment = HORIZONTAL_ALIGNMENT_LEFT
					b.tooltip_text = res
					if k == event_pick:
						UiTheme.mark_focus(b)
					_modal_opts.add_child(b)
				_modal_hint.text = "▲ ▼ pick  ·  %s choose  ·  gold now %d" % [a, day.gold_now()]
			else:
				_modal_body.text = "[center]%s[/center]" % day.event_result
				_modal_hint.text = "%s Go to the day shop" % a
		Stage.SCOUT:
			_modal_title.text = "Scout · Night %d" % run.night
			_modal_body.text = "\n".join(day.scout_lines())
			_modal_hint.text = "%s Back" % a
		Stage.RUN_END:
			_show_end_view()
			var title: String = PartnerLines.story("run_won_title" if run.won else "run_lost_title")
			_modal_title.text = title if title != "" else ("Victory! Greywall stands." if run.won else "The castle fell")
			_modal_body.text = run_end_more_text(run, RunFlow.profile) if _run_end_more else _run_end_text()
			if not _run_end_more:
				var end_line: Dictionary = PartnerLines.voiced(run.partner, PartnerLines.run_end_key(run))
				var story: String = PartnerLines.story("run_won_text" if run.won else "run_lost_text")
				var top := PackedStringArray()
				if story != "":
					top.append("[center][i][color=#c9b8a8]%s[/color][/i][/center]" % story)
				var pu: UnitData = run.content.unit_by_id(run.partner)
				if not end_line.is_empty() and pu != null and settings.shows_line("run_end"):
					top.append("[center][b]%s:[/b] “%s”[/center]" % [pu.first_name(), end_line["text"]])
					if _voiced != "end:" + str(end_line["key"]):
						_voiced = "end:" + str(end_line["key"])
						Audio.voice(str(end_line["speaker"]), str(end_line["key"]))
				if pu != null:
					top.append("[center][i]%s[/i][/center]" % END_HOOK)
				if not top.is_empty():
					_modal_body.text = "\n".join(top) + "\n\n" + _modal_body.text
			_modal_hint.text = "%s Back to the menu  ·  %s %s" % [a, _btn("Y", "F"), "Less" if _run_end_more else "More"]
			if story_offer(run, RunFlow.profile):
				_modal_hint.text += "  ·  %s %s" % [_btn("X", "R"), "Story help is on for the next run ✓" if RunFlow.profile.story_next else "Next run with Story help?"]
	_modal.reset_size()
	var sz: Vector2 = _modal.get_combined_minimum_size()
	if stage == Stage.RUN_END:
		_modal.position = Vector2(860.0 - sz.x * 0.5, maxf(20.0, 400.0 - sz.y * 0.5))
	else:
		_modal.position = Vector2(640.0 - sz.x * 0.5, 380.0 - sz.y * 0.5)


## The hook under her run-end line (GDD top and §9a).
const END_HOOK: String = "Your army is gone at dawn. She stays."


## Builds her run-end screen once: dawn on the wall walk, her banner on the left with her arms and her
## (talk puppet, or her painting until her layers exist), and the result panel moved to the right.
func _show_end_view() -> void:
	if _end_layer != null:
		return
	_end_layer = CanvasLayer.new()
	_end_layer.layer = 15
	add_child(_end_layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = _ui.theme
	_end_layer.add_child(root)
	var pu: UnitData = run.content.unit_by_id(run.partner)
	var house: Color = UiTheme.house(run.partner)
	_end_back = TalkBackdrop.new()
	_end_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_back.setup(TalkBackdrop.Place.WALL_WALK, house)
	_end_back.size = get_viewport().get_visible_rect().size
	root.add_child(_end_back)
	_end_page = Control.new()
	_end_page.size = Vector2(1280, 800)
	_end_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_end_page)
	var banner := Panel.new()
	banner.add_theme_stylebox_override("panel", HeraldryStyle.banner(house.darkened(0.35)))
	banner.position = Vector2(60, 16)
	banner.size = Vector2(400, 690)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_page.add_child(banner)
	var arms := TextureRect.new()
	arms.texture = UiTheme.arms(run.partner)
	arms.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arms.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arms.position = Vector2(60 + 200 - 45, 50)
	arms.size = Vector2(90, 108)
	_end_page.add_child(arms)
	if pu != null and HeroinePuppet.has_puppet(pu.id):
		var her := HeroinePuppet.new()
		her.reduced_motion = settings.reduced_motion
		_end_page.add_child(her)
		her.load_folder(HeroinePuppet.DIR + String(pu.id))
		var k: float = 440.0 / maxf(her.canvas_size.x, 1.0)
		her.scale = Vector2(k, k)
		her.position = Vector2(260.0 - her.canvas_size.x * k * 0.5, 800.0 - her.canvas_size.y * k)
	elif pu != null and ResourceLoader.exists("res://art/units2d/%s.png" % pu.id):
		var pic := TextureRect.new()
		pic.texture = load("res://art/units2d/%s.png" % pu.id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(70, 170)
		pic.size = Vector2(380, 630)
		_end_page.add_child(pic)
	_modal_dim.visible = false
	_modal.get_parent().remove_child(_modal)
	_end_page.add_child(_modal)
	_modal.add_theme_stylebox_override("panel", HeraldryStyle.sheet(Color(0.07, 0.06, 0.09, 0.94), false, 26.0, house))


## "Next run with Story help?" (GDD §6): a lost run on runs 1-3 before your first win.
static func story_offer(r: RunState, profile: Profile) -> bool:
	return profile != null and not r.won and r.run_number <= 3 and profile.runs_won == 0 and not r.assisted()


## Run-end screen (GDD §6: max 5 rows).
func _run_end_text() -> String:
	var rows := PackedStringArray()
	var badge: String = run.run_badge()
	# Same count as her line (fix list R2-META-55): the night the gate fell, not "nights survived".
	var how: String = "All %d nights held" % RunState.NIGHTS if run.won else "The gate fell on night %d" % run.night
	rows.append("[center][b]%s  ·  Fights won %d%s[/b][/center]" % [how, run.fights_won, "  ·  ◆ " + badge if badge != "" else ""])
	rows.append("[center]%s[/center]" % points_row(run, RunFlow.last_points, RunFlow.last_free_units, RunFlow.profile))
	var io: Vector2i = run.gold_in_out()
	rows.append("[center]Gold in %d  ·  out %d[/center]" % [io.x, io.y])
	var p: UnitData = run.content.unit_by_id(run.partner)
	if p != null:
		var pts: int = run.bond_total(p.id)
		var next: int = (BondRules.stage(run.dcfg, p, pts) + 1) * run.dcfg.romance_heart
		rows.append("[center]%s: %s · %s%s[/center]" % [p.first_name(), BondRules.bar_text(run.dcfg, p, pts), BondRules.run_text(run.dcfg, run.bond_this_run(p.id)), "  ·  next heart at %d" % next if next <= run.dcfg.romance_bar else ""])
	var gains: Array[Array] = []
	for id: StringName in run.bond_run:
		gains.append([id, run.bond_run[id]])
	gains.sort_custom(func(x: Array, y: Array) -> bool: return int(x[1]) > int(y[1]))
	var top := PackedStringArray()
	for g: Array in gains.slice(0, 3):
		var u: UnitData = run.content.unit_by_id(g[0])
		if u != null:
			top.append("%s +%d%s" % [u.first_name(), int(g[1]), " (Full for this run)" if int(g[1]) >= run.dcfg.bond_cap_per_run else ""])
	if not top.is_empty():
		rows.append("[center]Top bond: %s[/center]" % ", ".join(top))
	return "\n".join(rows)


## The run-end screen's "More" (GDD §6): best win with the partner, relics, the Heart 3 backup counter,
## and the full gold log by night and day.
static func run_end_more_text(r: RunState, profile: Profile) -> String:
	var rows := PackedStringArray()
	var p: UnitData = r.content.unit_by_id(r.partner)
	var pname: String = p.first_name() if p != null else String(r.partner)
	var mode: String = "Assisted" if r.easy else ("Normal" if r.difficulty <= 0 else "Level %d" % r.difficulty)
	var best: String = "no win yet"
	if profile != null and profile.best_difficulty.has(r.partner):
		best = Gallery.best_text(profile.best_difficulty[r.partner]).trim_prefix("Best win: ")
	rows.append("This run: %s  ·  Best win with %s: %s" % [mode, pname, best])
	if r.starting_perk != null:
		rows.append("Starting perk: %s" % r.starting_perk.display_name)
	var names := PackedStringArray()
	for id: StringName in r.relics:
		var rd: RelicData = r.day_content.relic(id)
		names.append(rd.display_name if rd != null else String(id))
	rows.append("Relics: %s" % (", ".join(names) if not names.is_empty() else "none"))
	if r.backup_on:
		rows.append("Heart 3 backup (%s): %s" % [pname, "done, she told you anyway" if r.heart3_done.has(r.partner) else "%d/%d wins with her on the board" % [mini(r.backup_wins, RunState.BACKUP_WINS), RunState.BACKUP_WINS]])
	elif profile != null and p != null and profile.heart3_armed.has(p.id) and not profile.heart3_done.has(p.id):
		rows.append("Heart 3 backup (%s): next run with her as partner, win 4 fights with her on the board" % pname)
	var h5: String = heart5_text(r, p)
	if h5 != "":
		rows.append(h5)
	rows.append("")
	rows.append("[b]Gold[/b]")
	rows.append_array(gold_log_lines(r))
	return "\n".join(rows)


## Heart 5 progress for the partner (GDD §7), "" when it doesn't apply yet (before Heart 4, or done).
static func heart5_text(r: RunState, p: UnitData) -> String:
	if p == null or not BondRules.uses_hearts(r.dcfg, p) or r.heart5_done.has(p.id):
		return ""
	if r.bond_total(p.id) < 4 * r.dcfg.romance_heart or not r.heart3_done.has(p.id):
		return ""
	return "Heart 5 (%s): beat the night 4 boss with her on the board, or %d/%d boss wins with her, or %d/%d runs to night 4 as partner" % [
		p.first_name(), r.heart5_boss_wins.get(p.id, 0), RunState.HEART5_BOSS_WINS,
		r.heart5_partner_runs.get(p.id, 0), RunState.HEART5_PARTNER_RUNS]


## The gold log grouped by where it happened: "Night 1: fight +16, win +14, buy -30 (total +0)".
static func gold_log_lines(r: RunState) -> PackedStringArray:
	var order := PackedStringArray()
	var by_where: Dictionary[String, Dictionary] = {}
	var night_spent: int = 0
	var day_spent: int = 0
	var gin: int = 0
	for e: Array in r.gold_log:
		var where: String = str(e[2])
		var amount: int = int(e[1])
		if not by_where.has(where):
			by_where[where] = {}
			order.append(where)
		var d: Dictionary = by_where[where]
		d[str(e[0])] = int(d.get(str(e[0]), 0)) + amount
		if amount >= 0:
			gin += amount
		elif where.begins_with("day"):
			day_spent -= amount
		else:
			night_spent -= amount
	var out := PackedStringArray()
	out.append("Gold in %d  ·  Spent at night %d  ·  Spent in the day %d  ·  Left %d" % [gin, night_spent, day_spent, r.gold])
	for where: String in order:
		var parts := PackedStringArray()
		var total: int = 0
		for src: String in by_where[where]:
			var v: int = by_where[where][src]
			total += v
			parts.append("%s %s%d" % [src, "+" if v >= 0 else "−", absi(v)])
		out.append("%s: %s  (%s%d)" % [where.capitalize(), ", ".join(parts), "+" if total >= 0 else "−", absi(total)])
	return out


## The Unlock Points row: "+12 Unlock Points (you have 37) · Next: Walls 2, 80 points" (GDD §6).
static func points_row(_r: RunState, pts: int, _free_units: Array[StringName], profile: Profile) -> String:
	var t: String = "+%d Unlock Points" % pts
	if profile != null:
		t += " (you have %d)" % profile.unlock_points
		var next: Dictionary = MetaRules.next_buy(load("res://data/meta/meta_content.tres"), profile)
		if not next.is_empty():
			var need: int = int(next["price"]) - profile.unlock_points
			t += "  ·  %s" % ("Can buy: %s" % next["name"] if need <= 0 else "Next: %s, %d points" % [next["name"], next["price"]])
	return t


# ================================================================ messages and tips

## Messages and tips sit over the hub painting, above the Start Night panel, so they never cover a shop row.
func _place_msg() -> void:
	var sz: Vector2 = _msg_box.get_combined_minimum_size()
	_msg_box.position = Vector2(1030.0 - sz.x * 0.5, 660.0 - sz.y)


func _flash(text: String) -> void:
	if text == "":
		return
	_msg.text = text
	_msg_box.visible = true
	_msg_box.reset_size()
	_place_msg()
	_message_left = 2.5


func _change_assist(castle: int, enemy_pm: int, retry: int) -> void:
	run.set_assist(castle, enemy_pm, retry)
	RunFlow.save_day()
	_refresh()


## Her (or a normal unit's) Hang Out line, text only (GDD §7). Joins a tip shown on the same buy.
func _say_hang_out(u: UnitData, is_partner: bool) -> void:
	if u == null or not settings.shows_line("hang_out"):
		return
	var text: String = ""
	if is_partner and RunFlow.profile != null:
		var hearts: int = BondRules.stage(run.dcfg, u, day.bond_after_today(u))
		text = str(PartnerLines.pick(u.id, "hang_out", hearts, RunFlow.profile.lines_played).get("text", ""))
		RunFlow.save_profile()
	else:
		text = PartnerLines.pool_line(u, day.day + day.hang_outs_today().size())
	if text == "":
		return
	var line: String = "%s: “%s”" % [u.first_name(), text]
	if _msg_box.visible and _message_left > 0.0:
		_msg.text = line + "\n" + _msg.text
		_msg_box.reset_size()
		_place_msg()
		_message_left = maxf(_message_left, ReadingTime.seconds(_msg.text, 2.5, settings.line_time()))
	else:
		_flash(line)
		_message_left = ReadingTime.seconds(line, 2.5, settings.line_time())


## A one-line tip the first time a system shows (max 1 per screen open).
func _show_tip(id: String) -> void:
	if _tip_shown or RunFlow.profile == null or RunFlow.profile.tips_seen.has(id):
		return
	var t: String = WritingTable.tip(id)
	if t == "":
		return
	_tip_shown = true
	RunFlow.profile.tips_seen.append(id)
	if RunFlow.saving:
		RunFlow.profile.save(RunFlow.profile_path)
	_flash("Tip: " + KeyBindings.fill(t, _last_was_pad))
	_message_left = 5.0
