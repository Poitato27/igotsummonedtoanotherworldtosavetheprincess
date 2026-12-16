## M2a: one night, played by hand (GDD §3, §4, §11). Night card -> (prep -> fight -> result
## [-> Midnight Bonus]) x F -> night end. Controller first; keyboard and mouse do the same (GDD §4).
##
## Editor wiring: none. The scene is night_screen.tscn (root Node2D with this script and a BoardView
## child). The start menu (scenes/menus/start_menu.tscn) opens it with `pending_options` set, or with
## `continue_save` to load the run saved between fights.
class_name NightScreen
extends Node2D

enum Mode { NIGHT_CARD, PREP, FIGHT, RESULT, MIDNIGHT, NIGHT_END }

const REPEAT_DELAY: float = 0.35
const REPEAT_RATE: float = 0.11
const RESULT_SECONDS: float = 2.0
const TWICE_WINDOW: float = 0.5

## Set by the start menu before the scene changes.
static var pending_options: NightOptions
static var continue_save: bool = false
## Tests turn this off so they never touch the player's save.
static var saving: bool = true

@export var content: ContentSet = preload("res://data/run1_content.tres")

@onready var board: BoardView = $BoardView

var state: NightState
var prep: PrepBoard
var sim: CombatSim
var mode: Mode = Mode.NIGHT_CARD
var speed: int = 1
var settings: Settings

var _tick_acc: float = 0.0
var _result_left: float = 0.0
var _hold_action: StringName = &""
var _hold_time: float = 0.0
var _hold_fired: bool = false
var _twice_action: StringName = &""
var _twice_left: float = 0.0
var _r2_released_in_fight: bool = false
var _repeat_dir: int = -1
var _repeat_left: float = 0.0
var _stick_dir: int = -1
var _stick_left: float = 0.0
## View: 0 = unit card, 1 = traits and tonight's units, 2 = Shop chance.
var _panel: int = 0
var _show_card: bool = false
var _last_was_pad: bool = false
var _message_left: float = 0.0
var _prep_left: float = 0.0
var _start_ms: int = 0
var _midnight_icon: String = ""

# HUD
var _hud: CanvasLayer
var _top: Label
var _side: RichTextLabel
var _legend: Label
var _banner: Label
var _msg: Label
var _pause: MenuList
var _settings_menu: SettingsMenu


func _ready() -> void:
	settings = Settings.current()
	settings.apply_audio()
	speed = settings.fight_speed
	_build_hud()
	Input.joy_connection_changed.connect(_on_joy_changed)
	if continue_save:
		continue_save = false
		var save: Dictionary = SaveSystem.read(SaveSystem.RUN_PATH)
		var loaded: NightState = SaveSystem.restore(content, save) if not save.is_empty() else null
		if loaded != null:
			_use_state(loaded)
			if state.is_over():
				_enter_night_end()
			elif state.pending_fight:
				_flash("The game closed during this fight. It plays again from the start.")
				_start_fight()
			else:
				_enter_prep()
			return
		_flash("No saved night to continue (or it was made with other data).")
	var o: NightOptions = pending_options if pending_options != null else NightOptions.setup(0)
	pending_options = null
	_new_night(o)


# ================================================================ night flow

func _new_night(o: NightOptions) -> void:
	if o.run_seed == 1:
		o.run_seed = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	o.auto_place = settings.auto_place
	_use_state(NightState.new(content, o))
	mode = Mode.NIGHT_CARD
	_refresh_hud()


func _use_state(s: NightState) -> void:
	state = s
	_start_ms = Time.get_ticks_msec() - (int(state.input_log[-1]["t"]) if not state.input_log.is_empty() else 0)
	prep = PrepBoard.new(state)
	prep.changed.connect(_refresh_hud)
	board.prep = prep
	board.state = state
	board.sim = null
	board.in_fight = false
	sim = null


func _clock() -> void:
	state.clock_ms = Time.get_ticks_msec() - _start_ms


