## M2a: one night, played by hand (GDD §3, §4, §11). Night card -> (prep -> fight -> result
## [-> Midnight Bonus]) x F -> night end. Controller first; keyboard and mouse do the same (GDD §4).
##
## Playable build: the board is 3D (Board3D, unit models from docs/pipelines/unit-models.md) and the HUD
## is the themed UI (UiTheme, ShopBar, BoardOverlay). Tutorial mode runs the guided first night.
##
## Editor wiring: none. The scene is night_screen.tscn (root Node with this script and a Board3D
## child). The start menu (scenes/menus/start_menu.tscn) opens it with `pending_options` set, or with
## `continue_save` to load the run saved between fights.
class_name NightScreen
extends Node

enum Mode { NIGHT_CARD, PREP, FIGHT, RESULT, MIDNIGHT, NIGHT_END }

const RESULT_SECONDS: float = 2.0
const LOSS_SECONDS: float = 3.5
const TWICE_WINDOW: float = 0.5

## Set by the start menu before the scene changes.
static var pending_options: NightOptions
static var continue_save: bool = false
## A night already rebuilt by a run load (RunFlow.continue_run).
static var pending_state: NightState
## Tests turn this off so they never touch the player's save.
static var saving: bool = true

@export var content: ContentSet = preload("res://data/run1_content.tres")

@onready var board: Board3D = $Board3D

## Her end-of-night line, picked once when the night ends.
var _her_end_line: String = ""
## This fight's why line (WhyLine.line), picked once at the result.
var _why: Dictionary = {}
## Run 1, night 1: the story intro shows before the night card.
var _intro: bool = false
## Runs 2-4, night 1: the "New this run" rows (writing/new_this_run.csv), shown before the night card.
var _new_rows: PackedStringArray = PackedStringArray()
var _leader_spoken: String = ""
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
## The prep or Midnight Bonus screen that already showed a tip ("fight:mode").
var _tip_key: String = ""
var _prep_left: float = 0.0
var _start_ms: int = 0
var _midnight_icon: String = ""

# HUD
var _hud: CanvasLayer
var _ui: Control
var _overlay: BoardOverlay
var _shop: ShopBar
var _portraits: PortraitCache
var _castle_bar: ProgressBar
var _castle_shield: Control
## Bounty pennant (run 4+, prep of the big fight of nights 1-3), under the castle shield.
var _bounty: Control
var _stage_title: Label
var _stage_pips: Control
var _stage_info: Label
var _traits_box: PanelContainer
var _traits_ctrl: Control
## Trait panel (fix list R3-TRAIT-2): point at a trait row to see what each step does.
var _trait_tip: PanelContainer
var _trait_tip_text: RichTextLabel
var _trait_rows: Array[Array] = []   # [TraitData, top y, height] as drawn
var _info_box: PanelContainer
var _side: RichTextLabel
var _legend: Label
var _banner_box: PanelContainer
var _banner_title: Label
var _banner_body: RichTextLabel
var _banner_hint: Label
var _msg_box: PanelContainer
var _msg: Label
var _tutor_box: PanelContainer
var _tutor_head: Label
var _tutor_text: RichTextLabel
var _tutor_hint: Label
## The guided tutorial night (null in a normal night).
var tutorial: Tutorial
var _pause: MenuList
var _settings_menu: SettingsMenu
var _tips_menu: TipsMenu


func _ready() -> void:
	settings = Settings.current()
	settings.apply_audio()
	speed = settings.fight_speed
	_build_hud()
	add_child(NightSounds.new(self))
	Input.joy_connection_changed.connect(_on_joy_changed)
	if pending_state != null:
		_use_state(pending_state)
		pending_state = null
		if state.pending_fight:
			_flash("The game closed during this fight. It plays again from the start.")
			_start_fight()
		else:
			_enter_prep()
		return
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
	if o.run_seed == 1 and not RunFlow.active():
		o.run_seed = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	if not o.tutorial:
		o.auto_place = settings.auto_place
	_use_state(NightState.new(content, o))
	tutorial = Tutorial.new() if o.tutorial else null
	if tutorial != null:
		tutorial.begin(state)
	mode = Mode.NIGHT_CARD
	# The story intro (writing/story.csv) opens the very first night of run 1.
	_intro = false
	_new_rows.clear()
	if RunFlow.active() and RunFlow.run != null and state.night == 1 and state.input_log.is_empty():
		_intro = RunFlow.run.run_number == 1 and PartnerLines.story("intro_1") != ""
		# "New this run" card (GDD §6, D45): runs 2-4, max 2 new things.
		for row: Dictionary in WritingTable.rows("new_this_run.csv"):
			if int(row.get("run", 0)) == RunFlow.run.run_number and not RunFlow.run.veteran_start:
				_new_rows.append("[b]%s[/b]: %s" % [row.get("thing", ""), row.get("text", "")])
	_refresh_hud()


func _use_state(s: NightState) -> void:
	state = s
	_start_ms = Time.get_ticks_msec() - (int(state.input_log[-1]["t"]) if not state.input_log.is_empty() else 0)
	prep = PrepBoard.new(state)
	prep.changed.connect(func() -> void:
		_tutor_check()
		# Prep autosave (GDD §3): the run saves after every prep action that changed something.
		if mode == Mode.PREP and state.input_log.size() != _saved_actions:
			_saved_actions = state.input_log.size()
			_save()
		_refresh_hud())
	if board.in_fight:
		board.end_fight()
	board.prep = prep
	board.state = state
	board.set_night(state.night, state.night_effect.id if state.night_effect != null else &"")
	_shop.state = state
	_shop.prep = prep
	sim = null


var _saved_actions: int = -1


func _clock() -> void:
	state.clock_ms = Time.get_ticks_msec() - _start_ms


func _enter_prep() -> void:
	mode = Mode.PREP
	if board.in_fight:
		board.end_fight()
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
	_tutor_check(true)
	sim = CombatSim.new(s)
	board.start_fight(sim)
	_meet_boss()
	_cut_in_done = false
	mode = Mode.FIGHT
	_tick_acc = 0.0
	_r2_released_in_fight = not Input.is_action_pressed(InputActions.READY_SPEED)
	_refresh_hud()


func _end_fight() -> void:
	_clock()
	state.finish_fight(sim.result)
	if RunFlow.active() and sim.result.won():
		var n: int = state.results.size()
		var now: Dictionary = RunFlow.run.night_bond(state, n)
		var before: Dictionary = RunFlow.run.night_bond(state, n - 1)
		var gains: Dictionary = {}
		for id: Variant in now:
			if int(now[id]) > int(before.get(id, 0)):
				gains[id] = int(now[id]) - int(before.get(id, 0))
		board.add_bond_marks(gains)
	_save()
	_why = WhyLine.line(state, advice_on())
	mode = Mode.RESULT
	_refresh_hud()
	# A win shows 2 s, a loss 3.5 s, each at least the reading time of its text (GDD §4, §10).
	var base: float = (RESULT_SECONDS if sim.result.won() else LOSS_SECONDS) * (2.0 if settings.result_longer and sim.result.won() else (6.0 / LOSS_SECONDS if settings.result_longer else 1.0))
	_result_left = ReadingTime.seconds(_banner_body_text(), base, settings.line_time())


func _after_result() -> void:
	board.end_fight()
	sim = null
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
	_her_end_line = _pick_end_line()
	if RunFlow.active():
		RunFlow.night_over(state)
	else:
		SaveSystem.clear_run()
	_refresh_hud()


