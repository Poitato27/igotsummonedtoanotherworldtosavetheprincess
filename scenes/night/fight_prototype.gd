## M1 fight prototype screen: prep (place units, see the next wave) -> fight (watch the sim) -> result,
## for every normal fight of one night. Controller first; keyboard and mouse do the same (GDD §4 button map).
##
## Editor wiring: none needed. The scene is fight_prototype.tscn (root Node2D with this script and a
## BoardView child). Content comes from `content` (defaults to res://data/m1_content.tres).
## The pause menu (Start / Esc) picks the enemy type and the night, and restarts.
extends Node2D

enum Mode { PREP, FIGHT, RESULT, NIGHT_END }

const REPEAT_DELAY: float = 0.35
const REPEAT_RATE: float = 0.11
const RESULT_SECONDS: float = 2.0

@export var content: ContentSet = preload("res://data/m1_content.tres")
@export var start_night: int = 1
@export var start_enemy_type: int = 0

@onready var board: BoardView = $BoardView

var runner: NightRunner
var prep: PrepBoard
var sim: CombatSim
var mode: Mode = Mode.PREP
var speed: int = 1
var run_seed: int = 1
var night: int = 1
var enemy_type_index: int = 0

var _tick_acc: float = 0.0
var _result_left: float = 0.0
var _hold_action: StringName = &""
var _hold_time: float = 0.0
var _hold_fired: bool = false
var _r2_released_in_fight: bool = false
var _repeat_dir: int = -1
var _repeat_left: float = 0.0
var _stick_dir: int = -1
var _stick_left: float = 0.0
var _show_traits: bool = false
var _show_card: bool = false
var _last_was_pad: bool = false
var _message: String = ""
var _message_left: float = 0.0

# HUD
var _hud: CanvasLayer
var _top: Label
var _side: Label
var _legend: Label
var _banner: Label
var _msg: Label
var _pause: PauseMenu


func _ready() -> void:
	night = start_night
	enemy_type_index = start_enemy_type
	run_seed = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	_build_hud()
	_start_night()


# ---------------------------------------------------------------- night flow

func _start_night() -> void:
	var et: EnemyTypeData = content.enemy_types[enemy_type_index]
	runner = NightRunner.new(content, night, run_seed, et)
	prep = PrepBoard.new(content.units)
	prep.level = runner.level()
	prep.changed.connect(_refresh_hud)
	board.prep = prep
	board.runner = runner
	board.sim = null
	board.in_fight = false
	sim = null
	mode = Mode.PREP
	_show_traits = false
	_refresh_hud()


func _start_fight() -> void:
	if prep.held != null:
		prep.cancel()
	if prep.board_count() == 0:
		_flash("Place at least one unit first")
		return
	sim = CombatSim.new(runner.make_setup(prep.placements(), true))
	board.sim = sim
	board.reset_fight_view()
	board.in_fight = true
	mode = Mode.FIGHT
	_tick_acc = 0.0
	_r2_released_in_fight = not Input.is_action_pressed(InputActions.READY_SPEED)
	_refresh_hud()


func _end_fight() -> void:
	runner.finish_fight(sim.result)
	mode = Mode.RESULT
	_result_left = RESULT_SECONDS
	_refresh_hud()


func _after_result() -> void:
	board.in_fight = false
	sim = null
	board.sim = null
	if runner.is_night_over():
		mode = Mode.NIGHT_END
	else:
		mode = Mode.PREP
		prep.level = runner.level()
	_refresh_hud()


# ---------------------------------------------------------------- frame

func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_msg.text = ""
	if _pause.visible:
		return
	match mode:
		Mode.PREP:
			_process_prep(delta)
		Mode.FIGHT:
			_process_fight(delta)
		Mode.RESULT:
			_result_left -= delta
			if _result_left <= 0.0:
				_after_result()
	board.hold_progress = clampf(_hold_time / InputActions.HOLD_SECONDS, 0.0, 1.0) if _hold_action != &"" and not _hold_fired else 0.0


