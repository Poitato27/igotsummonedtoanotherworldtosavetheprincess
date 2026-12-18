## The fight board with a fixed camera: the board painting, the bench on the wall along the
## bottom, units, drag and drop, a controller hex cursor, and fight playback from CombatSim.
## Draws no UI panels. Put it full screen behind the screen's panels and call set_board_rect()
## with the free middle area (default: 300 px left, 360 px right, 190 px bottom at 1600x900).
class_name BoardView
extends Control

## Same values as NightState.Zone.
const ZONE_BENCH: int = 0
const ZONE_BOARD: int = 1
const TICKS_PER_SECOND: float = 20.0
const BG := Color(0.118, 0.114, 0.118)
const BOARD_TEX: Texture2D = preload("res://art/board/board.jpg")
const DESIGN_SIZE := Vector2(1600, 900)
const DEFAULT_MARGINS := Vector4(300, 0, 360, 190)   # left, top, right, bottom at 1600x900
## Seconds the sell button (sell_unit: pad Y, keys S / Delete) must be held on a unit to sell it.
const SELL_HOLD: float = 0.5
## Hits on one unit this close together (real seconds) add into one number.
const MERGE_WINDOW: float = 0.3
## Damage this big or more shows as a bigger orange number.
const BIG_HIT: int = 150
## How far apart side by side numbers go when there is no room to stack them up.
const NUMBER_SIDE_STEP: float = 110.0

signal unit_hovered(unit: Variant)   # OwnedUnit, or CombatUnit during fights, or null
signal move_requested(from_zone: int, from_index: int, to_zone: int, to_index: int)
signal sell_requested(zone: int, index: int)
## A pad Y pressed on a unit and let go before the sell hold filled: Y's tap job (lock the shop).
signal sell_tapped
signal fight_finished(result: FightResult)

enum Mode { EMPTY, PREP, FIGHT }

## Turn off to stop the board reading ui_* actions (when a menu over it has focus).
var input_enabled: bool = true
var mode: Mode = Mode.EMPTY
var speed: float = 1.0
## Height of the top HUD bar (at 1600x900; scaled with the view). Damage numbers stay below it.
var top_reserved: float = 70.0

var stage: Node2D          # everything in board-painting pixels
var units_layer: Node2D
var fx_layer: Node2D
var cursor: Node2D

var _board_rect: Rect2 = Rect2()
var _custom_rect: bool = false
# Prep
var _prep_units: Dictionary[String, BoardUnit] = {}   # "b<hex>" / "s<slot>" / "g<hex>"
var _drag: BoardUnit
var _drag_key: String = ""
var _drag_offset: Vector2
var _hover: BoardUnit
# Controller cursor
var _cursor_on: bool = false
var _cursor_zone: int = ZONE_BOARD
var _cursor_index: int = Hex.index(Vector2i(3, 5))
var _held_key: String = ""
# Hold to sell
var _sell_key: String = ""
var _sell_t: float = 0.0
# Fight
var _sim: CombatSim
var _fight_units: Array[BoardUnit] = []
var _ev: int = 0
var _tick_acc: float = 0.0
var _end_wait: float = -1.0
var _finished: bool = false


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	stage = Node2D.new()
	stage.name = "Stage"
	add_child(stage)
	var board := Sprite2D.new()
	board.name = "Painting"
	board.texture = BOARD_TEX
	board.centered = false
	stage.add_child(board)
	cursor = _CursorDraw.new()
	cursor.name = "Cursor"
	(cursor as _CursorDraw).view = self
	stage.add_child(cursor)
	units_layer = Node2D.new()
	units_layer.name = "Units"
	units_layer.y_sort_enabled = true
	stage.add_child(units_layer)
	fx_layer = Node2D.new()
	fx_layer.name = "Fx"
	fx_layer.z_index = 100
	stage.add_child(fx_layer)


func _ready() -> void:
	resized.connect(_fit)
	_fit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)


# ---------------------------------------------------------------- layout

## The free middle area (local coordinates) the field and bench must fit in.
func set_board_rect(r: Rect2) -> void:
	_board_rect = r
	_custom_rect = true
	_fit()