func _enter_prep() -> void:
	mode = Mode.PREP
	board.in_fight = false
	board.sim = null
	sim = null
	_prep_left = float(settings.prep_seconds(state.fight == 1))
	_clock()
	state.mark("prep_start")
	_save()
	_refresh_hud()


func _start_fight() -> void:
	prep.cancel()
	_clock()
	var s: FightSetup = state.ready_up()
	if s == null:
		_flash(state.last_message)
		return
	_save()   # a fight that is running when the game closes plays again from its seed
	sim = CombatSim.new(s)
	board.sim = sim
	board.reset_fight_view()
	board.in_fight = true
	mode = Mode.FIGHT
	_tick_acc = 0.0
	_r2_released_in_fight = not Input.is_action_pressed(InputActions.READY_SPEED)
	_refresh_hud()


func _end_fight() -> void:
	_clock()
	state.finish_fight(sim.result)
	_save()
	mode = Mode.RESULT
	_result_left = RESULT_SECONDS
	_refresh_hud()


func _after_result() -> void:
	board.in_fight = false
	sim = null
	board.sim = null
	if state.is_over():
		_enter_night_end()
	elif state.midnight != null:
		mode = Mode.MIDNIGHT
		_midnight_icon = String(state.midnight.id)
		_refresh_hud()
	else:
		_enter_prep()


func _enter_night_end() -> void:
	mode = Mode.NIGHT_END
	_write_playtest_log()
	SaveSystem.clear_run()
	_refresh_hud()


func _save() -> void:
	if not saving:
		return
	SaveSystem.write(SaveSystem.RUN_PATH, SaveSystem.make_save(content, state))


## The M2a pass check uses prep times: every finished night leaves a log in user://playtests/.
func _write_playtest_log() -> void:
	if not saving:
		return
	var d: Dictionary = SaveSystem.make_save(content, state)
	d["prep_seconds"] = Array(state.prep_seconds())
	d["castle_left"] = state.castle.castle_health
	d["gold_log"] = state.gold_log
	d["wins"] = state.results.filter(func(r: FightResult) -> bool: return r.won()).size()
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-")
	SaveSystem.write("%s/night_%s.json" % [SaveSystem.PLAYTEST_DIR, stamp], d)


# ================================================================ frame

func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_msg.text = ""
	if _paused():
		return
	if _twice_left > 0.0:
		_twice_left -= delta
		if _twice_left <= 0.0:
			# Press-twice mode: one Y press that got no second press within 0.5 s = lock.
			if _twice_action == InputActions.LOCK_SELL and mode == Mode.PREP:
				_clock()
				prep.toggle_lock()
			_twice_action = &""
	match mode:
		Mode.PREP:
			_process_prep(delta)
		Mode.FIGHT:
			_process_fight(delta)
		Mode.RESULT:
			if settings.result_auto:
				_result_left -= delta
				if _result_left <= 0.0:
					_after_result()
	var hold_s: float = float(settings.hold_ms) / 1000.0
	board.hold_progress = clampf(_hold_time / hold_s, 0.0, 1.0) if _hold_action != &"" and not _hold_fired and _hold_time > 0.12 else 0.0


func _paused() -> bool:
	return _pause.visible or _settings_menu.visible


func _process_prep(delta: float) -> void:
	if _prep_left > 0.0:
		var before: int = ceili(_prep_left)
		_prep_left = maxf(0.0, _prep_left - delta)
		if ceili(_prep_left) != before:
			_top.text = _top_text()
	if _hold_action != &"":
		if Input.is_action_pressed(_hold_action):
			_hold_time += delta
			if not _hold_fired and _hold_time >= float(settings.hold_ms) / 1000.0:
				_hold_fired = true
				if _hold_action == InputActions.LOCK_SELL:
					_clock()
					_report(prep.sell())
				elif _hold_action == InputActions.READY_SPEED:
					_hold_action = &""
					_start_fight()
					return
		else:
			# A short Y press = lock (fires on release).
			if not _hold_fired and _hold_action == InputActions.LOCK_SELL:
				_clock()
				_report(prep.toggle_lock())
			_hold_action = &""
	_process_cursor_repeat(delta)
	_process_stick(delta)