func _process_prep(delta: float) -> void:
	# Holds: Y = sell, R2 = Ready. A hold only counts if it started on this screen.
	if _hold_action != &"":
		if Input.is_action_pressed(_hold_action):
			_hold_time += delta
			if not _hold_fired and _hold_time >= InputActions.HOLD_SECONDS:
				_hold_fired = true
				if _hold_action == InputActions.LOCK_SELL:
					prep.sell()
				elif _hold_action == InputActions.READY_SPEED:
					_hold_action = &""
					_start_fight()
					return
		else:
			if not _hold_fired and _hold_action == InputActions.LOCK_SELL:
				_flash("Shop lock comes with the shop (M2a)")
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
	_side.text = _traits_text() if _show_traits else _fight_side_text()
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


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_last_was_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_last_was_pad = false
	if _pause.visible:
		return
	if event.is_action_pressed(InputActions.PAUSE):
		_pause.open(self)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.VIEW_INFO):
		_show_traits = not _show_traits
		_refresh_hud()
		return
	if event.is_action_pressed(InputActions.UNIT_CARD):
		_show_card = not _show_card
		_refresh_hud()
		return
	match mode:
		Mode.PREP:
			_prep_input(event)
		Mode.FIGHT:
			if event.is_action_pressed(InputActions.READY_SPEED) and _r2_released_in_fight:
				speed = 2 if speed == 1 else 1
				_refresh_hud()
		Mode.RESULT:
			if event.is_action_pressed(InputActions.CONFIRM):
				_after_result()
		Mode.NIGHT_END:
			if event.is_action_pressed(InputActions.CONFIRM):
				run_seed = (run_seed * 1103515245 + 12345) & 0x7FFFFFFF
				_start_night()
			elif event.is_action_pressed(InputActions.CANCEL):
				_start_night()


func _prep_input(event: InputEvent) -> void:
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
		_flash("Reroll comes with the shop (M2a)")
	elif event.is_action_pressed(InputActions.LEVEL_UP):
		_flash("Level Up comes in M2a")
	elif event.is_action_pressed(InputActions.SHOP_CHANCE):
		_flash("Shop chance comes with the shop (M2a)")
	elif event.is_action_pressed(InputActions.LOCK_SELL) or event.is_action_pressed(InputActions.READY_SPEED):
		_hold_action = InputActions.LOCK_SELL if event.is_action_pressed(InputActions.LOCK_SELL) else InputActions.READY_SPEED
		_hold_time = 0.0
		_hold_fired = false
	else:
		for pair: Array in [[InputActions.CURSOR_RIGHT, Hex.Dir.E], [InputActions.CURSOR_LEFT, Hex.Dir.W], [InputActions.CURSOR_UP, Hex.Dir.NE], [InputActions.CURSOR_DOWN, Hex.Dir.SE]]:
			if event.is_action_pressed(pair[0]):
				prep.move_cursor(pair[1])
				_repeat_dir = pair[1]
				_repeat_left = REPEAT_DELAY


func _report(ok: bool) -> void:
	if not ok and prep.last_message != "":
		_flash(prep.last_message)


func _flash(text: String) -> void:
	_msg.text = text
	_message_left = 2.0


## Called by the pause menu.
func apply_options(p_enemy_type: int, p_night: int, new_seed: bool) -> void:
	enemy_type_index = p_enemy_type
	night = p_night
	if new_seed:
		run_seed = (run_seed * 1103515245 + 12345) & 0x7FFFFFFF
	_start_night()


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_top = _make_label(Vector2(20, 8), Vector2(800, 40), 18)
	_side = _make_label(Vector2(820, 58), Vector2(440, 560), 16)
	_side.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend = _make_label(Vector2(820, 690), Vector2(440, 90), 16)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner = _make_label(Vector2(70, 300), Vector2(560, 80), 32)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.7)
	bg.set_content_margin_all(10)
	_banner.add_theme_stylebox_override("normal", bg)
	_msg = _make_label(Vector2(70, 570), Vector2(600, 30), 16)
	_msg.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	_pause = PauseMenu.new()
	_hud.add_child(_pause)
	_pause.visible = false