func get_board_rect() -> Rect2:
	return _board_rect


func _fit() -> void:
	if not _custom_rect:
		var k: Vector2 = size / DESIGN_SIZE if size.x > 0.0 else Vector2.ONE
		var m: Vector4 = DEFAULT_MARGINS
		_board_rect = Rect2(m.x * k.x, m.y * k.y, size.x - (m.x + m.z) * k.x, size.y - (m.y + m.w) * k.y)
	var f: Rect2 = BoardGeometry.FOCUS
	var s: float = minf(_board_rect.size.x / f.size.x, _board_rect.size.y / f.size.y)
	s = maxf(s, 0.05)
	stage.scale = Vector2(s, s)
	stage.position = _board_rect.get_center() - f.get_center() * s
	queue_redraw()


## Screen (this control's local) position of a hex center.
func hex_to_screen(hex: int) -> Vector2:
	return stage.position + BoardGeometry.hex_center(hex) * stage.scale.x


## Hex under a local position, or Hex.INVALID.
func screen_to_hex(p: Vector2) -> int:
	return BoardGeometry.hex_at(_to_stage(p))


func bench_to_screen(slot: int) -> Vector2:
	return stage.position + BoardGeometry.bench_center(slot) * stage.scale.x


func screen_to_bench(p: Vector2) -> int:
	return BoardGeometry.bench_at(_to_stage(p))


func _to_stage(p: Vector2) -> Vector2:
	return (p - stage.position) / stage.scale.x


func set_speed(x: float) -> void:
	speed = clampf(x, 0.1, 1000.0)


# ---------------------------------------------------------------- prep

## Shows your board (hex -> OwnedUnit), bench (9 slots, OwnedUnit or null) and the faded
## enemies of the next wave. Call again after every change (NightState.changed).
func show_prep(board: Dictionary, bench: Array, ghosts: Array[UnitPlacement]) -> void:
	_stop_fight()
	mode = Mode.PREP
	var hover_src: Variant = _hover.source if _hover != null else null
	var sell_key: String = _sell_key
	var sell_t: float = _sell_t
	var sell_src: Variant = _prep_units[sell_key].source if _prep_units.has(sell_key) else null
	_clear_units()
	for hex: Variant in board:
		var ou: Object = board[hex] as Object
		if ou != null:
			_add_prep("b%d" % int(hex), ou, BoardGeometry.hex_center(int(hex)))
	for i: int in mini(bench.size(), BoardGeometry.BENCH_SLOTS):
		var ou: Object = bench[i] as Object
		if ou != null:
			_add_prep("s%d" % i, ou, BoardGeometry.bench_center(i))
	for g: UnitPlacement in ghosts:
		if g == null or g.data == null:
			continue
		var bu := BoardUnit.new()
		bu.position = BoardGeometry.hex_center(g.hex)
		units_layer.add_child(bu)
		bu.setup(g, g.data, g.star, true, true)
		_prep_units["g%d" % g.hex] = bu
	_hover = null
	if hover_src != null:
		for bu: BoardUnit in _prep_units.values():
			if bu.source == hover_src:
				_hover = bu
				bu.hovered = true
	# A sell hold carries on if the same unit is still in the same place.
	if sell_src != null and _prep_units.has(sell_key) and _prep_units[sell_key].source == sell_src:
		_sell_key = sell_key
		_sell_t = sell_t
	cursor.queue_redraw()


func _add_prep(key: String, ou: Object, at: Vector2) -> void:
	var bu := BoardUnit.new()
	bu.position = at
	units_layer.add_child(bu)
	var d: UnitData = ou.get("data") as UnitData
	var st: Variant = ou.get("star")
	bu.setup(ou, d, int(st) if st != null else 1, false)
	_prep_units[key] = bu


func _clear_units() -> void:
	_cancel_sell()
	_drag = null
	_drag_key = ""
	_held_key = ""
	_hover = null
	for c: Node in units_layer.get_children():
		units_layer.remove_child(c)
		c.queue_free()
	for c: Node in fx_layer.get_children():
		c.queue_free()
	_prep_units.clear()
	_fight_units.clear()