func _process_fight(delta: float) -> void:
	if not Input.is_action_pressed(InputActions.READY_SPEED):
		_r2_released_in_fight = true
	_tick_acc += delta * float(content.config.ticks_per_second * speed)
	while _tick_acc >= 1.0 and not sim.is_over():
		_tick_acc -= 1.0
		var from: int = sim.events.size()
		sim.step()
		board.take_events(from)
	_top.text = _top_text()
	if _panel == 1:
		_side.text = _traits_text()
	else:
		_side.text = _fight_side_text()
	if sim.is_over():
		_end_fight()


func _process_cursor_repeat(delta: float) -> void:
	var dir: int = _held_dpad_dir()
	if dir != _repeat_dir:
		_repeat_dir = dir
		_repeat_left = REPEAT_DELAY
		return
	if dir < 0:
		return
	_repeat_left -= delta
	if _repeat_left <= 0.0:
		_repeat_left = REPEAT_RATE
		prep.move_cursor(dir)


func _held_dpad_dir() -> int:
	if Input.is_action_pressed(InputActions.CURSOR_RIGHT):
		return Hex.Dir.E
	if Input.is_action_pressed(InputActions.CURSOR_LEFT):
		return Hex.Dir.W
	if Input.is_action_pressed(InputActions.CURSOR_UP):
		return Hex.Dir.NE
	if Input.is_action_pressed(InputActions.CURSOR_DOWN):
		return Hex.Dir.SE
	return -1


## Left stick snaps to the 6 hex directions.
func _process_stick(delta: float) -> void:
	var v: Vector2 = Input.get_vector(InputActions.STICK_LEFT, InputActions.STICK_RIGHT, InputActions.STICK_UP, InputActions.STICK_DOWN)
	if v.length() < 0.5:
		_stick_dir = -1
		return
	var k: int = posmod(roundi(v.angle() / (PI / 3.0)), 6)
	var dir: int = [Hex.Dir.E, Hex.Dir.SE, Hex.Dir.SW, Hex.Dir.W, Hex.Dir.NW, Hex.Dir.NE][k]
	if dir != _stick_dir:
		_stick_dir = dir
		_stick_left = REPEAT_DELAY
		prep.move_cursor(dir)
		return
	_stick_left -= delta
	if _stick_left <= 0.0:
		_stick_left = REPEAT_RATE
		prep.move_cursor(dir)


# ================================================================ auto-pause (GDD §10)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if settings != null and settings.mute_unfocused:
			AudioServer.set_bus_mute(0, true)
		_auto_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if settings != null:
			AudioServer.set_bus_mute(0, settings.volume.get("Master", 80) == 0)


func _on_joy_changed(_device: int, connected: bool) -> void:
	if not connected:
		_auto_pause()