func _make_label(pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	_hud.add_child(l)
	return l


func _btn(pad: String, key: String) -> String:
	return pad if _last_was_pad else key


func _top_text() -> String:
	var t: String = "Night %d · Fight %d/%d · Castle %d/%d" % [night, mini(runner.fight, runner.normal_fights()), runner.normal_fights(), runner.castle.castle_health, content.config.castle_health]
	t += " · Enemies: %s" % runner.enemy_type.display_name
	if mode == Mode.FIGHT and sim != null:
		t += " · %ds · x%d" % [floori(float(sim.tick) / float(content.config.ticks_per_second)), speed]
		if sim.tick >= content.config.overtime_tick:
			t += " · OVERTIME +50% damage"
	return t


func _refresh_hud() -> void:
	if _top == null or runner == null:
		return
	_top.text = _top_text()
	_banner.text = ""
	_banner.visible = mode == Mode.RESULT or mode == Mode.NIGHT_END
	match mode:
		Mode.PREP:
			var lines: PackedStringArray = PackedStringArray()
			lines.append("Units %d/%d   ·   Lose = −%d castle health" % [prep.board_count(), prep.level, runner.stake()])
			lines.append("")
			lines.append(_panel_text())
			_side.text = "\n".join(lines)
			_legend.text = _legend_text()
		Mode.FIGHT:
			_side.text = _traits_text() if _show_traits else _fight_side_text()
			_legend.text = "%s x2 speed   ·   %s Traits   ·   %s Pause" % [_btn("R2", "C"), _btn("View", "V"), _btn("Start", "Esc")]
		Mode.RESULT:
			var r: FightResult = runner.last_result
			var txt: String = "WIN" if r.won() else ("LOST: time ran out" if r.outcome == FightResult.Outcome.LOSS_TIME else "LOST")
			if not r.won():
				txt += "\nCastle −%d" % runner.last_castle_damage
			_banner.text = txt
			_legend.text = "%s Continue" % _btn("A", "Space")
		Mode.NIGHT_END:
			var head: String = "THE CASTLE FELL" if runner.castle.is_fallen() else "NIGHT %d SURVIVED" % night
			_banner.text = head
			_side.text = "\n".join(runner.log_lines) + "\n\nCastle health left: %d" % runner.castle.castle_health
			_legend.text = "%s Play again (new seed)   ·   %s Same seed   ·   %s Menu" % [_btn("A", "Space"), _btn("B", "Backspace"), _btn("Start", "Esc")]


func _legend_text() -> String:
	var a: String = _btn("A", "Space")
	var ready: String = "Hold %s Ready" % _btn("R2", "C")
	match prep.zone:
		PrepBoard.Zone.SHOP:
			return "%s Recruit   ·   %s Zone   ·   %s   ·   %s Menu" % [a, _btn("L1/R1", "Q/E"), ready, _btn("Start", "Esc")]
		_:
			if prep.held != null:
				return "%s Place   ·   %s Put back   ·   Hold %s Sell   ·   %s" % [a, _btn("B", "Backspace"), _btn("Y", "F"), ready]
			return "%s Pick up   ·   Hold %s Sell   ·   %s Traits   ·   %s" % [a, _btn("Y", "F"), _btn("View", "V"), ready]


func _panel_text() -> String:
	if _show_traits:
		return _traits_text()
	var u: OwnedUnit = prep.held if prep.held != null else prep.unit_under_cursor()
	if u == null:
		return "Next wave: %d enemies (%s)\n%s" % [runner.wave().size(), runner.enemy_type.display_name, runner.enemy_type.style]
	return _unit_text(u.data, u.star)


func _unit_text(d: UnitData, star: int) -> String:
	var s := FightSetup.new()
	s.config = content.config
	s.player = [UnitPlacement.new(d, star, Hex.index(Vector2i(0, 4)))]
	var cu: CombatUnit = CombatSim.new(s).units[0]
	var traits: PackedStringArray = PackedStringArray()
	for t: TraitData in d.traits():
		traits.append(t.display_name)
	var txt: String = "%s  %s\nCost %d · %s\nHealth %d · Attack %d · Armor %d\nAttack speed %.2f · Range %d · Mana %d/%d" % [
		d.display_name, "★".repeat(star), d.cost, ", ".join(traits), cu.max_hp, cu.attack, cu.armor,
		float(cu.attack_speed) / 1000.0, cu.attack_range, cu.mana, cu.max_mana]
	if d.ability != null:
		txt += "\n\n%s: %s" % [d.ability.display_name, d.ability.text]
	if _show_card:
		for t: TraitData in d.traits():
			txt += "\n\n%s: %s" % [t.display_name, t.text]
	return txt


func _traits_text() -> String:
	var counts: Dictionary[StringName, int] = {}
	var seen: Dictionary[StringName, bool] = {}
	var units: Array[UnitData] = []
	if mode == Mode.FIGHT and sim != null:
		for u: CombatUnit in sim.units:
			if u.side == CombatUnit.Team.PLAYER:
				units.append(u.data)
	else:
		for h: int in prep.board:
			units.append(prep.board[h].data)
	for d: UnitData in units:
		if seen.has(d.id):
			continue
		seen[d.id] = true
		for t: TraitData in d.traits():
			counts[t.id] = counts.get(t.id, 0) + 1
	var lines: PackedStringArray = PackedStringArray(["TRAITS (each different unit counts once)"])
	for t: TraitData in content.traits:
		var n: int = counts.get(t.id, 0)
		var on: bool = t.tier_for(n) >= 0
		var steps: PackedStringArray = PackedStringArray()
		for k: int in t.tiers:
			steps.append(str(k))
		lines.append("%s %s  %d  (%s)" % ["●" if on else "○", t.display_name, n, " / ".join(steps)])
		lines.append("   " + t.text)
	return "\n".join(lines)


func _fight_side_text() -> String:
	var mine: int = 0
	var foes: int = 0
	for u: CombatUnit in sim.units:
		if u.alive:
			if u.side == CombatUnit.Team.PLAYER:
				mine += 1
			else:
				foes += 1
	return "Your units: %d\nEnemies: %d\nLose = −%d castle health if this ends now" % [mine, foes, CastleState.loss_damage(night, foes, false)]