static func _key_zone(key: String) -> int:
	return ZONE_BOARD if key.begins_with("b") else ZONE_BENCH


static func _key_index(key: String) -> int:
	return int(key.substr(1))


func _key_home(key: String) -> Vector2:
	if key.begins_with("s"):
		return BoardGeometry.bench_center(_key_index(key))
	return BoardGeometry.hex_center(_key_index(key))


## Key of your unit (board or bench) under a local position, or "".
func _mine_at(p: Vector2) -> String:
	var sp: Vector2 = _to_stage(p)
	var best: String = ""
	var best_y: float = -INF
	for key: String in _prep_units:
		if key.begins_with("g"):
			continue
		var bu: BoardUnit = _prep_units[key]
		if _hit(bu, sp) and bu.position.y > best_y:
			best = key
			best_y = bu.position.y
	if best != "":
		return best
	var hex: int = BoardGeometry.hex_at(sp)
	if hex != Hex.INVALID and _prep_units.has("b%d" % hex):
		return "b%d" % hex
	var slot: int = BoardGeometry.bench_at(sp)
	if slot >= 0 and _prep_units.has("s%d" % slot):
		return "s%d" % slot
	return ""


func _hit(bu: BoardUnit, sp: Vector2) -> bool:
	var d: float = bu.depth
	var r := Rect2(bu.position.x - 34.0 * d, bu.position.y - 140.0 * d, 68.0 * d, 150.0 * d)
	return r.has_point(sp)


## Any unit under a local position (prep: also ghosts; fight: the fighters).
func _unit_at(p: Vector2) -> BoardUnit:
	var sp: Vector2 = _to_stage(p)
	var best: BoardUnit
	for c: Node in units_layer.get_children():
		var bu: BoardUnit = c as BoardUnit
		if bu == null or bu.dead or bu == _drag:
			continue
		if _hit(bu, sp) and (best == null or bu.position.y > best.position.y):
			best = bu
	return best


func _set_hover(bu: BoardUnit) -> void:
	if bu == _hover:
		return
	if _hover != null and is_instance_valid(_hover):
		_hover.hovered = false
	_hover = bu
	if bu != null:
		bu.hovered = true
	unit_hovered.emit(bu.source if bu != null else null)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and mode == Mode.PREP:
			var key: String = _mine_at(mb.position)
			if key != "":
				_drag = _prep_units[key]
				_drag_key = key
				_drag.held = true
				_drag.z_index = 40
				_drag_offset = _drag.position - _to_stage(mb.position)
				_drag_offset.y = minf(_drag_offset.y, 0.0)
				_cursor_on = false
				cursor.queue_redraw()
				accept_event()
		elif not mb.pressed and _drag != null:
			_drop(mb.position)
			accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _cursor_on:
			_cursor_on = false
			cursor.queue_redraw()
		if _drag != null:
			_drag.position = _to_stage(mm.position) + _drag_offset
			cursor.queue_redraw()
		else:
			_set_hover(_unit_at(mm.position))


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _drag == null and not _cursor_on:
		_set_hover(null)


## Where a drop at a local position goes: [zone, index], [-1, 0] = sell, [] = nowhere.
func _drop_target(p: Vector2) -> Array[int]:
	var sp: Vector2 = _to_stage(p)
	var slot: int = BoardGeometry.bench_at(sp)
	if slot >= 0:
		return [ZONE_BENCH, slot]
	var hex: int = BoardGeometry.hex_at(sp)
	if hex != Hex.INVALID:
		if Hex.is_player_side(hex):
			return [ZONE_BOARD, hex]
		return []
	if p.y > _board_rect.end.y:
		return [-1, 0]
	return []