func _auto_pause() -> void:
	if settings == null or not settings.auto_pause or _pause == null or _paused():
		return
	if mode == Mode.PREP or mode == Mode.FIGHT:
		_open_pause()


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_last_was_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_last_was_pad = false
	if _paused():
		return
	if event.is_action_pressed(InputActions.PAUSE):
		_open_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.VIEW_INFO):
		_panel = (_panel + 1) % 3 if mode == Mode.PREP else (1 if _panel == 0 else 0)
		_refresh_hud()
		return
	if event.is_action_pressed(InputActions.UNIT_CARD):
		_show_card = not _show_card
		_refresh_hud()
		return
	if event.is_action_pressed(InputActions.SHOP_CHANCE) and mode == Mode.PREP:
		_panel = 0 if _panel == 2 else 2
		_refresh_hud()
		return
	match mode:
		Mode.NIGHT_CARD:
			if event.is_action_pressed(InputActions.CONFIRM):
				_enter_prep()
		Mode.PREP:
			_prep_input(event)
		Mode.FIGHT:
			if event.is_action_pressed(InputActions.READY_SPEED) and _r2_released_in_fight:
				speed = 2 if speed == 1 else 1
				_refresh_hud()
		Mode.RESULT:
			if event.is_action_pressed(InputActions.CONFIRM):
				_after_result()
		Mode.MIDNIGHT:
			if event.is_action_pressed(InputActions.CONFIRM):
				_enter_prep()
		Mode.NIGHT_END:
			if event.is_action_pressed(InputActions.CONFIRM):
				var o: NightOptions = NightOptions.from_dict(state.start_options)
				o.run_seed = 1
				_new_night(o)
			elif event.is_action_pressed(InputActions.CANCEL):
				get_tree().change_scene_to_file("res://scenes/menus/start_menu.tscn")


func _prep_input(event: InputEvent) -> void:
	_clock()
	if event is InputEventMouseMotion:
		var p: Vector2 = board.get_local_mouse_position()
		var h: int = board.hex_at(p)
		if h != Hex.INVALID and PrepBoard.is_player_hex(h):
			if prep.zone != PrepBoard.Zone.BOARD or prep.hex_cursor != h:
				prep.point_at_hex(h)
		elif board.bench_at(p) >= 0:
			if prep.zone != PrepBoard.Zone.BENCH or prep.bench_cursor != board.bench_at(p):
				prep.point_at_bench(board.bench_at(p))
		elif board.shop_at(p) >= 0:
			if prep.zone != PrepBoard.Zone.SHOP or prep.shop_cursor != board.shop_at(p):
				prep.point_at_shop(board.shop_at(p))
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_report(prep.confirm())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			prep.cancel()
		return
	if event.is_action_pressed(InputActions.CONFIRM):
		_report(prep.confirm())
	elif event.is_action_pressed(InputActions.CANCEL):
		prep.cancel()
	elif event.is_action_pressed(InputActions.ZONE_NEXT):
		prep.cycle_zone(true)
	elif event.is_action_pressed(InputActions.ZONE_PREV):
		prep.cycle_zone(false)
	elif event.is_action_pressed(InputActions.REROLL):
		_report(prep.reroll())
	elif event.is_action_pressed(InputActions.LEVEL_UP):
		_report(prep.level_up())
	elif event.is_action_pressed(InputActions.LOCK_SELL) or event.is_action_pressed(InputActions.READY_SPEED):
		var act: StringName = InputActions.LOCK_SELL if event.is_action_pressed(InputActions.LOCK_SELL) else InputActions.READY_SPEED
		if settings.press_twice:
			_press_twice(act)
		else:
			_hold_action = act
			_hold_time = 0.0
			_hold_fired = false
	else:
		for pair: Array in [[InputActions.CURSOR_RIGHT, Hex.Dir.E], [InputActions.CURSOR_LEFT, Hex.Dir.W], [InputActions.CURSOR_UP, Hex.Dir.NE], [InputActions.CURSOR_DOWN, Hex.Dir.SE]]:
			if event.is_action_pressed(pair[0]):
				prep.move_cursor(pair[1])
				_repeat_dir = pair[1]
				_repeat_left = REPEAT_DELAY


## Press-twice mode (GDD §10): sell = Y twice within 0.5 s (the first press asks "Sell for Xg?");
## lock waits 0.5 s to see if a second press comes; Ready = R2 twice.
func _press_twice(act: StringName) -> void:
	if _twice_action == act and _twice_left > 0.0:
		_twice_action = &""
		_twice_left = 0.0
		if act == InputActions.LOCK_SELL:
			_report(prep.sell())
		else:
			_start_fight()
		return
	_twice_action = act
	_twice_left = TWICE_WINDOW
	if act == InputActions.LOCK_SELL and (prep.held != null or prep.unit_under_cursor() != null) and prep.zone != PrepBoard.Zone.SHOP:
		_flash("Sell for %dg? Press Y again." % prep.sell_price())
	elif act == InputActions.READY_SPEED:
		_flash("Press R2 again to fight.")