## Her end-of-night line (text, GDD §7); the first night end of a run shows the hook line instead.
func _pick_end_line() -> String:
	if state.partner == null or state.castle.is_fallen() or not settings.shows_line("night_end"):
		return ""
	if state.night == 1:
		return PartnerLines.HOOK
	if not RunFlow.active() or RunFlow.run == null or RunFlow.profile == null:
		return ""
	var hearts: int = BondRules.stage(RunFlow.run.dcfg, state.partner, RunFlow.run.bond_total(state.partner.id))
	var t: String = str(PartnerLines.pick(state.partner.id, "night_end", hearts, RunFlow.profile.lines_played).get("text", ""))
	return "%s: “%s”" % [state.partner.first_name(), t] if t != "" else ""


## Her advice is on for runs 1-5 (GDD §7); Settings can turn it on or off for every run.
func advice_on() -> bool:
	var mode_s: int = settings.advice if settings != null else 0
	if mode_s == 1:
		return true
	if mode_s == 2:
		return false
	return state.opts.run_number <= 5


## Her "we lost a fight" line, on the first lost fight of the night (text).
func _fight_lost_line() -> String:
	if not settings.shows_line("fight_lost") or state.partner == null or state.last_result == null or state.last_result.won():
		return ""
	var lost: int = 0
	for r: FightResult in state.results:
		if not r.won():
			lost += 1
	if lost != 1:
		return ""
	var t: String = str(WritingTable.find(PartnerLines.TEXT, "key", "%s_fight_lost" % state.partner.id).get("text", ""))
	return "%s: “%s”" % [state.partner.first_name(), t] if t != "" else ""


func _save() -> void:
	if not saving or tutorial != null:
		return
	if RunFlow.active():
		RunFlow.save_night(state)
		return
	SaveSystem.write(SaveSystem.RUN_PATH, SaveSystem.make_save(content, state))


## The M2a pass check uses prep times: every finished night leaves a log in user://playtests/.
func _write_playtest_log() -> void:
	if not saving or tutorial != null:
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
	UiTheme.center_ui(_ui)
	_layout_left()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_msg_box.visible = false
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
	_overlay.hold_progress = clampf(_hold_time / hold_s, 0.0, 1.0) if _hold_action != &"" and not _hold_fired and _hold_time > 0.12 else 0.0


func _paused() -> bool:
	return _pause.visible or _settings_menu.visible or (_tips_menu != null and _tips_menu.visible)


func _process_prep(delta: float) -> void:
	if _prep_left > 0.0:
		var before: int = ceili(_prep_left)
		_prep_left = maxf(0.0, _prep_left - delta)
		if ceili(_prep_left) != before:
			_update_stage()
	if _hold_action != &"":
		if Input.is_action_pressed(_hold_action):
			_hold_time += delta
			if not _hold_fired and _hold_time >= float(settings.hold_ms) / 1000.0:
				_hold_fired = true
				if _hold_action == InputActions.LOCK_SELL:
					_sell()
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
		_skip_hold = 0.0
	elif _r2_released_in_fight and can_skip():
		_skip_hold += delta
		if _skip_hold >= InputActions.HOLD_SECONDS:
			_skip_to_result()
			return
	_tick_acc += delta * float(content.config.ticks_per_second) * (0.5 if speed == 0 else float(speed))
	while _tick_acc >= 1.0 and not sim.is_over():
		_tick_acc -= 1.0
		var from: int = sim.events.size()
		sim.step()
		board.take_events(from, maxi(1, speed))
		_check_cut_in(from)
	_update_stage()
	_traits_ctrl.queue_redraw()
	_side.text = _fight_side_text()
	if sim.is_over():
		_end_fight()


## Skip to result (GDD §4, from run 2): hold R2 in a fight and the sim finishes at once (same seed, same
## result). Off on boss fights unless Assist is on (a stand-in for "a boss you meet for the first time").
var _skip_hold: float = 0.0


func can_skip() -> bool:
	if not RunFlow.active() or RunFlow.run == null or state.opts.run_number < 2:
		return false
	return not (state.is_boss_fight() and _boss_first) or RunFlow.run.assisted()


## A boss you meet for the first time: "Watch this one", no skip (GDD §4). Kept on the profile.
var _boss_first: bool = false


func _meet_boss() -> void:
	_boss_first = false
	if not state.is_boss_fight() or state.boss == null or RunFlow.profile == null:
		return
	var id: String = String(state.boss.id)
	_boss_first = not RunFlow.profile.bosses_met.has(id)
	if _boss_first:
		RunFlow.profile.bosses_met.append(id)
		RunFlow.save_profile()


func _skip_to_result() -> void:
	_skip_hold = 0.0
	while not sim.is_over():
		sim.step()
	board.start_fight(sim)
	_end_fight()


## Her cut-in (GDD §7, presentation only): her first cast each fight shows her face for 0.5 s (0.3 s at ×2).
## Fierce face only until G4 (a crop of her card art until her talk puppet exists).
var _cut_in: TextureRect
var _cut_in_done: bool = false


func _check_cut_in(from: int) -> void:
	if _cut_in_done or state.partner == null or settings.reduced_motion:
		return
	var ev: PackedInt32Array = sim.events
	var i: int = from
	while i + 4 < ev.size():
		if ev[i + 1] == CombatSim.Ev.CAST and sim.units[ev[i + 2]].is_partner:
			_cut_in_done = true
			_show_cut_in()
			return
		i += 5


func _show_cut_in() -> void:
	var art: Texture2D = ShopBar.card_art(state.partner)
	if art == null:
		return
	if _cut_in == null:
		_cut_in = TextureRect.new()
		_cut_in.name = "CutIn"
		_cut_in.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_cut_in.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_cut_in.position = Vector2(0, 250)
		_cut_in.size = Vector2(420, 150)
		_cut_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(_cut_in)
	_cut_in.texture = art
	_cut_in.visible = true
	_cut_in.modulate.a = 1.0
	var t: float = 0.5 if speed <= 1 else 0.3
	var tw := create_tween()
	_cut_in.position.x = -420
	tw.tween_property(_cut_in, "position:x", 0.0, t * 0.25)
	tw.tween_interval(t * 0.5)
	tw.tween_property(_cut_in, "modulate:a", 0.0, t * 0.25)
	tw.tween_callback(func() -> void: _cut_in.visible = false)


func _process_cursor_repeat(delta: float) -> void:
	var dir: int = _held_dpad_dir()
	if dir != _repeat_dir:
		_repeat_dir = dir
		_repeat_left = settings.repeat_times().x
		return
	if dir < 0:
		return
	_repeat_left -= delta
	if _repeat_left <= 0.0:
		_repeat_left = settings.repeat_times().y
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
		_stick_left = settings.repeat_times().x
		prep.move_cursor(dir)
		return
	_stick_left -= delta
	if _stick_left <= 0.0:
		_stick_left = settings.repeat_times().y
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
	KeyBindings.note_device(event)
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
			if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				if _intro or not _new_rows.is_empty():
					if _intro:
						_intro = false
					else:
						_new_rows.clear()
					_refresh_hud()
				else:
					_enter_prep()
		Mode.PREP:
			_prep_input(event)
		Mode.FIGHT:
			if event.is_action_pressed(InputActions.READY_SPEED) and _r2_released_in_fight:
				# Tap R2: cycle the speed x1 -> x2 -> x0.5 (GDD §3).
				speed = {1: 2, 2: 0, 0: 1}[speed]
				_refresh_hud()
		Mode.RESULT:
			if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				_after_result()
		Mode.MIDNIGHT:
			if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				if not _tutor_next():
					_enter_prep()
		Mode.NIGHT_END:
			if RunFlow.active():
				if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
					get_tree().change_scene_to_file(RunFlow.next_scene())
				elif event.is_action_pressed(InputActions.CANCEL):
					RunFlow.run = null
					get_tree().change_scene_to_file("res://scenes/menus/start_menu.tscn")
				return
			if event.is_action_pressed(InputActions.CONFIRM) or _is_click(event):
				var o: NightOptions = NightOptions.from_dict(state.start_options)
				o.run_seed = 1
				_new_night(o)
			elif event.is_action_pressed(InputActions.CANCEL):
				get_tree().change_scene_to_file("res://scenes/menus/start_menu.tscn")