func _drop(p: Vector2) -> void:
	var key: String = _drag_key
	var bu: BoardUnit = _drag
	_drag = null
	_drag_key = ""
	bu.held = false
	bu.z_index = 0
	var t: Array[int] = _drop_target(p)
	var home: Vector2 = _key_home(key)
	var tw: Tween = bu.create_tween()
	tw.tween_property(bu, "position", home, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	cursor.queue_redraw()
	if t.is_empty():
		return
	if t[0] == -1:
		sell_requested.emit(_key_zone(key), _key_index(key))
		return
	if t[0] == _key_zone(key) and t[1] == _key_index(key):
		return
	move_requested.emit(_key_zone(key), _key_index(key), t[0], t[1])


# ---------------------------------------------------------------- controller cursor

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or not is_visible_in_tree() or mode != Mode.PREP:
		return
	if event.is_action("sell_unit"):
		# Hold to sell (GDD section 10: hold Y / hold S). A tap does nothing, so a pad Y meant
		# for the shop lock never sells by accident; with no unit to sell, Y goes on to the lock.
		if event.is_pressed() and not event.is_echo():
			var key: String = _sell_target()
			if key != "":
				_sell_key = key
				_sell_t = 0.0
				get_viewport().set_input_as_handled()
		elif event.is_pressed():
			if _sell_key != "":
				get_viewport().set_input_as_handled()
		elif _sell_key != "":
			_cancel_sell()
			get_viewport().set_input_as_handled()
			if event is InputEventJoypadButton:
				sell_tapped.emit()
		return
	var dir := Vector2i.ZERO
	if event.is_action_pressed("ui_left", true):
		dir = Vector2i(-1, 0)
	elif event.is_action_pressed("ui_right", true):
		dir = Vector2i(1, 0)
	elif event.is_action_pressed("ui_up", true):
		dir = Vector2i(0, -1)
	elif event.is_action_pressed("ui_down", true):
		dir = Vector2i(0, 1)
	if dir != Vector2i.ZERO:
		if _cursor_on:
			_move_cursor(dir)
		_cursor_on = true
		_cursor_changed()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		_cursor_on = true
		_cursor_accept()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and _held_key != "":
		_release_held()
		get_viewport().set_input_as_handled()


## Key of the unit the sell button would sell: the one held on the cursor, else the one pointed at.
func _sell_target() -> String:
	var key: String = _held_key
	if key == "" and _hover != null:
		key = _key_of(_hover)
	if key == "" or key.begins_with("g"):
		return ""
	return key


func _update_sell(delta: float) -> void:
	if _sell_key == "":
		return
	var bu: BoardUnit = _prep_units.get(_sell_key)
	if bu == null or not input_enabled or mode != Mode.PREP or _sell_target() != _sell_key:
		_cancel_sell()
		return
	_sell_t += delta
	bu.sell_fill = clampf(_sell_t / SELL_HOLD, 0.0, 1.0)
	if _sell_t >= SELL_HOLD:
		var key: String = _sell_key
		_cancel_sell()
		_release_held()
		sell_requested.emit(_key_zone(key), _key_index(key))


func _cancel_sell() -> void:
	if _sell_key != "":
		var bu: BoardUnit = _prep_units.get(_sell_key)
		if bu != null and is_instance_valid(bu):
			bu.sell_fill = 0.0
	_sell_key = ""
	_sell_t = 0.0


func _key_of(bu: BoardUnit) -> String:
	for key: String in _prep_units:
		if _prep_units[key] == bu:
			return key
	return ""


func _move_cursor(dir: Vector2i) -> void:
	if _cursor_zone == ZONE_BENCH:
		if dir.x != 0:
			_cursor_index = clampi(_cursor_index + dir.x, 0, BoardGeometry.BENCH_SLOTS - 1)
		elif dir.y < 0:
			_cursor_zone = ZONE_BOARD
			_cursor_index = _nearest_hex_in_row(Hex.BACK_ROW, BoardGeometry.bench_center(_cursor_index).x)
		return
	var c: Vector2i = Hex.cell(_cursor_index)
	if dir.x != 0:
		c.x = clampi(c.x + dir.x, 0, Hex.COLS - 1)
		_cursor_index = Hex.index(c)
	elif dir.y > 0 and c.y == Hex.BACK_ROW:
		_cursor_zone = ZONE_BENCH
		var x: float = BoardGeometry.hex_center(_cursor_index).x
		_cursor_index = clampi(roundi((x - BoardGeometry.BENCH_X0) / BoardGeometry.BENCH_STEP), 0, BoardGeometry.BENCH_SLOTS - 1)
	else:
		var row: int = clampi(c.y + dir.y, Hex.PLAYER_FIRST_ROW, Hex.BACK_ROW)
		_cursor_index = _nearest_hex_in_row(row, BoardGeometry.hex_center(_cursor_index).x)


func _nearest_hex_in_row(row: int, x: float) -> int:
	var best: int = Hex.index(Vector2i(0, row))
	for col: int in Hex.COLS:
		var i: int = Hex.index(Vector2i(col, row))
		if absf(BoardGeometry.hex_center(i).x - x) < absf(BoardGeometry.hex_center(best).x - x):
			best = i
	return best


func _cursor_point() -> Vector2:
	if _cursor_zone == ZONE_BENCH:
		return BoardGeometry.bench_center(_cursor_index)
	return BoardGeometry.hex_center(_cursor_index)


func _cursor_key() -> String:
	return ("s%d" if _cursor_zone == ZONE_BENCH else "b%d") % _cursor_index


func _cursor_changed() -> void:
	var key: String = _cursor_key()
	if _held_key != "":
		var bu: BoardUnit = _prep_units.get(_held_key)
		if bu != null:
			bu.position = _cursor_point() + Vector2(0, -18)
	_set_hover(_prep_units.get(key) if key != _held_key else null)
	cursor.queue_redraw()


func _cursor_accept() -> void:
	var key: String = _cursor_key()
	if _held_key == "":
		if _prep_units.has(key):
			_held_key = key
			var bu: BoardUnit = _prep_units[key]
			bu.held = true
			bu.z_index = 40
			bu.position = _cursor_point() + Vector2(0, -18)
		cursor.queue_redraw()
		return
	var from: String = _held_key
	_release_held()
	if from != key:
		move_requested.emit(_key_zone(from), _key_index(from), _cursor_zone, _cursor_index)


func _release_held() -> void:
	if _held_key == "":
		return
	var bu: BoardUnit = _prep_units.get(_held_key)
	if bu != null:
		bu.held = false
		bu.z_index = 0
		bu.position = _key_home(_held_key)
	_held_key = ""
	cursor.queue_redraw()


## Draws the hex cursor and, while dragging, the hex or slot the unit would land on.
class _CursorDraw extends Node2D:
	var view: BoardView

	func _draw() -> void:
		if view.mode != BoardView.Mode.PREP:
			return
		if view._drag != null:
			var sp: Vector2 = view._drag.position
			var hex: int = BoardGeometry.hex_at(sp)
			if hex != Hex.INVALID and Hex.is_player_side(hex):
				_hex(BoardGeometry.hex_center(hex), BoardGeometry.hex_width(Hex.cell(hex).y), Color(1, 0.92, 0.6, 0.9))
			var slot: int = BoardGeometry.bench_at(sp)
			if slot >= 0:
				_slot(BoardGeometry.bench_center(slot), Color(1, 0.92, 0.6, 0.9))
		if not view._cursor_on:
			return
		var col := Color(1.0, 0.86, 0.35) if view._held_key == "" else Color(0.55, 0.9, 1.0)
		if view._cursor_zone == BoardView.ZONE_BENCH:
			_slot(BoardGeometry.bench_center(view._cursor_index), col)
		else:
			var i: int = view._cursor_index
			_hex(BoardGeometry.hex_center(i), BoardGeometry.hex_width(Hex.cell(i).y), col)

	func _hex(c: Vector2, w: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for k: int in 7:
			var a: float = PI / 6.0 + TAU * k / 6.0
			pts.append(c + Vector2(cos(a) * w * 0.56, sin(a) * w * 0.56 * 0.78))
		draw_polyline(pts, Color(0, 0, 0, 0.5), 7.0, true)
		draw_polyline(pts, col, 3.5, true)

	func _slot(c: Vector2, col: Color) -> void:
		var r := Rect2(c.x - 52, c.y - 38, 104, 76)
		draw_rect(r, Color(0, 0, 0, 0.5), false, 7.0)
		draw_rect(r, col, false, 3.5)


# ---------------------------------------------------------------- fight

## Plays a fresh CombatSim (setup.record_events = true) in real time and animates its events.
## Emits fight_finished with sim.result (the same result sim.run() gives) when it ends.
func play_fight(sim: CombatSim) -> void:
	_stop_fight()
	_clear_units()
	mode = Mode.FIGHT
	_sim = sim
	_ev = 0
	_tick_acc = 0.0
	_end_wait = -1.0
	_finished = false
	_add_new_fight_units(false)
	_sync_bars()
	cursor.queue_redraw()


## Makes a BoardUnit for every sim unit that has none yet: all of them at the start, and any the
## sim adds mid-fight (Malgrave's guards) as they come.
func _add_new_fight_units(arrive: bool) -> void:
	if _sim == null:
		return
	for i: int in range(_fight_units.size(), _sim.units.size()):
		var u: CombatUnit = _sim.units[i]
		var bu := BoardUnit.new()
		var hex: int = u.hex if u.hex != Hex.INVALID else u.start_hex
		bu.position = BoardGeometry.hex_center(hex)
		units_layer.add_child(bu)
		bu.setup(u, u.data, u.star, u.side == CombatUnit.Team.ENEMY)
		bu.show_mana = u.max_mana > 0
		_fight_units.append(bu)
		if arrive:
			bu.flash(1.0)
			_anim_burst(i, UnitArt.ring_color(u.data, bu.enemy).lightened(0.3), 0.6)


## Runs the rest of the fight at once (skip button) and finishes.
func skip_fight() -> void:
	if _sim == null or _finished:
		return
	while not _sim.is_over():
		_sim.step()
	_add_new_fight_units(false)
	_ev = _sim.events.size()
	for i: int in _fight_units.size():
		var u: CombatUnit = _sim.units[i]
		var bu: BoardUnit = _fight_units[i]
		bu.position = BoardGeometry.hex_center(u.hex)
		if not u.alive:
			bu.dead = true
			bu.visible = false
	_sync_bars()
	_finish()


func is_fight_running() -> bool:
	return _sim != null and not _finished


func _stop_fight() -> void:
	_sim = null
	_finished = true


func _process(delta: float) -> void:
	if mode == Mode.PREP:
		_update_sell(delta)
	if mode != Mode.FIGHT or _sim == null or _finished:
		return
	if not _sim.is_over():
		_tick_acc += delta * TICKS_PER_SECOND * speed
		var n: int = 0
		while _tick_acc >= 1.0 and not _sim.is_over() and n < 400:
			_sim.step()
			_tick_acc -= 1.0
			n += 1
		_add_new_fight_units(true)
		_consume_events()
		_sync_bars()
		if _sim.is_over():
			_end_wait = 1.0
	else:
		_consume_events()
		_end_wait -= delta * minf(speed, 4.0)
		if _end_wait <= 0.0:
			_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	fight_finished.emit(_sim.result)


func _sync_bars() -> void:
	_add_new_fight_units(true)
	for i: int in _fight_units.size():
		var u: CombatUnit = _sim.units[i]
		var bu: BoardUnit = _fight_units[i]
		bu.hp_ratio = clampf(float(u.hp) / float(maxi(1, u.max_hp)), 0.0, 1.0)
		bu.shield_ratio = float(u.shield) / float(maxi(1, u.max_hp)) if u.shield_until > _sim.tick else 0.0
		bu.mana_ratio = clampf(float(u.mana) / float(maxi(1, u.max_mana)), 0.0, 1.0)


func _dur(seconds: float) -> float:
	return seconds / maxf(speed, 0.1)


func _consume_events() -> void:
	var ev: PackedInt32Array = _sim.events
	while _ev + 4 < ev.size():
		var type: int = ev[_ev + 1]
		var a: int = ev[_ev + 2]
		var b: int = ev[_ev + 3]
		var v: int = ev[_ev + 4]
		_ev += 5
		match type:
			CombatSim.Ev.MOVE:
				_anim_move(a, v, false)
			CombatSim.Ev.JUMP:
				_anim_move(a, v, true)
			CombatSim.Ev.ATTACK:
				_anim_attack(a, b)
			CombatSim.Ev.DAMAGE:
				_anim_damage(a, b)
			CombatSim.Ev.HEAL:
				_anim_number(a, &"heal", b)
			CombatSim.Ev.CAST:
				_anim_cast(a, b)
			CombatSim.Ev.SHIELD:
				_anim_burst(a, Color(0.85, 0.93, 1.0), 0.45)
			CombatSim.Ev.STUN:
				var bu: BoardUnit = _fu(a)
				if bu != null:
					bu.stun_left = _dur(float(b) / TICKS_PER_SECOND)
			CombatSim.Ev.DEATH:
				_anim_death(a)


func _fu(id: int) -> BoardUnit:
	return _fight_units[id] if id >= 0 and id < _fight_units.size() else null


func _anim_move(id: int, to_hex: int, jump: bool) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	var to: Vector2 = BoardGeometry.hex_center(to_hex)
	bu.face(to.x - bu.position.x, to.y - bu.position.y)
	var u: CombatUnit = _sim.units[id]
	var t: float = _dur(float(u.move_ticks) / TICKS_PER_SECOND) * 0.95
	if jump:
		t = _dur(0.35)
	var tw: Tween = bu.create_tween()
	tw.tween_property(bu, "position", to, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if jump:
		var up: Tween = bu.create_tween()
		up.tween_property(bu.body, "position:y", -60.0, t * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		up.tween_property(bu.body, "position:y", 0.0, t * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _anim_attack(id: int, target: int) -> void:
	var bu: BoardUnit = _fu(id)
	var tg: BoardUnit = _fu(target)
	if bu == null or tg == null:
		return
	var d: Vector2 = tg.position - bu.position
	bu.face(d.x, d.y)
	var u: CombatUnit = _sim.units[id]
	var reach: float = 26.0 if not u.is_ranged else 10.0
	var lunge: Vector2 = d.normalized() * reach * bu.depth
	bu.play_sequence(bu.frames.attack, _dur(0.3))
	var tw: Tween = bu.create_tween()
	if bu.frames.attack.size() > 1:
		tw.tween_property(bu.body, "position", -lunge * 0.25, _dur(0.3 * (bu.frames.attack.size() - 1) / bu.frames.attack.size()))
	tw.tween_property(bu.body, "position", lunge, _dur(0.07)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(bu.body, "position", Vector2.ZERO, _dur(0.16)).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	if u.is_ranged:
		_bolt(bu, tg, UnitArt.ring_color(bu.data, bu.enemy))


func _bolt(from: BoardUnit, to: BoardUnit, col: Color) -> void:
	var b := _Bolt.new()
	b.color = col.lightened(0.3)
	b.position = from.position + Vector2(0, from.head_y() * 0.6)
	fx_layer.add_child(b)
	var tw: Tween = b.create_tween()
	tw.tween_property(b, "position", to.position + Vector2(0, to.head_y() * 0.5), _dur(0.22))
	tw.tween_callback(b.queue_free)


func _anim_damage(id: int, amount: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	bu.flash(1.0)
	bu.shake(1.0)
	if bu._pose_left <= 0.0:
		bu.set_pose(bu.frames.hurt, _dur(0.15))
	if amount <= 0:
		_anim_number(id, &"blocked", 0)   # all soaked by a shield
		return
	_anim_number(id, &"damage", amount)


## A number over a unit. Hits of the same kind on one unit within MERGE_WINDOW add into one
## number that pops a little bigger each time; other numbers stack above the live ones (no wrap,
## spacing at least the text height), start above the bar and stars, and stay below the top HUD.
func _anim_number(id: int, kind: StringName, amount: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var live: Array[FloatText] = []
	for n: FloatText in bu.numbers:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			live.append(n)
	bu.numbers = live
	var same: FloatText
	for n: FloatText in live:
		if n.kind == kind:
			same = n   # the newest of this kind
	if same != null and now - same.last_hit_at <= MERGE_WINDOW:
		_merge_number(same, amount, now)
		return
	var ft := FloatText.new()
	ft.kind = kind
	ft.value = amount
	ft.last_hit_at = now
	_style_number(ft)
	ft.life = _dur(0.9) if speed > 1.0 else 0.9
	var limit: float = _number_top_limit()
	var h: float = ft.max_height()
	# Home: just above the stars over the health bar, but never so high the text gets under the
	# top HUD (the back rows' bars sit right under it).
	var home: float = maxf(bu.position.y + bu.head_y() - 8.0 * bu.depth - 2.0 * 5.5 * bu.depth - 6.0, limit + h)
	var x: float = bu.position.x
	var y: float = home
	for n: FloatText in live:
		if absf(n.position.x - x) < 1.0:
			y = minf(y, n.position.y - n.max_height() - 4.0)
	if y - h < limit:
		# No room above: add into the number of this kind already up, or put it beside the stack.
		if same != null:
			_merge_number(same, amount, now)
			return
		y = home
		for dx: float in [-NUMBER_SIDE_STEP, NUMBER_SIDE_STEP, -2.0 * NUMBER_SIDE_STEP, 2.0 * NUMBER_SIDE_STEP]:
			var used: bool = false
			for n: FloatText in live:
				used = used or absf(n.position.x - (bu.position.x + dx)) < 1.0
			if not used:
				x = bu.position.x + dx
				break
	# Rise only as far as the room under the top HUD allows.
	ft.rise = clampf(y - h - limit, 0.0, ft.rise)
	ft.position = Vector2(x, y)
	fx_layer.add_child(ft)
	bu.numbers.append(ft)


func _merge_number(ft: FloatText, amount: int, now: float) -> void:
	ft.value += amount
	_style_number(ft)
	ft.bump(ft.text, now)


func _style_number(ft: FloatText) -> void:
	match ft.kind:
		&"blocked":
			ft.text = "Blocked"
			ft.color = Color(0.86, 0.88, 0.92)
			ft.size = 26
		&"heal":
			ft.text = "+%d" % ft.value
			ft.color = Color(0.45, 0.95, 0.4)
			ft.size = 30
		_:
			ft.text = str(ft.value)
			var big: bool = ft.value >= BIG_HIT
			ft.color = Color(1.0, 0.72, 0.25) if big else Color(1, 1, 1)
			ft.size = 46 if big else 36


## The highest a number's top may go, in board-painting (stage) pixels: just under the top HUD bar.
func _number_top_limit() -> float:
	var k: float = size.y / DESIGN_SIZE.y if size.y > 0.0 else 1.0
	return (top_reserved * k + 6.0 - stage.position.y) / maxf(stage.scale.y, 0.01)


func _anim_cast(id: int, _target: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	bu.play_sequence(bu.frames.cast, _dur(0.4))
	bu.flash(0.55)
	_anim_burst(id, UnitArt.ring_color(bu.data, bu.enemy).lightened(0.25), 0.45)


func _anim_burst(id: int, col: Color, life: float) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	var b := FloatText.Burst.new()
	b.color = col
	b.life = _dur(life)
	b.radius = 70.0 * bu.depth
	b.position = bu.position
	fx_layer.add_child(b)


func _anim_death(id: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	bu.dead = true
	bu.queue_redraw()
	if _hover == bu:
		_set_hover(null)
	var tw: Tween = bu.create_tween()
	tw.tween_property(bu, "modulate:a", 0.0, _dur(0.6))
	tw.parallel().tween_property(bu.body, "position:y", 8.0, _dur(0.6))


class _Bolt extends Node2D:
	var color: Color = Color.WHITE

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 15.0, Color(color, 0.22))
		draw_circle(Vector2.ZERO, 9.0, Color(color, 0.5))
		draw_circle(Vector2.ZERO, 5.0, Color(1, 1, 0.95))