func _report(ok: bool) -> void:
	if not ok and prep.last_message != "":
		_flash(prep.last_message)


func _flash(text: String) -> void:
	_msg.text = text
	_message_left = 2.5


# ================================================================ pause menu

func _open_pause() -> void:
	_pause.row = 0
	_pause.visible = true
	_pause.redraw()


func _build_pause() -> void:
	_pause = MenuList.new()
	_pause.title = "PAUSED"
	_pause.footer = "B or Start: back to the game"
	_pause.add_button("Resume", func() -> void: _pause.visible = false)
	_pause.add_button("Settings", func() -> void: _pause.visible = false; _settings_menu.visible = true; _settings_menu.redraw())
	_pause.add_button("Restart this night (same seed)", func() -> void:
		_pause.visible = false
		var o: NightOptions = NightOptions.from_dict(state.start_options)
		_new_night(o))
	_pause.add_button("Quit to menu (night is saved)", func() -> void: get_tree().change_scene_to_file("res://scenes/menus/start_menu.tscn"))
	_pause.add_button("Quit game", func() -> void: get_tree().quit())
	_hud.add_child(_pause)
	_pause.visible = false
	_settings_menu = SettingsMenu.new()
	_hud.add_child(_settings_menu)
	_settings_menu.visible = false
	_settings_menu.closed.connect(func() -> void: _open_pause())
	_settings_menu.changed_look.connect(_apply_look)


# ================================================================ HUD

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_top = _make_label(Vector2(16, 6), Vector2(1248, 44))
	_side = RichTextLabel.new()
	_side.bbcode_enabled = true
	_side.scroll_active = true
	_side.position = Vector2(800, 56)
	_side.size = Vector2(464, 560)
	_hud.add_child(_side)
	_legend = _make_label(Vector2(800, 690), Vector2(464, 100))
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner = _make_label(Vector2(40, 250), Vector2(700, 200))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.82)
	bg.set_content_margin_all(14)
	_banner.add_theme_stylebox_override("normal", bg)
	_msg = _make_label(Vector2(40, 560), Vector2(720, 40))
	_msg.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_pause()
	_apply_look()