func _prep_input(event: InputEvent) -> void:
	_clock()
	if event is InputEventMouseMotion:
		var hit: Dictionary = board.pick((event as InputEventMouseMotion).position)
		var idx: int = hit["index"]
		if hit["zone"] == "board" and PrepBoard.is_player_hex(idx):
			if prep.zone != PrepBoard.Zone.BOARD or prep.hex_cursor != idx:
				prep.point_at_hex(idx)
		elif hit["zone"] == "bench" and idx < PrepBoard.BENCH_SLOTS + (1 if state.bench[NightState.EXTRA_SLOT] != null else 0):
			if prep.zone != PrepBoard.Zone.BENCH or prep.bench_cursor != idx:
				prep.point_at_bench(idx)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _tutor_next() or _tutorial_blocks("confirm"):
				return
			_report(prep.confirm())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			prep.cancel()
		return
	if event.is_action_pressed(InputActions.CONFIRM):
		if _tutor_next() or _tutorial_blocks("confirm"):
			return
		_report(prep.confirm())
	elif event.is_action_pressed(InputActions.CANCEL):
		prep.cancel()
	elif event.is_action_pressed(InputActions.ZONE_NEXT):
		prep.cycle_zone(true)
	elif event.is_action_pressed(InputActions.ZONE_PREV):
		prep.cycle_zone(false)
	elif event.is_action_pressed(InputActions.REROLL):
		if not _tutorial_blocks("reroll"):
			_report(prep.reroll())
	elif event.is_action_pressed(InputActions.LEVEL_UP):
		if not _tutorial_blocks("level_up"):
			_report(prep.level_up())
	elif event.is_action_pressed(InputActions.LOCK_SELL) or event.is_action_pressed(InputActions.READY_SPEED):
		var act: StringName = InputActions.LOCK_SELL if event.is_action_pressed(InputActions.LOCK_SELL) else InputActions.READY_SPEED
		if _tutorial_blocks("ready" if act == InputActions.READY_SPEED else ("sell" if prep.held != null or prep.unit_under_cursor() != null else "lock")):
			return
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
				_repeat_left = settings.repeat_times().x


## Press-twice mode (GDD §10): sell = Y twice within 0.5 s (the first press asks "Sell for Xg?");
## lock waits 0.5 s to see if a second press comes; Ready = R2 twice.
func _press_twice(act: StringName) -> void:
	if _twice_action == act and _twice_left > 0.0:
		_twice_action = &""
		_twice_left = 0.0
		if act == InputActions.LOCK_SELL:
			_sell()
		else:
			_start_fight()
		return
	_twice_action = act
	_twice_left = float(settings.twice_ms) / 1000.0
	if act == InputActions.LOCK_SELL and (prep.held != null or prep.unit_under_cursor() != null) and prep.zone != PrepBoard.Zone.SHOP:
		_flash("Sell for ◉%d? Press Y again." % prep.sell_price())
	elif act == InputActions.READY_SPEED:
		_flash("Press R2 again to fight.")


## Sell what the cursor holds or points at. With "Confirm selling 2★+" on, a 2★ or 3★ unit needs a second
## sell within 3 s (GDD §10 confirm pop-ups).
var _sell_armed: int = -1
var _sell_armed_ms: int = 0


func _sell() -> void:
	var u: OwnedUnit = prep.held if prep.held != null else (prep.unit_under_cursor() if prep.zone != PrepBoard.Zone.SHOP else null)
	if settings.confirm_sell_2star and u != null and u.star >= 2 and not u.is_partner:
		var now: int = Time.get_ticks_msec()
		if _sell_armed != u.uid or now - _sell_armed_ms > 3000:
			_sell_armed = u.uid
			_sell_armed_ms = now
			_flash("Sell your %s★ %s for ◉%d? Sell again to do it." % [u.star, u.data.first_name(), prep.sell_price()])
			return
	_sell_armed = -1
	_clock()
	_report(prep.sell())


func _is_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT


func _report(ok: bool) -> void:
	if not ok and prep.last_message != "":
		_flash(prep.last_message)


## One-time tips inside a run (GDD §7 "First run"): buying, the Night Effect, placing, combining,
## Level Up and the Midnight Bonus, each the first time it comes up. Max 1 tip per prep or Midnight
## Bonus screen. The tip shows in the message box for 5 s; nothing waits for it. Free nights and
## the tutorial show none (the tutorial has its own guide).
func _maybe_tip() -> void:
	if not RunFlow.active() or RunFlow.profile == null or tutorial != null:
		return
	var key: String = "%d:%d" % [state.fight, mode]
	if key == _tip_key:
		return
	var id: String = night_tip(state, mode == Mode.MIDNIGHT, RunFlow.profile.tips_seen) if mode in [Mode.PREP, Mode.MIDNIGHT] else ""
	var t: String = WritingTable.tip(id) if id != "" else ""
	if t == "":
		return
	_tip_key = key
	RunFlow.profile.tips_seen.append(id)
	if RunFlow.saving:
		RunFlow.profile.save(RunFlow.profile_path)
	_flash("Tip: " + KeyBindings.fill(t, _last_was_pad))
	_message_left = 5.0


## The tip to show now, or "" (pure, for tests).
static func night_tip(ns: NightState, midnight: bool, seen: PackedStringArray) -> String:
	var want: Array[String] = []
	if midnight:
		want.append("midnight_bonus")
	else:
		var owned: Array = ns.bench.filter(func(u: OwnedUnit) -> bool: return u != null) + ns.board.values()
		want.append("buying")
		if ns.night_effect != null:
			want.append("night_effect")
		if not owned.is_empty():
			want.append("placing")
		if owned.any(func(u: OwnedUnit) -> bool: return u.star >= 2):
			want.append("combining")
		if ns.can_level_up():
			want.append("level_up")
	for id: String in want:
		if not seen.has(id):
			return id
	return ""