func _make_label(pos: Vector2, size: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.clip_text = false
	_hud.add_child(l)
	return l


## UI scale and text size (GDD §10): HUD text = base x UI scale x text size (max 175%).
func _apply_look() -> void:
	_top.add_theme_font_size_override("font_size", settings.ui_px(18))
	_side.add_theme_font_size_override("normal_font_size", settings.text_px(16))
	_side.add_theme_font_size_override("bold_font_size", settings.text_px(18))
	_legend.add_theme_font_size_override("font_size", settings.text_px(16))
	_banner.add_theme_font_size_override("font_size", settings.ui_px(28))
	_msg.add_theme_font_size_override("font_size", settings.text_px(16))
	board.label_px = settings.ui_px(16)
	board.good_pick_glow = settings.good_pick_glow
	_legend.visible = settings.button_legend
	_refresh_hud()


func _btn(pad: String, key: String) -> String:
	return pad if _last_was_pad else key


func _top_text() -> String:
	if state.is_over():
		return "Night %d over · Castle %d · Gold %d" % [state.night, state.castle.castle_health, state.gold]
	var t: String = "Night %d · Fight %d/%d%s · Castle %d · Gold %d · Level %d (%d/%d)" % [
		state.night, mini(state.fight, state.fights), state.fights, " BIG FIGHT" if state.is_big_fight() else "",
		state.castle.castle_health, state.gold, state.level(), state.board.size(), state.board_limit()]
	if mode == Mode.FIGHT and sim != null:
		t += " · %ds · x%d" % [floori(float(sim.tick) / float(content.config.ticks_per_second)), speed]
		if sim.tick >= content.config.overtime_tick:
			t += " · +50% damage"
	elif mode == Mode.PREP and settings.prep_timer > 0:
		t += " · Prep %ds" % ceili(_prep_left) if _prep_left > 0.0 else " · Ready when you are"
	if _midnight_icon != "" and mode == Mode.PREP:
		t += " · ☾"
	return t


func _refresh_hud() -> void:
	if _top == null or state == null:
		return
	_top.text = _top_text()
	_banner.text = ""
	_banner.visible = mode in [Mode.NIGHT_CARD, Mode.RESULT, Mode.MIDNIGHT, Mode.NIGHT_END]
	match mode:
		Mode.NIGHT_CARD:
			_banner.text = _night_card_text()
			_side.text = _tonight_text()
			_legend.text = "%s Start the night   ·   %s Menu" % [_btn("A", "Space"), _btn("Start", "Esc")]
		Mode.PREP:
			_side.text = _prep_side_text()
			_legend.text = _legend_text()
		Mode.FIGHT:
			_side.text = _traits_text() if _panel == 1 else _fight_side_text()
			_legend.text = "%s x2 speed   ·   %s Traits   ·   %s Pause" % [_btn("R2", "C"), _btn("View", "V"), _btn("Start", "Esc")]
		Mode.RESULT:
			var r: FightResult = state.last_result
			var txt: String = "WIN" if r.won() else ("LOST: time ran out" if r.outcome == FightResult.Outcome.LOSS_TIME else "LOST")
			if not r.won():
				txt += "\nCastle −%d" % state.last_castle_damage
			txt += "\n+%d gold" % state.last_gold_gain
			_banner.text = txt
			_legend.text = "%s Continue" % _btn("A", "Space")
		Mode.MIDNIGHT:
			_banner.text = "MIDNIGHT BONUS\n\n%s" % state.midnight_text
			_legend.text = "%s Keep it" % _btn("A", "Space")
		Mode.NIGHT_END:
			_banner.text = _night_end_banner()
			_side.text = _night_end_text()
			_legend.text = "%s Play this night again (new seed)   ·   %s Menu" % [_btn("A", "Space"), _btn("B", "Backspace")]


func _night_card_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["NIGHT %d" % state.night, ""])
	if state.night_effect != null:
		lines.append("%s: %s" % [state.night_effect.display_name, state.night_effect.buff_text])
		if state.opts.run_number >= 3:
			lines.append(state.night_effect.nerf_text)
	lines.append("Enemies: %s. %s" % [state.enemy_type.display_name, state.enemy_type.rule_text])
	if state.partner != null:
		lines.append("Your partner: %s ♥" % state.partner.display_name)
	lines.append("Level %d · %d gold · %d fights" % [state.level(), state.gold, state.fights])
	return "\n".join(lines)


func _tonight_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["[b]Tonight's units[/b] (the shop only sells these)"])
	for c: int in range(1, 6):
		var names: PackedStringArray = PackedStringArray()
		for u: UnitData in state.tonight:
			if u.cost == c:
				names.append(u.first_name())
		if not names.is_empty():
			lines.append("%dg: %s" % [c, ", ".join(names)])
	if state.night_effect != null:
		lines.append("")
		lines.append("[color=#9fe09f]▲ %s[/color]" % state.night_effect.buff_text)
	lines.append("")
	lines.append(state.enemy_type.style)
	return "\n".join(lines)