func _flash(text: String) -> void:
	_msg.text = text
	_msg_box.visible = text != ""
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
	_pause.add_button("Tips", func() -> void: _pause.visible = false; _tips_menu.row = 0; _tips_menu.visible = true; _tips_menu.redraw())
	_pause.add_button("Restart this night", func() -> void:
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
	_tips_menu = TipsMenu.new()
	_hud.add_child(_tips_menu)
	_tips_menu.visible = false
	_tips_menu.closed.connect(func() -> void: _open_pause())


# ================================================================ HUD

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	# The overlay draws over board points in screen space, so it spans the whole screen.
	_overlay = BoardOverlay.new()
	_overlay.board = board
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_overlay)
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.size = Vector2(1280, 800)
	_hud.add_child(_ui)
	_portraits = PortraitCache.new()
	add_child(_portraits)

	# Castle health (top left): the life bar.
	var castle := PanelContainer.new()
	castle.position = Vector2(14, 12)
	castle.custom_minimum_size = Vector2(250, 0)
	_ui.add_child(castle)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	castle.add_child(crow)
	crow.add_child(UiTheme.icon_rect("castle", 34))
	_castle_bar = ProgressBar.new()
	_castle_bar.custom_minimum_size = Vector2(186, 30)
	_castle_bar.show_percentage = false
	_castle_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crow.add_child(_castle_bar)
	var cl := Label.new()
	cl.name = "Value"
	cl.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cl.add_theme_font_override("font", UiTheme.font("bold"))
	cl.add_theme_color_override("font_outline_color", UiTheme.INK)
	cl.add_theme_constant_override("outline_size", 5)
	_castle_bar.add_child(cl)
	# Heraldry: the castle is a red shield top-right with one big number (the bar stays as data only).
	castle.visible = false
	_castle_shield = Control.new()
	_castle_shield.position = Vector2(1162, 0)
	_castle_shield.size = Vector2(104, 122)
	_castle_shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_castle_shield.draw.connect(_draw_castle_shield)
	_ui.add_child(_castle_shield)
	_bounty = Control.new()
	_bounty.name = "Bounty"
	_bounty.position = Vector2(1080, 124)
	_bounty.size = Vector2(192, 30)
	_bounty.draw.connect(_draw_bounty)
	_bounty.gui_input.connect(func(e: InputEvent) -> void:
		if _is_click(e) and mode == Mode.PREP and state.can_toggle_bounty():
			prep.zone = PrepBoard.Zone.BOUNTY
			prep.confirm()
			_refresh_hud())
	_bounty.visible = false
	_ui.add_child(_bounty)

	# Stage bar (top centre): night, fight pips, timer.
	var stage := PanelContainer.new()
	stage.name = "Stage"
	stage.position = Vector2(340, 10)
	stage.custom_minimum_size = Vector2(600, 0)
	_ui.add_child(stage)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 14)
	stage.add_child(srow)
	_stage_title = Label.new()
	_stage_title.theme_type_variation = "Heading"
	srow.add_child(_stage_title)
	_stage_pips = Control.new()
	_stage_pips.custom_minimum_size = Vector2(250, 34)
	_stage_pips.draw.connect(_draw_pips)
	srow.add_child(_stage_pips)
	_stage_info = Label.new()
	_stage_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	srow.add_child(_stage_info)

	# Traits (left)
	_traits_box = PanelContainer.new()
	_traits_box.position = Vector2(14, 72)
	_traits_box.custom_minimum_size = Vector2(250, 0)
	_ui.add_child(_traits_box)
	_traits_ctrl = Control.new()
	_traits_ctrl.custom_minimum_size = Vector2(230, 60)
	_traits_ctrl.draw.connect(_draw_traits)
	_traits_ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	_traits_ctrl.gui_input.connect(_on_traits_input)
	_traits_ctrl.mouse_exited.connect(func() -> void: _trait_tip.visible = false)
	_traits_box.add_child(_traits_ctrl)
	_trait_tip = PanelContainer.new()
	_trait_tip.add_theme_stylebox_override("panel", HeraldryStyle.sheet(Color(0.07, 0.06, 0.09, 0.96), false, 14.0))
	_trait_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait_tip.visible = false
	_trait_tip.z_index = 20
	_ui.add_child(_trait_tip)
	_trait_tip_text = RichTextLabel.new()
	_trait_tip_text.bbcode_enabled = true
	_trait_tip_text.fit_content = true
	_trait_tip_text.custom_minimum_size = Vector2(340, 0)
	_trait_tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait_tip.add_child(_trait_tip_text)

	# Info (right): unit card, next wave, shop chance, tonight's units.
	_info_box = PanelContainer.new()
	_info_box.position = Vector2(1012, 124)
	_info_box.custom_minimum_size = Vector2(262, 0)
	_info_box.size = Vector2(262, 300)
	_ui.add_child(_info_box)
	_side = RichTextLabel.new()
	_side.bbcode_enabled = true
	_side.fit_content = true
	_side.scroll_active = false
	_side.custom_minimum_size = Vector2(242, 0)
	_info_box.add_child(_side)

	# Shop (bottom)
	_shop = ShopBar.new()
	_shop.portraits = _portraits
	_ui.add_child(_shop)
	_shop.card_hovered.connect(func(slot: int) -> void:
		if mode == Mode.PREP and not _paused():
			prep.point_at_shop(slot))
	_shop.card_clicked.connect(func(slot: int) -> void:
		if mode == Mode.PREP and not _paused():
			prep.point_at_shop(slot)
			if _tutorial_blocks("confirm"):
				return
			_clock()
			_report(prep.confirm()))
	_shop.reroll_pressed.connect(func() -> void:
		if mode == Mode.PREP and not _paused() and not _tutorial_blocks("reroll"):
			_clock()
			_report(prep.reroll()))
	_shop.level_pressed.connect(func() -> void:
		if mode == Mode.PREP and not _paused() and not _tutorial_blocks("level_up"):
			_clock()
			_report(prep.level_up()))
	_shop.fight_pressed.connect(func() -> void:
		if mode == Mode.PREP and not _paused() and not _tutorial_blocks("ready"):
			_start_fight())
	_shop.lock_pressed.connect(func() -> void:
		if mode == Mode.PREP and not _paused() and not _tutorial_blocks("lock"):
			_clock()
			_report(prep.toggle_lock()))

	# Button legend (very bottom)
	_legend = Label.new()
	_legend.theme_type_variation = "Small"
	_legend.position = Vector2(14, 779)
	_legend.size = Vector2(1252, 22)
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_legend)

	# Toast
	_msg_box = PanelContainer.new()
	_msg_box.add_theme_stylebox_override("panel", UiTheme.panel_box(Color(0.2, 0.08, 0.06, 0.95), UiTheme.BAD, 2, 8, 10))
	_msg_box.position = Vector2(14, 300)
	_msg_box.custom_minimum_size = Vector2(250, 0)
	_ui.add_child(_msg_box)
	_msg = Label.new()
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_box.add_child(_msg)
	_msg_box.visible = false

	# Banner (night card, result, Midnight Bonus, night end)
	_banner_box = PanelContainer.new()
	_banner_box.add_theme_stylebox_override("panel", HeraldryStyle.banner(Color("1f2e5a")))
	_banner_box.custom_minimum_size = Vector2(560, 0)
	_ui.add_child(_banner_box)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 12)
	_banner_box.add_child(bcol)
	_banner_title = Label.new()
	_banner_title.theme_type_variation = "Heading"
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bcol.add_child(_banner_title)
	_banner_body = RichTextLabel.new()
	_banner_body.bbcode_enabled = true
	_banner_body.fit_content = true
	_banner_body.scroll_active = false
	_banner_body.custom_minimum_size = Vector2(516, 0)
	bcol.add_child(_banner_body)
	_banner_hint = Label.new()
	_banner_hint.theme_type_variation = "Small"
	_banner_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bcol.add_child(_banner_hint)

	_build_tutor_box()
	_build_pause()
	_apply_look()


## UI scale and text size (GDD §10): the theme is rebuilt from the settings.
func _apply_look() -> void:
	_ui.theme = UiTheme.make(settings)
	var head: int = settings.ui_px(22)
	_stage_title.add_theme_font_size_override("font_size", head)
	_banner_title.add_theme_font_size_override("font_size", settings.ui_px(30))
	(_castle_bar.get_node("Value") as Label).add_theme_font_size_override("font_size", settings.ui_px(17))
	_overlay.label_px = settings.ui_px(16)
	_shop.good_pick_glow = settings.good_pick_glow
	_shop.px = settings.ui_px(16)
	_legend.visible = settings.button_legend
	_refresh_hud()


## A button name for HUD text, following the player's button map (Settings > Controls).
func _btn(pad: String, key: String) -> String:
	return KeyBindings.shown(pad, key, _last_was_pad)


func _stage_text() -> String:
	if state.is_over():
		return "Night %d over" % state.night
	# Always say which fight this is in plain digits (GDD §4 top band), then the moment's extra.
	var t: String = "Fight %d of %d" % [state.fight, state.fights]
	if state.is_big_fight():
		t = ("Boss: %s" % state.boss.display_name) if state.is_boss_fight() else "Big fight · %d of %d" % [state.fight, state.fights]
	if mode == Mode.FIGHT and sim != null:
		t += " · %ds · ×%s" % [floori(float(sim.tick) / float(content.config.ticks_per_second)), "0.5" if speed == 0 else str(speed)]
		if sim.tick >= content.config.overtime_tick:
			t += " · Final rush: all hits +50%"
	elif mode == Mode.PREP and settings.prep_timer > 0 and not _first_run():
		t += " · " + ("Prep %ds" % ceili(_prep_left) if _prep_left > 0.0 else "Ready when you are")
	return t