func _prep_side_text() -> String:
	var head: String = "Units %d/%d   ·   [color=#ff9a7a]Lose = −%d castle health[/color]" % [state.board.size(), state.board_limit(), state.stake()]
	if state.can_level_up():
		head += "\n%s: Level Up · %dg" % [_btn("L2", "Z"), state.cfg.level_up_price]
	var body: String = ""
	match _panel:
		1:
			body = _traits_text() + "\n\n" + _tonight_text()
		2:
			body = _shop_chance_text()
		_:
			var u: OwnedUnit = prep.held if prep.held != null else prep.unit_under_cursor()
			if u == null:
				body = "[b]Next wave[/b]: %d enemies (%s)\n%s" % [state.wave().size(), state.enemy_type.display_name, state.enemy_type.rule_text]
				if state.is_big_fight():
					body += "\n[color=#ffcc66]Big fight: an elite (!) leads it. Lose = 2 x night + enemies left.[/color]"
			else:
				body = _unit_text(u)
	return head + "\n\n" + body


func _unit_text(u: OwnedUnit) -> String:
	var d: UnitData = u.data
	var s := FightSetup.new()
	s.config = content.config
	var p := UnitPlacement.new(d, u.star, Hex.index(Vector2i(0, 4)))
	if u.is_partner:
		p.stat_cost = content.config.partner_stat_cost
	s.player = [p]
	var cu: CombatUnit = CombatSim.new(s).units[0]
	var traits: PackedStringArray = PackedStringArray()
	for t: TraitData in d.traits():
		traits.append(t.display_name)
	var name: String = "[b]%s[/b]  %s%s" % [d.display_name, "★".repeat(u.star), "  ♥ partner" if u.is_partner else ("  ♥" if d.is_romance() else "")]
	var txt: String = "%s\n%s\nCost %d · %s\nHealth %d · Attack %d · Armor %d\nAttack speed %.2f · Range %d · Mana %d/%d" % [
		name, d.title, d.cost, ", ".join(traits), cu.max_hp, cu.attack, cu.armor,
		float(cu.attack_speed) / 1000.0, cu.attack_range, cu.mana, cu.max_mana]
	if d.ability != null:
		txt += "\n\n[b]%s[/b]: %s" % [d.ability.display_name, d.ability.text]
	if prep.zone != PrepBoard.Zone.SHOP and not u.is_partner and u.paid > 0:
		txt += "\n\nSells for %dg" % u.paid
	if u.is_partner:
		txt += "\n\nShe stays every night. Always 3-cost stats."
	if _show_card:
		for t: TraitData in d.traits():
			txt += "\n\n%s: %s" % [t.display_name, t.text]
	return txt


func _traits_text() -> String:
	var counts: Dictionary[StringName, int] = {}
	if mode == Mode.FIGHT and sim != null:
		counts = sim.trait_counts
	else:
		counts = state.trait_counts()
	var lines: PackedStringArray = PackedStringArray(["[b]Traits[/b] (each different unit counts once)"])
	var shown: Array[TraitData] = []
	for t: TraitData in content.traits:
		if TonightsUnits.active_traits(content.units).has(t.id):
			shown.append(t)
	# Active traits first, then the closest to their next bonus (max 6 rows, GDD §4).
	shown.sort_custom(func(a: TraitData, b: TraitData) -> bool:
		var ta: int = a.tier_for(counts.get(a.id, 0))
		var tb: int = b.tier_for(counts.get(b.id, 0))
		if (ta >= 0) != (tb >= 0):
			return ta >= 0
		return counts.get(a.id, 0) > counts.get(b.id, 0))
	for t: TraitData in shown.slice(0, 6):
		var n: int = counts.get(t.id, 0)
		var on: bool = t.tier_for(n) >= 0
		var steps: PackedStringArray = PackedStringArray()
		for k: int in t.tiers:
			steps.append(("[b]%d[/b]" % k) if n >= k else str(k))
		var mark: String = ""
		if state.night_effect != null and state.night_effect.buff_trait == t.id:
			mark = " [color=#9fe09f]▲[/color]"
		if state.buffs.has_trait_bonus(t.id):
			mark += " [color=#9fe09f]+1[/color]"
		lines.append("%s %s  %d  (%s)%s" % ["●" if on else "○", t.display_name, n, " / ".join(steps), mark])
		lines.append("   [color=#bbbbbb]%s[/color]" % t.text)
	return "\n".join(lines)