## Run 1 (and the tutorial) hides the prep timer and Level Up (GDD §4, D45).
func _first_run() -> bool:
	return tutorial != null or state.opts.tutorial or state.opts.run_number <= 1


func _update_stage() -> void:
	_stage_title.text = "Night %d" % state.night
	_stage_info.text = _stage_text()
	_stage_pips.queue_redraw()
	_castle_bar.max_value = maxi(state.cfg.castle_health, state.opts.castle_health)
	_castle_bar.value = state.castle.castle_health
	_castle_shield.queue_redraw()
	var bounty_on: bool = mode == Mode.PREP and state.can_toggle_bounty()
	_bounty.visible = bounty_on
	_bounty.tooltip_text = "Harder big fight · win +◉%d and a relic" % state.cfg.gold_bounty_win
	_bounty.queue_redraw()
	if not bounty_on and prep != null and prep.zone == PrepBoard.Zone.BOUNTY:
		prep.zone = PrepBoard.Zone.BOARD
	_info_box.position.y = 160.0 if bounty_on else 124.0
	(_castle_bar.get_node("Value") as Label).text = "%d / %d" % [state.castle.castle_health, int(_castle_bar.max_value)]


## One pip per fight: won (green), lost (red), now (gold, pulsing), later (dark); the big fight is a skull.
## The castle shield (GDD §3 castle states: Strong / Damaged / Breached by % of max).
## The Bounty pennant: "Bounty · off" / "Bounty · on" (red when on), focus outline when the cursor is on it.
func _draw_bounty() -> void:
	if state == null:
		return
	var r := Rect2(Vector2.ZERO, _bounty.size)
	var pts := PackedVector2Array([r.position, Vector2(r.size.x, 0), Vector2(r.size.x - 12, r.size.y * 0.5), Vector2(r.size.x, r.size.y), Vector2(0, r.size.y)])
	var shadow := PackedVector2Array()
	for q: Vector2 in pts:
		shadow.append(q + Vector2(3, 3))
	_bounty.draw_colored_polygon(shadow, Color(0.03, 0.02, 0.04, 0.85))
	_bounty.draw_colored_polygon(pts, UiTheme.RED if state.bounty else UiTheme.PARCH)
	_bounty.draw_polyline(pts + PackedVector2Array([pts[0]]), UiTheme.INK, 2.0)
	var col: Color = UiTheme.PARCH if state.bounty else UiTheme.INK
	_bounty.draw_string(UiTheme.font("tag"), Vector2(12, 21), "Bounty · %s" % ("on" if state.bounty else "off"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30, 17, col)
	if prep != null and prep.zone == PrepBoard.Zone.BOUNTY:
		_bounty.draw_rect(r.grow(3), UiTheme.FOCUS, false, 3.0)


func _draw_castle_shield() -> void:
	if state == null:
		return
	var w: float = 96.0
	var h: float = 112.0
	var o := Vector2(4, 2)
	var pts := PackedVector2Array([o, o + Vector2(w, 0), o + Vector2(w, h * 0.55), o + Vector2(w * 0.5, h), o + Vector2(0, h * 0.55)])
	var shadow := PackedVector2Array()
	for q: Vector2 in pts:
		shadow.append(q + Vector2(4, 4))
	_castle_shield.draw_colored_polygon(shadow, Color(0.03, 0.02, 0.04, 0.85))
	_castle_shield.draw_colored_polygon(pts, UiTheme.RED)
	_castle_shield.draw_polyline(pts + PackedVector2Array([pts[0]]), UiTheme.INK, 3.0)
	var ic: Texture2D = UiTheme.icon("castle")
	if ic != null:
		_castle_shield.draw_texture_rect(ic, Rect2(o + Vector2(w * 0.5 - 11, 8), Vector2(22, 22)), false, UiTheme.PARCH)
	var hp: int = state.castle.castle_health
	var mx: int = maxi(1, maxi(state.cfg.castle_health, state.opts.castle_health))
	var nf: Font = UiTheme.font("number")
	_castle_shield.draw_string(nf, o + Vector2(0, 68), str(hp), HORIZONTAL_ALIGNMENT_CENTER, w, 40, UiTheme.PARCH)
	var st: String = CastleState.STATE_NAMES[CastleState.state_of(hp, mx)].to_upper()
	_castle_shield.draw_string(UiTheme.font("tag"), o + Vector2(0, 86), "CASTLE" if st == "STRONG" else st, HORIZONTAL_ALIGNMENT_CENTER, w, 16, UiTheme.PARCH)


func _draw_pips() -> void:
	var n: int = state.fights
	var w: float = _stage_pips.size.x
	var step: float = minf(34.0, w / float(maxi(1, n)))
	var y: float = _stage_pips.size.y * 0.5
	for i: int in n:
		var c := Vector2(step * (float(i) + 0.5), y)
		var col: Color = Color(0.25, 0.22, 0.2)
		if i < state.results.size():
			col = UiTheme.GOOD if state.results[i].won() else UiTheme.BAD
		elif i == state.fight - 1 and not state.is_over():
			col = UiTheme.GOLD
		var big: bool = i == n - 1
		if big:
			_stage_pips.draw_circle(c, 15.0, UiTheme.INK)
			_stage_pips.draw_circle(c, 13.0, col)
			var sk: Texture2D = UiTheme.icon("skull")
			if sk != null:
				_stage_pips.draw_texture_rect(sk, Rect2(c - Vector2(11, 11), Vector2(22, 22)), false)
		else:
			_stage_pips.draw_circle(c, 10.0, UiTheme.INK)
			_stage_pips.draw_circle(c, 8.0, col)
		if i == state.fight - 1 and not state.is_over():
			_stage_pips.draw_arc(c, 16.0 if big else 12.0, 0, TAU, 24, UiTheme.FOCUS, 2.0, true)
		if state.midnight_after() == i + 1 and i + 1 < n:
			var moon: Texture2D = UiTheme.icon("moon")
			if moon != null:
				_stage_pips.draw_texture_rect(moon, Rect2(c + Vector2(step * 0.5 - 7, -16), Vector2(14, 14)), false)


## Trait rows like TFT: icon, count, steps, name. Active traits first.
func _on_traits_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		show_trait_tip((e as InputEventMouseMotion).position.y)


## Shows the trait panel for the row at this height in the trait column (hidden when none).
func show_trait_tip(local_y: float) -> void:
	var counts: Dictionary[StringName, int] = sim.trait_counts if mode == Mode.FIGHT and sim != null else state.trait_counts()
	for r: Array in _trait_rows:
		if local_y >= float(r[1]) and local_y < float(r[1]) + float(r[2]):
			var t: TraitData = r[0]
			_trait_tip_text.text = trait_tip_text(t, counts.get(t.id, 0), content.config.ticks_per_second)
			_trait_tip.reset_size()
			var at: Vector2 = _traits_ctrl.global_position - _ui.global_position
			_trait_tip.position = Vector2(at.x + 250.0, at.y + float(r[1]) - 6.0)
			_trait_tip.visible = true
			return
	_trait_tip.visible = false


## "Knight · 3 units": one line on what it is, then each step, the step you have in bold.
static func trait_tip_text(t: TraitData, n: int, tps: int) -> String:
	var lines := PackedStringArray(["[b]%s[/b] · %d %s" % [t.display_name, n, "unit" if n == 1 else "units"]])
	var have: int = t.tier_for(n)
	var steps: PackedStringArray = t.step_lines(tps)
	for i: int in steps.size():
		lines.append(("[b]▶ %s[/b]" if i == have else "[color=#b9b0a0]   %s[/color]") % steps[i])
	return "\n".join(lines)


func _draw_traits() -> void:
	var counts: Dictionary[StringName, int] = sim.trait_counts if mode == Mode.FIGHT and sim != null else state.trait_counts()
	var shown: Array[TraitData] = []
	for t: TraitData in content.traits:
		if counts.get(t.id, 0) > 0:
			shown.append(t)
	shown.sort_custom(func(a: TraitData, b: TraitData) -> bool:
		var ta: int = a.tier_for(counts.get(a.id, 0))
		var tb: int = b.tier_for(counts.get(b.id, 0))
		if (ta >= 0) != (tb >= 0):
			return ta >= 0
		return counts.get(a.id, 0) > counts.get(b.id, 0))
	var f: Font = UiTheme.font("bold")
	var body: Font = UiTheme.font("body")
	var px: int = mini(settings.ui_px(16), 20)
	var row_h: float = float(px) * 2.0 + 10.0
	var y: float = 0.0
	if shown.is_empty():
		_traits_ctrl.draw_string(body, Vector2(4, px + 4), "No traits yet", HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiTheme.MUTED)
		_traits_ctrl.draw_string(body, Vector2(4, px * 2 + 10), "Place units to start them.", HORIZONTAL_ALIGNMENT_LEFT, 226, px - 2, UiTheme.MUTED)
		y = float(px) * 2.0 + 16.0
	_trait_rows.clear()
	for t: TraitData in shown.slice(0, 8):
		var n: int = counts.get(t.id, 0)
		var on: bool = t.tier_for(n) >= 0
		_trait_rows.append([t, y, row_h])
		# Trait badge: the trait's shield with 1-3 charges by step reached (GDD §9a); not active = dimmed.
		var bh: float = minf(row_h - 6.0, 40.0)
		var badge: Texture2D = UiTheme.trait_badge(t.id, t.tier_for(n) + 1 if on else 1)
		if badge != null:
			_traits_ctrl.draw_texture_rect(badge, Rect2(Vector2(4, y + (row_h - 6.0 - bh) * 0.5), Vector2(bh * 0.83, bh)), false, Color.WHITE if on else Color(0.42, 0.42, 0.46, 0.9))
		_traits_ctrl.draw_string(f, Vector2(52, y + px), t.display_name, HORIZONTAL_ALIGNMENT_LEFT, 176, px, UiTheme.PARCH if on else UiTheme.MUTED)
		var x: float = 52.0
		var ty: float = y + float(px) * 2.0 + 2.0
		# "2 / 4": units now / next step (GDD §4). After the last step: "6 / 6".
		var next_step: int = t.tiers[t.tiers.size() - 1] if not t.tiers.is_empty() else n
		for st: int in t.tiers:
			if st > n:
				next_step = st
				break
		var cnt: String = "%d / %d" % [n, next_step]
		_traits_ctrl.draw_string(f, Vector2(x, ty), cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiTheme.PARCH if on else UiTheme.MUTED)
		x += f.get_string_size(cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 4.0
		var mark: String = ""
		if state.night_effect != null and state.night_effect.buff_trait == t.id:
			mark = "▲"
		if state.buffs.has_trait_bonus(t.id):
			mark += " +1"
		if mark != "":
			_traits_ctrl.draw_string(f, Vector2(x + 6, ty), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, px - 2, UiTheme.GOOD)
		y += row_h
	_traits_ctrl.custom_minimum_size = Vector2(230, maxf(40.0, y))
	_traits_box.size = Vector2.ZERO


func _refresh_hud() -> void:
	if _ui == null or state == null:
		return
	_maybe_tip()
	_update_stage()
	_traits_ctrl.queue_redraw()
	var in_prep: bool = mode == Mode.PREP
	_shop.visible = in_prep or mode == Mode.NIGHT_CARD or mode == Mode.MIDNIGHT
	_shop.hints = {"level": "(%s)" % _btn("L2", "F"), "reroll": "(%s)" % _btn("X", "R"), "lock": "(%s)" % _btn("Y", "E")}
	_shop.refresh()
	var banner: bool = mode in [Mode.NIGHT_CARD, Mode.RESULT, Mode.MIDNIGHT, Mode.NIGHT_END]
	_banner_box.visible = banner and not _tutor_covers_banner()
	_info_box.visible = mode == Mode.PREP or mode == Mode.FIGHT or mode == Mode.NIGHT_CARD or mode == Mode.NIGHT_END
	match mode:
		Mode.NIGHT_CARD:
			var lines: PackedStringArray = _night_card_text().split("\n")
			_set_banner(lines[0].capitalize(), "\n".join(lines.slice(2)), "%s Start the night   ·   %s Menu" % [_btn("A", "Space"), _btn("Start", "Esc")])
			if _intro:
				var story := PackedStringArray()
				for i: int in range(1, 6):
					story.append(PartnerLines.story("intro_%d" % i))
				_set_banner("Greywall", "[center]%s[/center]" % "\n\n".join(story), "%s Go on" % _btn("A", "Space"))
			elif not _new_rows.is_empty():
				_set_banner("New this run", "[center]%s[/center]" % "\n\n".join(_new_rows), "%s Go on" % _btn("A", "Space"))
			_side.text = _tonight_text()
			_legend.text = _banner_hint.text
		Mode.PREP:
			_side.text = _prep_side_text()
			_legend.text = _legend_text()
		Mode.FIGHT:
			_side.text = _fight_side_text()
			_legend.text = "%s speed   ·   %s Look at a unit   ·   %s Pause" % [_btn("R2", "C"), _btn("L3", "1"), _btn("Start", "Esc")]
			if can_skip():
				_legend.text += "   ·   hold %s skip" % _btn("R2", "C")
			elif state.is_boss_fight() and _boss_first:
				_legend.text += "   ·   Watch this one"
		Mode.RESULT:
			var r: FightResult = state.last_result
			var title: String = "Victory" if r.won() else ("Time ran out" if r.outcome == FightResult.Outcome.LOSS_TIME else "Defeat")
			var body: String = ""
			if not r.won():
				body += "[center][b]Castle −%d[/b][/center]\n" % state.last_castle_damage
			body += "[center][font_size=24][b]+◉%d[/b][/font_size][/center]" % state.last_gold_gain
			var hint: String = "%s Continue" % _btn("A", "Space")
			if state.retry > 0 and state.fight == state.fights and not state.is_over() and not r.won():
				title = "The castle still stands"
				body += "\n[center]+◉%d. Fight %s again after a new prep.[/center]" % [state.cfg.gold_final_retry, state.boss.display_name]
			if state.ask_done_fight == state.results.size() - 1 and state.ask_done_fight >= 0:
				var done: String = AskRules.done_line(state.opts.ask, state.partner)
				if done != "" and state.partner != null:
					body += "\n[center][color=#ff7099]♥[/color] %s: “%s” +%d bond[/center]" % [state.partner.first_name(), done, AskRules.BOND]
				else:
					body += "\n[center][color=#ff7099]♥[/color] She saw that. +%d bond[/center]" % AskRules.BOND
			if not _why.is_empty():
				if str(_why["who"]) != "":
					body += "\n[center]%s: “%s”[/center]" % [_why["who"], _why["text"]]
				else:
					body += "\n[center]%s[/center]" % _why["text"]
			var lost_line: String = _fight_lost_line()
			if lost_line != "" and (_why.is_empty() or str(_why["who"]) == ""):
				body += "\n[center]%s[/center]" % lost_line
			_set_banner(title, body, hint)
			# The result is a blue banner for a win, a red one for a loss (no colored text on a color).
			_banner_box.add_theme_stylebox_override("panel", HeraldryStyle.banner(UiTheme.BLUE if r.won() else UiTheme.RED))
			_legend.text = _banner_hint.text
		Mode.MIDNIGHT:
			_set_banner("Midnight Bonus", "[center]%s[/center]" % state.midnight_text, "%s Keep it" % _btn("A", "Space"))
			_legend.text = _banner_hint.text
		Mode.NIGHT_END:
			var lines2: PackedStringArray = _night_end_banner().split("\n")
			var hint: String = "%s Play this night again   ·   %s Menu" % [_btn("A", "Space"), _btn("B", "Backspace")]
			if RunFlow.active():
				var last: bool = state.castle.is_fallen() or state.night >= RunState.NIGHTS
				var relic: bool = not RunFlow.run.relic_choices.is_empty()
				var retried: bool = RunFlow.run.night_retried and state.castle.is_fallen()
				hint = "%s %s   ·   %s Quit to Menu" % [_btn("A", "Space"), "Play the night again" if retried else ("See the run" if last else ("Pick a relic" if relic else "Next Day")), _btn("B", "Backspace")]
				last = last and not retried
				if not last and not relic:
					if RunFlow.run.relic_gold_note:
						lines2.append("\nNo new relic tonight · +◉%d" % RunFlow.run.dcfg.empty_relic_gold)
					lines2.append("\nRun saved. Good place to stop.")
			if _her_end_line != "":
				lines2.append("\n%s" % _her_end_line)
			_set_banner(lines2[0].capitalize(), "[center]%s[/center]" % "\n".join(lines2.slice(1)).strip_edges(), hint)
			_side.text = _night_end_text()
			_legend.text = _banner_hint.text
	if mode != Mode.RESULT:
		_banner_box.add_theme_stylebox_override("panel", HeraldryStyle.banner(Color("1f2e5a")))
	_refresh_tutor()
	_fit_info()


## The info panel grows with its text but never runs into the shop bar: then it scrolls.
func _fit_info() -> void:
	_side.fit_content = true
	_side.scroll_active = false
	_side.custom_minimum_size = Vector2(242, 0)
	_info_box.size = Vector2.ZERO
	var room: float = 652.0 - 8.0 - _info_box.position.y
	if _info_box.get_combined_minimum_size().y > room:
		_side.fit_content = false
		_side.scroll_active = true
		_side.custom_minimum_size = Vector2(242, room - 24.0)
		_info_box.size = Vector2.ZERO


func _banner_body_text() -> String:
	return "%s %s" % [_banner_title.text, _banner_body.text]


func _set_banner(title: String, body: String, hint: String) -> void:
	_banner_title.text = title
	_banner_body.text = body
	_banner_hint.text = hint
	_banner_box.size = Vector2.ZERO
	_banner_box.reset_size()
	var sz: Vector2 = _banner_box.get_combined_minimum_size()
	_banner_box.position = Vector2(640.0 - sz.x * 0.5, 330.0 - sz.y * 0.5)


# ================================================================ tutorial

func _build_tutor_box() -> void:
	_tutor_box = PanelContainer.new()
	_tutor_box.add_theme_stylebox_override("panel", UiTheme.panel_box(Color(0.13, 0.1, 0.16, 0.96), Color(0.75, 0.6, 1.0), 3, 10, 14))
	_tutor_box.position = Vector2(14, 230)
	_tutor_box.custom_minimum_size = Vector2(250, 0)
	_tutor_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_tutor_box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_tutor_next())
	_ui.add_child(_tutor_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutor_box.add_child(col)
	_tutor_head = Label.new()
	_tutor_head.theme_type_variation = "Small"
	_tutor_head.add_theme_color_override("font_color", Color(0.8, 0.7, 1.0))
	col.add_child(_tutor_head)
	_tutor_text = RichTextLabel.new()
	_tutor_text.bbcode_enabled = true
	_tutor_text.fit_content = true
	_tutor_text.scroll_active = false
	_tutor_text.custom_minimum_size = Vector2(220, 0)
	_tutor_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_tutor_text)
	_tutor_hint = Label.new()
	_tutor_hint.theme_type_variation = "Small"
	_tutor_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_tutor_hint)
	_tutor_box.visible = false


func _mode_name() -> String:
	return {Mode.PREP: "prep", Mode.MIDNIGHT: "midnight", Mode.RESULT: "result", Mode.FIGHT: "fight", Mode.NIGHT_CARD: "card", Mode.NIGHT_END: "end"}[mode]


func _tutor_covers_banner() -> bool:
	return tutorial != null and tutorial.shows_in(_mode_name()) and mode == Mode.MIDNIGHT and false


## The guide and the toast sit in the left column under the traits, off the field, the bench and the shop
## (fix list R2-HUD-10, R2-PREP-36). The Midnight Bonus guide stays centred over its own card.
func _layout_left() -> void:
	if _tutor_box == null or _traits_box == null:
		return
	var y: float = _traits_box.position.y + (_traits_box.size.y if _traits_box.visible else 0.0) + 8.0
	var wide: bool = mode == Mode.MIDNIGHT
	var w: float = 620.0 if wide else 250.0
	if _tutor_text.custom_minimum_size.x != w - 30.0:
		_tutor_text.custom_minimum_size = Vector2(w - 30.0, 0)
		_tutor_box.custom_minimum_size = Vector2(w, 0)
		_tutor_box.reset_size()
	if wide:
		_tutor_box.position = Vector2(330, 66)
	elif _tutor_box.visible:
		_tutor_box.position = Vector2(14, y)
		y += _tutor_box.size.y + 8.0
	if _msg_box.visible and _msg.text.begins_with("Tip:") and mode not in [Mode.PREP, Mode.MIDNIGHT]:
		_msg_box.visible = false
	if _msg_box.visible:
		_msg_box.custom_minimum_size = Vector2(250, 0)
		_msg_box.position = Vector2(14, y)