func _shop_chance_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["[b]Shop chance[/b] (cost 1 / 2 / 3 / 4 / 5)"])
	for lv: int in [state.level(), mini(state.level() + 1, state.cfg.max_level)]:
		var w: PackedInt32Array = state.odds(lv)
		var parts: PackedStringArray = PackedStringArray()
		for c: int in 5:
			parts.append("%d%%" % roundi(float(w[c]) / 1000.0))
		lines.append("Level %d: %s" % [lv, " / ".join(parts)])
		if lv == state.cfg.max_level:
			break
	lines.append("")
	lines.append("[b]Copies left[/b] of your units")
	var seen: Dictionary[StringName, bool] = {}
	for h: int in state.board:
		var d: UnitData = state.board[h].data
		if not seen.has(d.id) and state.copies_left.has(d.id):
			seen[d.id] = true
			lines.append("%s: %d" % [d.display_name, state.copies_left[d.id]])
	return "\n".join(lines)


func _legend_text() -> String:
	var a: String = _btn("A", "Space")
	var hold: String = "Twice" if settings.press_twice else "Hold"
	var ready: String = "%s %s Ready" % [hold, _btn("R2", "C")]
	match prep.zone:
		PrepBoard.Zone.SHOP:
			if prep.held != null:
				return "%s %s Sell (%dg)   ·   %s Put back   ·   %s" % [hold, _btn("Y", "F"), prep.sell_price(), _btn("B", "Backspace"), ready]
			return "%s Buy   ·   %s Reroll   ·   %s Lock   ·   %s" % [a, _btn("X", "R"), _btn("Y", "F"), ready]
		_:
			if prep.held != null:
				return "%s Place   ·   %s Put back   ·   %s %s Sell (%dg)   ·   %s" % [a, _btn("B", "Backspace"), hold, _btn("Y", "F"), prep.sell_price(), ready]
			return "%s Pick up   ·   %s %s Sell   ·   %s Reroll   ·   %s" % [a, hold, _btn("Y", "F"), _btn("X", "R"), ready]


func _fight_side_text() -> String:
	var mine: int = 0
	var threat: int = 0
	for u: CombatUnit in sim.units:
		if u.alive:
			if u.side == CombatUnit.Team.PLAYER:
				mine += 1
			else:
				threat += u.threat
	return "Your units: %d\nEnemies left: %d\nLose = −%d castle health if this ends now" % [mine, sim.units.filter(func(u: CombatUnit) -> bool: return u.alive and u.side == CombatUnit.Team.ENEMY).size(), CastleState.loss_damage(state.night, threat, state.is_big_fight())]


func _night_end_banner() -> String:
	if state.castle.is_fallen():
		return "THE CASTLE FELL"
	return "NIGHT %d SURVIVED\n\nBench sold: +%dg" % [state.night, state.bench_sold]


func _night_end_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["[b]The night[/b]"])
	for i: int in state.results.size():
		var r: FightResult = state.results[i]
		lines.append("Fight %d: %s in %ds" % [i + 1, "win" if r.won() else "lost", floori(r.seconds(content.config.ticks_per_second))])
	var preps: PackedInt32Array = state.prep_seconds()
	lines.append("")
	lines.append("Castle health left: %d" % state.castle.castle_health)
	lines.append("Gold now: %d" % state.gold)
	if not preps.is_empty():
		var s: PackedStringArray = PackedStringArray()
		for p: int in preps:
			s.append(str(p))
		lines.append("Prep times (s): %s" % ", ".join(s))
	lines.append("")
	lines.append("[color=#bbbbbb]Saved to the playtest log.[/color]")
	return "\n".join(lines)