## Shows the current guide step, its pointer and highlight.
func _refresh_tutor() -> void:
	if _tutor_box == null:
		return
	var on: bool = tutorial != null and tutorial.shows_in(_mode_name())
	_tutor_box.visible = on
	_shop.highlight = ""
	_overlay.pointer = {}
	if not on:
		return
	var step: Tutorial.Step = tutorial.current()
	_tutor_head.text = "GUIDE  %d / %d" % [tutorial.index + 1, tutorial.steps.size()]
	_tutor_text.text = tutorial.text(_last_was_pad)
	_tutor_hint.text = ("%s  Next" % _btn("A", "Space / click here")) if step.wait == "next" else ""
	_layout_left()
	var p: String = step.point
	if p.begins_with("card") or p == "level" or p == "reroll":
		_shop.highlight = p
	elif p == "partner" or p.begins_with("unit:"):
		var id: StringName = state.partner.id if p == "partner" else StringName(p.substr(5))
		for h: int in state.board:
			if state.board[h].data.id == id and (p != "partner") != state.board[h].is_partner:
				_overlay.pointer = {"zone": "board", "index": h}
		if _overlay.pointer.is_empty():
			for sl: int in state.bench.size():
				var b: OwnedUnit = state.bench[sl]
				if b != null and b.data.id == id:
					_overlay.pointer = {"zone": "bench", "index": sl}
					break


## A on a "next" step moves the guide on. True when the press was used.
func _tutor_next() -> bool:
	if tutorial == null or not tutorial.shows_in(_mode_name()):
		return false
	var step: Tutorial.Step = tutorial.current()
	if step.wait != "next":
		return false
	tutorial.next()
	tutorial.begin(state)
	_refresh_hud()
	return true


## The guide waits for something else: block this action and say what to do.
func _tutorial_blocks(action: String) -> bool:
	if tutorial == null:
		return false
	var step: Tutorial.Step = tutorial.current()
	if step == null:
		return false
	var blocked: bool = tutorial.blocks(action, _mode_name())
	if not blocked and action == "confirm" and step.point.begins_with("card") and prep.zone == PrepBoard.Zone.SHOP and prep.held == null:
		blocked = prep.shop_cursor != int(step.point.substr(4))
	if blocked:
		_flash("Follow the guide on the left first." if step.wait != "next" else "Press %s to go on with the guide." % _btn("A", "Space"))
	return blocked


func _tutor_check(fight_started: bool = false) -> void:
	if tutorial != null and tutorial.update(state, fight_started):
		_refresh_hud()


## "♥ Isolde asks: win with me in the front row · 0 / 1" (GDD §7).
func ask_line() -> String:
	return "♥ %s asks: %s · %d / 1" % [state.partner.first_name(), AskRules.text(state.opts.ask, state.partner), 1 if state.ask_done_fight >= 0 else 0]


func _night_card_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["NIGHT %d" % state.night, ""])
	if state.night_effect != null:
		lines.append("%s: %s" % [state.night_effect.display_name, state.night_effect.buff_text])
	lines.append("Enemies: %s. %s" % [state.enemy_type.display_name, state.enemy_type.rule_text])
	if state.partner != null:
		lines.append("Your partner: %s ♥%s" % [state.partner.display_name, "" if state.opts.perk_name == "" else " · " + state.opts.perk_name])
		if state.opts.ask != 0:
			lines.append(ask_line())
	lines.append("Level %d · ◉%d · %d fights" % [state.level(), state.gold, state.fights])
	return "\n".join(lines)


func _tonight_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["[b]Tonight's units[/b] (the shop only sells these)"])
	for c: int in range(1, 6):
		var names: PackedStringArray = PackedStringArray()
		for u: UnitData in state.tonight:
			if u.cost == c:
				names.append(u.first_name())
		if not names.is_empty():
			lines.append("◉%d: %s" % [c, ", ".join(names)])
	if state.night_effect != null:
		lines.append("")
		lines.append("[color=#9fe09f]▲ %s[/color]" % state.night_effect.buff_text)
	lines.append("")
	lines.append(state.enemy_type.style)
	if state.opts.ask != 0 and state.partner != null:
		lines.append("")
		lines.append("%s" % ask_line())
	return "\n".join(lines)


func _prep_side_text() -> String:
	var head: String = "Units %d/%d   ·   [color=#ff9a7a]If you lose: up to −%d[/color]" % [state.board.size(), state.board_limit(), state.stake()]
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
				if state.is_boss_fight():
					body += "\n[color=#ffcc66]Boss fight: %s! If you lose: up to −%d.[/color]" % [state.boss.display_name, state.stake()]
					for r: int in state.boss_rules():
						body += "\n[color=#ffcc66]%s[/color]" % NightState.boss_rule_text(r)
					for line: String in leader_lines(state):
						body += "\n[color=#d9a0ff][b]Lord Malgrave:[/b] “%s”[/color]" % line
					_speak_leader()
				elif state.is_big_fight():
					body += "\n[color=#ffcc66]Big fight: an elite (!) leads it. If you lose: up to −%d.[/color]" % state.stake()
				if state.bounty and state.is_big_fight():
					body += "\n[color=#ffcc66]Bounty is on: +%d%% enemies, win +◉%d and an extra relic.[/color]" % [(state.cfg.bounty_budget_pm - 1000) / 10, state.cfg.gold_bounty_win]
			else:
				body = _unit_text(u)
	return head + "\n\n" + body


## Lord Malgrave before a boss fight (GDD §7): the boss line, then a taunt about a new Heart 3.
static func leader_lines(s: NightState) -> PackedStringArray:
	var out := PackedStringArray()
	if not s.is_boss_fight():
		return out
	var t: String = LeaderLines.text(LeaderLines.boss_key(s.boss))
	if t != "":
		out.append(t)
	if s.opts.leader_taunt != &"" and s.retry == 0:
		var t2: String = LeaderLines.text(LeaderLines.taunt_key(s.opts.leader_taunt))
		if t2 != "":
			out.append(t2)
	return out


## Plays his voiced lines once per boss prep (when baked).
func _speak_leader() -> void:
	var tag: String = "%d:%d:%d" % [state.night, state.fight, state.retry]
	if _leader_spoken == tag:
		return
	_leader_spoken = tag
	if not Audio.voice(LeaderLines.SPEAKER, LeaderLines.boss_key(state.boss)) and state.opts.leader_taunt != &"":
		Audio.voice(LeaderLines.SPEAKER, LeaderLines.taunt_key(state.opts.leader_taunt))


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
		txt += "\n\nSells for ◉%d" % u.paid
	if prep.zone == PrepBoard.Zone.SHOP and prep.shop_cursor < state.shop_back.size() and state.shop_back[prep.shop_cursor]:
		txt += "\n\n[color=#e8dcc0]Back: this unit fought on your field last night.[/color]"
	if u.is_partner:
		txt += "\n\nShe stays every night. Always 3-cost stats."
	if RunFlow.active():
		var r: RunState = RunFlow.run
		var pend: int = int(r.night_bond(state, state.results.size()).get(d.id, 0))
		txt += "\n\nBond %s" % BondRules.bar_text(r.dcfg, d, r.bond_total(d.id) + pend)
		if r.bond_this_run(d.id) + pend >= r.dcfg.bond_cap_per_run:
			txt += " · Full for this run"
		elif d.is_romance() and d.heart3_trait != null and BondRules.stage(r.dcfg, d, r.bond_total(d.id)) >= 2 and not r.heart3_done.has(d.id):
			txt += "\n♥3 challenge: win with her and 3 other %s units" % d.heart3_trait.display_name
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
		if TonightsUnits.active_traits(content.pool(state.opts.unlocked_units)).has(t.id):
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
				return "%s %s Sell (◉%d)   ·   %s Put back   ·   %s" % [hold, _btn("Ysell", "S"), prep.sell_price(), _btn("B", "Backspace"), ready]
			return "%s Buy   ·   %s Reroll   ·   %s Lock   ·   %s" % [a, _btn("X", "R"), _btn("Y", "F"), ready]
		PrepBoard.Zone.BOUNTY:
			return "%s Bounty %s   ·   Harder big fight · win +◉%d and a relic · lose +%d castle damage   ·   %s" % [a, "off" if state.bounty else "on", state.cfg.gold_bounty_win, state.cfg.bounty_loss_damage, ready]
		_:
			if prep.held != null:
				return "%s Place   ·   %s Put back   ·   %s %s Sell (◉%d)   ·   %s" % [a, _btn("B", "Backspace"), hold, _btn("Ysell", "S"), prep.sell_price(), ready]
			return "%s Pick up   ·   %s %s Sell   ·   %s Reroll   ·   %s" % [a, hold, _btn("Ysell", "S"), _btn("X", "R"), ready]


func _fight_side_text() -> String:
	var mine: int = 0
	var threat: int = 0
	for u: CombatUnit in sim.units:
		if u.alive:
			if u.side == CombatUnit.Team.PLAYER:
				mine += 1
			else:
				threat += u.threat
	return "Your units: %d\nEnemies left: %d\nIf it ends now: −%d castle health" % [mine, sim.units.filter(func(u: CombatUnit) -> bool: return u.alive and u.side == CombatUnit.Team.ENEMY).size(), maxi(1, CastleState.loss_damage(state.night, threat, state.is_big_fight(), state.cfg) - state.castle.damage_less)]


func _night_end_banner() -> String:
	if state.castle.is_fallen():
		if RunFlow.active() and RunFlow.run != null and RunFlow.run.night_retried:
			return "THE CASTLE FELL\n\nAssist: play this night again from its start."
		return "THE CASTLE FELL"
	return "NIGHT %d SURVIVED\n\nBench sold: +◉%d" % [state.night, state.bench_sold]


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
	return "\n".join(lines)
