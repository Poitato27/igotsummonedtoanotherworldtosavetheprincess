## The fight board with a fixed camera: the board painting, the bench on the wall along the
## bottom, units, drag and drop, a controller hex cursor, and fight playback from CombatSim.
## Draws no UI panels. Put it full screen behind the screen's panels and call set_board_rect()
## with the free middle area (default: 300 px left, 360 px right, 175 px bottom at 1600x900; the
## top HUD height, top_reserved, is kept clear of the back enemy row's bars).
class_name BoardView
extends Control

## Same values as NightState.Zone.
const ZONE_BENCH: int = 0
const ZONE_BOARD: int = 1
const TICKS_PER_SECOND: float = 20.0
const BG := Color(0.118, 0.114, 0.118)
const BOARD_TEX: Texture2D = preload("res://art/board/board.jpg")
const DESIGN_SIZE := Vector2(1600, 900)
const DEFAULT_MARGINS := Vector4(300, 0, 360, 175)   # left, top, right, bottom at 1600x900
## Seconds the sell button (sell_unit: pad Y, keys S / Delete) must be held on a unit to sell it.
const SELL_HOLD: float = 0.5
## Hits on one unit this close together (real seconds) add into one number.
const MERGE_WINDOW: float = 0.3
## Damage this big or more shows as a bigger orange number.
const BIG_HIT: int = 150
## How far apart side by side numbers go when there is no room to stack them up.
const NUMBER_SIDE_STEP: float = 110.0
## Highest painting y that must stay below the top HUD: the star marks over the back enemy row.
const HUD_CLEAR_Y: float = 22.0
## Bench units stand this much lower on the wall (painting pixels), clear of the front hex row.
const BENCH_UNIT_DY: float = 40.0
## Real seconds the fight pauses on a big hit, and on the last kill.
const HITSTOP: float = 0.07
const LAST_KILL_HOLD: float = 0.18
## The wild animals drop no helmet when they fall.
const NO_HELMET: Array[StringName] = [&"wolf", &"boar", &"bear"]

signal unit_hovered(unit: Variant)   # OwnedUnit, or CombatUnit during fights, or null
signal move_requested(from_zone: int, from_index: int, to_zone: int, to_index: int)
signal sell_requested(zone: int, index: int)
## A pad Y pressed on a unit and let go before the sell hold filled: Y's tap job (lock the shop).
signal sell_tapped
signal fight_finished(result: FightResult)
## Mouse drag of one of your units started: the unit (OwnedUnit) and what selling it gives back.
## BoardView draws the "Sell for N gold" area over the shop row itself; these are for screens
## that want to change the shelf too.
signal drag_started(unit: Variant, sell_price: int)
signal drag_ended
## Three copies merged and this unit (OwnedUnit) went up to `star` (for a toast or a sound).
signal star_up(unit: Variant, star: int)
## Gear (gear_pick on): a click, or the cursor's accept, chose one of your units (zone, index), or a
## spot with none (-1, -1).
signal unit_picked(zone: int, index: int)
## The pad's cursor went right past the board's right edge on one of your units (on to the unit sheet).
signal cursor_off_right
## A unit cast her spell for the first time in this fight (fight barks, FightBarks).
signal first_cast(unit: BoardUnit)

enum Mode { EMPTY, PREP, FIGHT }

## Turn off to stop the board reading ui_* actions (when a menu over it has focus).
var input_enabled: bool = true
## Gear: while on, a click or the cursor's accept picks a unit for a piece instead of picking the
## unit up (the night screen turns it on while a piece is held, and for "Who gets it?").
var gear_pick: bool = false
## Gear: your units (OwnedUnit) that get a soft gold ring under their feet (good wearers for a piece).
var gear_rings: Array = []:
	set(v):
		gear_rings = v
		if cursor != null:
			cursor.queue_redraw()
## Gear: the chest is full, so a sold unit's piece melts (the sell area says so).
var chest_full: bool = false
var mode: Mode = Mode.EMPTY
var speed: float = 1.0
## Height of the top HUD bar (at 1600x900; scaled with the view). The board fits below it so the
## back enemy row's bars and stars stay clear, and damage numbers stay below it.
var top_reserved: float = 70.0:
	set(v):
		top_reserved = v
		if stage != null:
			_fit()

var stage: Node2D          # everything in board-painting pixels
var units_layer: Node2D
var fx_layer: Node2D
var cursor: Node2D
var sell_zone: Control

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
## Bench slots in use (9, or 10 from castle level 2): set by show_prep().
var _sim: CombatSim
var _fight_units: Array[BoardUnit] = []
var _ev: int = 0
var _tick_acc: float = 0.0
var _end_wait: float = -1.0
var _finished: bool = false
var _hold: float = 0.0
var _fight_no: int = 0
## target id -> attacker id of an attack this tick (its hit lands when the swing or shot does)
var _pending: Dictionary[int, int] = {}
## unit id -> who hit it last (deaths fall away from them)
var _last_src: Dictionary[int, int] = {}
var _cast_look: BoardFx.Look
var _cheered: bool = false
var _cast_once: Dictionary = {}   # fight unit id -> true once she has cast this fight
# Star-ups: source -> Time msec it started (the pop carries on through rebuilds)
var _star_ups: Dictionary = {}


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
	sell_zone = _SellZone.new()
	sell_zone.name = "SellZone"
	(sell_zone as _SellZone).view = self
	sell_zone.z_index = 200
	sell_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_zone.visible = false
	add_child(sell_zone)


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
	# The back enemy row's bars and stars must stay below the top HUD bar.
	var hud_y: float = maxf(_board_rect.position.y, _hud_bottom())
	var room: float = _board_rect.end.y - hud_y
	s = minf(s, room / (f.end.y - HUD_CLEAR_Y))
	s = maxf(s, 0.05)
	stage.scale = Vector2(s, s)
	stage.position = _board_rect.get_center() - f.get_center() * s
	var top_now: float = stage.position.y + HUD_CLEAR_Y * s
	if top_now < hud_y:
		stage.position.y += hud_y - top_now
	if sell_zone != null:
		sell_zone.position = Vector2(_board_rect.position.x, _board_rect.end.y + 6.0)
		sell_zone.size = Vector2(_board_rect.size.x, maxf(40.0, size.y - _board_rect.end.y - 12.0))
	queue_redraw()


## Bottom of the top HUD bar in this control's space (top_reserved, scaled with the view).
func _hud_bottom() -> float:
	var k: float = size.y / DESIGN_SIZE.y if size.y > 0.0 else 1.0
	return top_reserved * k + 4.0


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

## Shows your board (hex -> OwnedUnit), bench (run.bench: 9 slots, 10 from castle level 2; OwnedUnit
## or null) and the faded enemies of the next wave. Call again after every change (NightState.changed).
## Units still there are kept (moved, re-starred), not made again (R1-PERF-C26).
func show_prep(board: Dictionary, bench: Array, ghosts: Array[UnitPlacement]) -> void:
	_stop_fight()
	var was_fight: bool = mode != Mode.PREP
	mode = Mode.PREP
	BoardGeometry.set_bench_slots(bench.size())
	var hover_src: Variant = _hover.source if _hover != null else null
	var sell_key: String = _sell_key
	var sell_t: float = _sell_t
	var sell_src: Variant = _prep_units[sell_key].source if _prep_units.has(sell_key) else null
	var before: Dictionary = {}   # source -> [star, position, unit id]
	# Units that can be used again: yours by OwnedUnit, ghosts by hex + body + star.
	var keep_mine: Dictionary = {}
	var keep_ghosts: Dictionary = {}
	for key: String in _prep_units:
		var old: BoardUnit = _prep_units[key]
		if not key.begins_with("g") and old.source != null and old.data != null:
			before[old.source] = [old.star, old.position, old.data.id]
			if not was_fight and not old.dead:
				keep_mine[old.source] = old
		elif key.begins_with("g") and not was_fight:
			keep_ghosts[key] = old
	_clear_units(false, keep_mine.values() + keep_ghosts.values())
	var made: Array[BoardUnit] = []
	for hex: Variant in board:
		var ou: Object = board[hex] as Object
		if ou != null:
			_place_prep("b%d" % int(hex), ou, BoardGeometry.hex_center(int(hex)), keep_mine, made)
	for i: int in mini(bench.size(), BoardGeometry.bench_slots):
		var ou: Object = bench[i] as Object
		if ou != null:
			_place_prep("s%d" % i, ou, _key_home("s%d" % i), keep_mine, made)
	for g: UnitPlacement in ghosts:
		if g == null or g.data == null:
			continue
		var gkey: String = "g%d" % g.hex
		var old_g: BoardUnit = keep_ghosts.get(gkey)
		if old_g != null and old_g.data == g.data and old_g.star == g.star:
			keep_ghosts.erase(gkey)
			old_g.source = g
			old_g.reuse(g.star, false)
			old_g.position = BoardGeometry.hex_center(g.hex)
			_prep_units[gkey] = old_g
			continue
		var bu := BoardUnit.new()
		bu.position = BoardGeometry.hex_center(g.hex)
		units_layer.add_child(bu)
		bu.setup(g, g.data, g.star, true, true)
		_prep_units[gkey] = bu
	# Whatever was not used again goes.
	for bu: BoardUnit in keep_mine.values() + keep_ghosts.values():
		if is_instance_valid(bu):
			units_layer.remove_child(bu)
			bu.queue_free()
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
		_prep_units[sell_key].sell_fill = clampf(sell_t / SELL_HOLD, 0.0, 1.0)
	_find_star_ups(before, made)
	cursor.queue_redraw()


## One of your units at a key: the same BoardUnit as before when it is still there, else a new one.
func _place_prep(key: String, ou: Object, at: Vector2, keep: Dictionary, made: Array[BoardUnit]) -> void:
	var old: BoardUnit = keep.get(ou)
	var d: UnitData = ou.get("data") as UnitData
	var st: Variant = ou.get("star")
	if old != null and old.data == d:
		keep.erase(ou)
		old.reuse(int(st) if st != null else 1, key.begins_with("s"))
		old.position = at
		_prep_units[key] = old
		return
	_add_prep(key, ou, at)
	made.append(_prep_units[key])


## A unit whose star went up since the last show_prep (same OwnedUnit, more stars; or a new one with
## more stars where copies of it vanished) gets the star-up moment; the vanished copies fly into it.
func _find_star_ups(before: Dictionary, made: Array[BoardUnit] = []) -> void:
	var now: Dictionary = {}
	for key: String in _prep_units:
		if not key.begins_with("g"):
			now[_prep_units[key].source] = true
	for key: String in _prep_units:
		if key.begins_with("g"):
			continue
		var bu: BoardUnit = _prep_units[key]
		var froms: Array[Vector2] = []
		for src: Variant in before:
			if not now.has(src) and before[src][2] == bu.data.id and int(before[src][0]) < bu.star:
				froms.append(before[src][1])
		if before.has(bu.source):
			if bu.star > int(before[bu.source][0]):
				play_star_up(bu, froms)
		elif bu.star >= 2 and not froms.is_empty():
			play_star_up(bu, froms)
		elif _star_ups.has(bu.source) and made.has(bu):
			# Made again in the middle of its star-up: carry the pop on.
			var age: float = (Time.get_ticks_msec() - int(_star_ups[bu.source])) / 1000.0
			if age < 2.0:
				bu.star_pop_t = maxf(0.0, age - 0.35)
			else:
				_star_ups.erase(bu.source)


## The star-up moment on one of your units: the merged copies fly in from `froms` (board painting
## points), a gold flash and a star stamp, and the stars pop in one by one while she hops.
func play_star_up(bu: BoardUnit, froms: Array[Vector2] = []) -> void:
	if bu == null:
		return
	_star_ups[bu.source] = Time.get_ticks_msec()
	bu.star_pop_t = 0.0
	var land: float = 0.0
	for f: Vector2 in froms:
		var m := BoardFx.Merge.new()
		m.from = f + Vector2(0, -50.0 * BoardGeometry.depth_scale(f))
		m.to = bu.position + bu.chest()
		m.life = 0.35
		m.position = m.from
		fx_layer.add_child(m)
		land = 0.35
	var src: Variant = bu.source
	_later(land, func() -> void: _star_up_land(src))
	star_up.emit(bu.source, bu.star)
	AudioDirector.cue(&"star_up")


func _star_up_land(src: Variant) -> void:
	for key: String in _prep_units:
		var bu: BoardUnit = _prep_units[key]
		if bu.source == src and not key.begins_with("g"):
			bu.star_up()
			var b := BoardFx.StarBurst.new()
			b.life = 1.1
			b.stars = bu.star
			b.height = -bu.head_y()
			b.position = bu.position
			fx_layer.add_child(b)
			return


## Calls f after `seconds` real seconds (now when seconds <= 0).
func _later(seconds: float, f: Callable) -> void:
	if seconds <= 0.0 or not is_inside_tree():
		f.call()
		return
	var tw: Tween = fx_layer.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(f)


func _add_prep(key: String, ou: Object, at: Vector2) -> void:
	var bu := BoardUnit.new()
	bu.position = at
	bu.on_bench = key.begins_with("s")
	units_layer.add_child(bu)
	var d: UnitData = ou.get("data") as UnitData
	var st: Variant = ou.get("star")
	bu.setup(ou, d, int(st) if st != null else 1, false)
	_prep_units[key] = bu


## Takes every unit off the board, except those in `keep` (show_prep places them again).
func _clear_units(clear_fx: bool = true, keep: Array = []) -> void:
	_cancel_sell()
	if _drag != null and sell_zone != null:
		_end_drag_zone()
	_drag = null
	_drag_key = ""
	_held_key = ""
	_hover = null
	for c: Node in units_layer.get_children():
		if keep.has(c):
			continue
		units_layer.remove_child(c)
		c.queue_free()
	if clear_fx:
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
		return BoardGeometry.bench_center(_key_index(key)) + Vector2(0, BENCH_UNIT_DY)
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
	var d: float = bu.depth * bu.size_factor()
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
		if mb.pressed and mode == Mode.PREP and gear_pick:
			var pk: String = _mine_at(mb.position)
			if pk != "":
				unit_picked.emit(_key_zone(pk), _key_index(pk))
			else:
				unit_picked.emit(-1, -1)
			accept_event()
			return
		if mb.pressed and mode == Mode.PREP:
			var key: String = _mine_at(mb.position)
			if key != "":
				_drag = _prep_units[key]
				_drag_key = key
				_drag.held = true
				_drag.z_index = 300   # above the sell area
				_drag_offset = _drag.position - _to_stage(mb.position)
				_drag_offset.y = minf(_drag_offset.y, 0.0)
				_cursor_on = false
				cursor.queue_redraw()
				sell_zone.visible = true
				(sell_zone as _SellZone).price = sell_price(_drag.source)
				(sell_zone as _SellZone).note = sell_gear_note(_drag.source, chest_full)
				(sell_zone as _SellZone).armed = false
				sell_zone.queue_redraw()
				drag_started.emit(_drag.source, sell_price(_drag.source))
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
			var t: Array[int] = _drop_target(mm.position)
			var armed: bool = t.size() == 2 and t[0] == -1
			if armed != (sell_zone as _SellZone).armed:
				(sell_zone as _SellZone).armed = armed
				sell_zone.queue_redraw()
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


## Your unit under a point on the screen (a gear token dropped there): [zone, index], or [] for none.
func mine_at_global(gp: Vector2) -> Array[int]:
	if mode != Mode.PREP:
		return []
	var key: String = _mine_at(get_global_transform_with_canvas().affine_inverse() * gp)
	if key == "":
		return []
	return [_key_zone(key), _key_index(key)]


## The sell area's second line for a unit that wears gear: "Her gear goes to the chest.", or "" for none.
static func sell_gear_note(unit: Variant, full: bool) -> String:
	var o: Object = unit as Object
	if o == null or not (o.get("gear") is StringName) or o.get("gear") == &"":
		return ""
	if full:
		return "Her gear melts down for %d gold." % CastleGear.MELT_GOLD
	return "Her gear goes to the chest."


## What selling a unit gives back (OwnedUnit.paid), or 0.
static func sell_price(unit: Variant) -> int:
	var o: Object = unit as Object
	if o == null:
		return 0
	var v: Variant = o.get("paid")
	return int(v) if v != null else 0


func _end_drag_zone() -> void:
	if sell_zone.visible:
		sell_zone.visible = false
		drag_ended.emit()


func _drop(p: Vector2) -> void:
	var key: String = _drag_key
	var bu: BoardUnit = _drag
	_drag = null
	_drag_key = ""
	_end_drag_zone()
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
			_cursor_index = clampi(_cursor_index + dir.x, 0, BoardGeometry.bench_slots - 1)
		elif dir.y < 0:
			_cursor_zone = ZONE_BOARD
			_cursor_index = _nearest_hex_in_row(Hex.BACK_ROW, BoardGeometry.bench_center(_cursor_index).x)
		return
	var c: Vector2i = Hex.cell(_cursor_index)
	if dir.x > 0 and c.x == Hex.COLS - 1 and Hex.is_player_side(_cursor_index) and _prep_units.has(_cursor_key()):
		cursor_off_right.emit()
		return
	if dir.x != 0:
		c.x = clampi(c.x + dir.x, 0, Hex.COLS - 1)
		_cursor_index = Hex.index(c)
	elif dir.y > 0 and c.y == Hex.BACK_ROW:
		_cursor_zone = ZONE_BENCH
		var x: float = BoardGeometry.hex_center(_cursor_index).x
		_cursor_index = clampi(roundi((x - BoardGeometry.BENCH_X0) / BoardGeometry.bench_step()), 0, BoardGeometry.bench_slots - 1)
	else:
		# The enemy half too, to point at the next wave's previews (look only: nothing drops there).
		var row: int = clampi(c.y + dir.y, 0, Hex.BACK_ROW)
		_cursor_index = _nearest_hex_in_row(row, BoardGeometry.hex_center(_cursor_index).x)


## The pad's L1 / R1 stops: puts the hex cursor on the bench (its first slot) or the board (your front
## row's middle) and lets the board read the stick.
func cursor_to(zone: int) -> void:
	input_enabled = true
	_cursor_on = true
	_cursor_zone = zone
	_cursor_index = 0 if zone == ZONE_BENCH else Hex.index(Vector2i(3, Hex.PLAYER_FIRST_ROW))
	_cursor_changed()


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
	if _cursor_zone == ZONE_BENCH:
		return "s%d" % _cursor_index
	return ("b%d" if Hex.is_player_side(_cursor_index) else "g%d") % _cursor_index


## The cursor is on the enemy half (look only).
func _cursor_on_foes() -> bool:
	return _cursor_zone == ZONE_BOARD and not Hex.is_player_side(_cursor_index)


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
	if _cursor_on_foes():
		return   # enemy previews can be looked at, not picked up, and nothing drops there
	if gear_pick:
		if _prep_units.has(key):
			unit_picked.emit(_key_zone(key), _key_index(key))
		else:
			unit_picked.emit(-1, -1)
		return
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
		for key: String in view._prep_units:
			var bu: BoardUnit = view._prep_units[key]
			if bu != null and not bu.ghost and view.gear_rings.has(bu.source):
				_ring(bu.position, bu.on_bench)
		if not view._cursor_on:
			return
		var col := Color(1.0, 0.86, 0.35) if view._held_key == "" else Color(0.55, 0.9, 1.0)
		if view._cursor_on_foes():
			col = Color(1.0, 0.45, 0.35)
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

	## A soft gold ring under a unit's feet ("Who gets it?": she suits the piece).
	func _ring(c: Vector2, benched: bool) -> void:
		var rx: float = 46.0 * (BoardGeometry.bench_squeeze() if benched else 1.0)
		var pts := PackedVector2Array()
		for k: int in 33:
			var a: float = TAU * k / 32.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * rx * 0.36))
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.3, 0.22))
		draw_polyline(pts, Color(0, 0, 0, 0.4), 6.0, true)
		draw_polyline(pts, Color(1.0, 0.84, 0.36, 0.95), 3.0, true)

	func _slot(c: Vector2, col: Color) -> void:
		var hw: float = 52.0 * BoardGeometry.bench_squeeze()
		var r := Rect2(c.x - hw, c.y - 38, hw * 2.0, 76)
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
	_hold = 0.0
	_fight_no += 1
	_pending.clear()
	_last_src.clear()
	_cast_look = null
	_cheered = false
	_cast_once.clear()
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
		else:
			bu.settle()
	_sync_bars()
	_cheer_winners(0.0)
	_finish()


## A short spoken line over a unit (a fight bark). Seconds scale with the fight speed only down to 1.8 s,
## so it can always be read.
func say(bu: BoardUnit, text: String, seconds: float = 2.6) -> BarkBubble:
	if bu == null or not is_instance_valid(bu) or text == "":
		return null
	var b := BarkBubble.new()
	b.text = text
	b.target = bu
	b.life = maxf(1.8, seconds / maxf(1.0, speed * 0.75))
	fx_layer.add_child(b)
	return b


## Your units still standing in the fight that just ran (or runs), for barks after a win.
func living_allies() -> Array[BoardUnit]:
	var out: Array[BoardUnit] = []
	if _sim == null:
		return out
	for i: int in mini(_fight_units.size(), _sim.units.size()):
		var u: CombatUnit = _sim.units[i]
		var bu: BoardUnit = _fight_units[i]
		if u.alive and u.side == CombatUnit.Team.PLAYER and bu != null and is_instance_valid(bu) and not bu.dead:
			out.append(bu)
	return out


## A won fight: your units still standing do a short cheer hop (R1-HUD-A10), a little out of step.
func _cheer_winners(delay: float) -> void:
	if _cheered or _sim == null or _sim.result == null or not _sim.result.won():
		return
	_cheered = true
	for i: int in _fight_units.size():
		var u: CombatUnit = _sim.units[i]
		var bu: BoardUnit = _fight_units[i]
		if u.alive and u.side == CombatUnit.Team.PLAYER and not bu.dead:
			bu.cheer(delay + randf() * 0.18)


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
	if _hold > 0.0:
		# Hit pause: the fight clock stops for a moment (the sim itself is untouched).
		_hold -= delta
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
			_end_wait = maxf(_end_wait, 1.0)
			_cheer_winners(0.5)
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
				_anim_damage(a, b, v)
			CombatSim.Ev.HEAL:
				_anim_heal(a, b)
			CombatSim.Ev.CAST:
				_anim_cast(a, b)
			CombatSim.Ev.SHIELD:
				_anim_shield(a)
			CombatSim.Ev.STUN:
				var bu: BoardUnit = _fu(a)
				if bu != null:
					bu.stun_left = _dur(float(b) / TICKS_PER_SECOND)
			CombatSim.Ev.DEATH:
				_anim_death(a)
			CombatSim.Ev.GEAR:
				var gu: BoardUnit = _fu(a)
				if gu != null:
					gu.gear_pulse = 1.0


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
	bu.attack_juice(d.x, _dur(0.42))
	var tw: Tween = bu.create_tween()
	if bu.frames.attack.size() > 1:
		tw.tween_property(bu.body, "position", -lunge * 0.25, _dur(0.3 * (bu.frames.attack.size() - 1) / bu.frames.attack.size()))
	tw.tween_property(bu.body, "position", lunge, _dur(0.07)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(bu.body, "position", Vector2.ZERO, _dur(0.16)).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_pending[target] = id
	var lk: BoardFx.Look = BoardFx.look_for_attack(bu.data, bu.frames, bu.enemy)
	if u.is_ranged:
		if lk.shot == BoardFx.Shot.NONE:
			lk = BoardFx.look_for_kind(&"arrow")
		_later(_release_time(bu), _shoot.bind(_fight_no, id, target, lk, func() -> void: pass))
	elif lk.slash:
		_later(_release_time(bu), _melee_cut.bind(_fight_no, id, target, lk))


## A melee unit's fire or frost cut (Astrid's ice sword, Sera's flame sword): a colored slash and a
## small burst of flame or frost on the target as the blow lands.
func _melee_cut(fight: int, from_id: int, to_id: int, lk: BoardFx.Look) -> void:
	var a: BoardUnit = _fu(from_id)
	var t: BoardUnit = _fu(to_id)
	if fight != _fight_no or t == null or not is_instance_valid(t) or a == null or not is_instance_valid(a):
		return
	var sl := BoardFx.Slash.new()
	sl.color = lk.color
	sl.dir = (t.position - a.position).normalized()
	sl.size = t.depth
	sl.life = _dur(0.26)
	sl.position = t.position + t.chest()
	fx_layer.add_child(sl)
	var l := BoardFx.Land.new()
	l.kind = lk.impact
	l.color = lk.color
	l.radius = 30.0 * t.depth
	l.height = -t.head_y()
	l.life = _dur(0.45)
	l.position = t.position
	fx_layer.add_child(l)


## Seconds from the start of an attack to the swing landing or the shot leaving the hand (the last
## attack pose, whose frames.json hand spot the shot starts from).
func _release_time(bu: BoardUnit) -> float:
	var n: int = maxi(1, bu.frames.attack.size())
	return _dur(0.3 * float(n - 1) / n + 0.05)


## The same for a spell: its cast poses play over 0.4 s.
func _cast_release_time(bu: BoardUnit) -> float:
	var n: int = maxi(1, bu.frames.cast.size())
	return _dur(0.4 * float(n - 1) / n + 0.04)


## Shoots a projectile of a look from one fighter to another; `then` runs when it lands.
func _shoot(fight: int, from_id: int, to_id: int, lk: BoardFx.Look, then: Callable) -> void:
	var a: BoardUnit = _fu(from_id)
	var b: BoardUnit = _fu(to_id)
	if fight != _fight_no or a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b):
		return
	var pr := BoardFx.Projectile.new()
	pr.shot = lk.shot if lk.shot != BoardFx.Shot.NONE else BoardFx.Shot.ARROW
	pr.color = lk.color
	pr.from = a.position + a.hand_point()
	pr.to = b.position + b.chest()
	pr.size = clampf((a.depth + b.depth) * 0.5, 0.6, 1.2)
	pr.life = _dur(clampf(pr.from.distance_to(pr.to) / 1400.0, 0.12, 0.32))
	pr.on_hit = func() -> void:
		_impact(fight, to_id, from_id, lk.color.lightened(0.2), false)
		then.call()
	fx_layer.add_child(pr)


## A blow landing on a unit: a spark where it hits, a short knock back, the white flash and shake.
func _impact(fight: int, id: int, from_id: int, col: Color, big: bool) -> void:
	var bu: BoardUnit = _fu(id)
	if fight != _fight_no or bu == null or not is_instance_valid(bu):
		return
	var from: BoardUnit = _fu(from_id)
	var away := Vector2(0, -1)
	if from != null and is_instance_valid(from) and from != bu:
		away = (bu.position - from.position).normalized()
	bu.flash(1.0)
	bu.shake(1.0 if not big else 1.4)
	var shot: bool = _sim != null and from_id >= 0 and from_id < _sim.units.size() and _sim.units[from_id].is_ranged
	AudioDirector.cue(&"hit_shot" if shot else &"hit_melee")
	bu.knock = away * (7.0 if not big else 13.0) * bu.depth
	if not bu.dead and bu._pose_left <= 0.0:
		bu.set_pose(bu.frames.hurt, _dur(0.15))
	var sp := BoardFx.Spark.new()
	sp.color = col
	sp.dir = away
	sp.size = bu.depth * (1.0 if not big else 1.5)
	sp.life = 0.22 if not big else 0.32
	sp.position = bu.position + bu.chest() - away * 14.0 * bu.depth
	fx_layer.add_child(sp)


## A damage event. src: who dealt it (-1: a burn). A hit from a plain attack lands with the swing
## or the shot; spells and burns land at once.
func _anim_damage(id: int, amount: int, src: int = -2) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	if src >= 0:
		_last_src[id] = src
	var big: bool = amount >= BIG_HIT
	var from_attack: bool = src >= 0 and _pending.get(id, -1) == src
	if from_attack:
		_pending.erase(id)
	var attacker: BoardUnit = _fu(src)
	if from_attack and attacker != null and _sim != null and src < _sim.units.size() and _sim.units[src].is_ranged:
		pass   # the projectile's landing shows the hit
	elif from_attack and attacker != null:
		_later(_release_time(attacker), _impact.bind(_fight_no, id, src, Color(1.0, 0.93, 0.75), big))
	elif src == -1:
		bu.flash(0.6)   # a burn: just a flicker
	elif src == -2:
		bu.flash(1.0)
		bu.shake(1.0)
	else:
		_impact(_fight_no, id, src, Color(1.0, 0.85, 0.55), big)
	if big and src >= 0 and is_fight_running():
		_hold = maxf(_hold, HITSTOP / maxf(1.0, speed))
	if amount <= 0:
		_anim_number(id, &"blocked", 0)   # all soaked by a shield
		return
	_anim_number(id, &"damage", amount)


func _anim_heal(id: int, amount: int) -> void:
	_anim_number(id, &"heal", amount)
	AudioDirector.cue(&"heal")
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	var lk: BoardFx.Look = _cast_look
	var l := BoardFx.Land.new()
	l.kind = lk.impact if lk != null and lk.impact in [BoardFx.Impact.HOLY, BoardFx.Impact.NATURE] else BoardFx.Impact.HOLY
	l.color = lk.color if lk != null else BoardFx.HOLY
	l.radius = 46.0 * bu.depth
	l.height = -bu.head_y()
	l.life = _dur(0.7)
	l.position = bu.position
	fx_layer.add_child(l)


func _anim_shield(id: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	var l := BoardFx.Land.new()
	l.kind = BoardFx.Impact.SHIELD
	l.color = _cast_look.color if _cast_look != null and _cast_look.impact == BoardFx.Impact.SHIELD else Color(0.75, 0.88, 1.0)
	if _cast_look != null and _cast_look.impact == BoardFx.Impact.HOLY:
		l.color = _cast_look.color
	l.radius = 52.0 * bu.depth
	l.height = -bu.head_y()
	l.life = _dur(0.8)
	l.position = bu.position
	fx_layer.add_child(l)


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
	# Numbers over units standing close together must not cover each other either: nudge it
	# sideways or up until it is clear of every number that is up now.
	var spot: Vector2 = _clear_spot(ft, Vector2(x, y), limit)
	x = spot.x
	y = spot.y
	# Rise only as far as the room under the top HUD allows.
	ft.rise = clampf(y - h - limit, 0.0, ft.rise)
	ft.position = Vector2(x, y)
	fx_layer.add_child(ft)
	bu.numbers.append(ft)


## A spot near `want` where a new number is clear of all the numbers up now (other units' too),
## staying under the top HUD: first `want`, then a little to the sides, then a row higher, then a
## row lower. `want` when nothing is clear.
func _clear_spot(ft: FloatText, want: Vector2, limit: float) -> Vector2:
	var boxes: Array[Rect2] = []
	for c: Node in fx_layer.get_children():
		var n: FloatText = c as FloatText
		if n != null and n != ft and not n.is_queued_for_deletion():
			boxes.append(n.rect_now().grow(3.0))
	if boxes.is_empty():
		return want
	var r0: Rect2 = ft.rect_at(want)
	var dx: float = r0.size.x * 0.5 + 8.0
	var dy: float = r0.size.y + 4.0
	# Rows: here, higher up while there is room under the top HUD, then lower (over the body) when
	# units near the top have no room above.
	for row: int in [0, 1, 2, -1, -2]:
		var yy: float = want.y - dy * row
		if row > 0 and yy - r0.size.y < limit:
			continue
		for k: float in [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0]:
			var p := Vector2(want.x + dx * k, yy)
			var r: Rect2 = ft.rect_at(p)
			var free: bool = true
			for b: Rect2 in boxes:
				if b.intersects(r):
					free = false
					break
			if free:
				return p
	return want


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


## A spell: its own look from the caster's data (BoardFx.look_for_spell). Heals and shields show on
## each target as their events come; buffs and taunts keep the flat ring.
func _anim_cast(id: int, target: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	bu.play_sequence(bu.frames.cast, _dur(0.4))
	bu.flash(0.55)
	AudioDirector.cue(&"cast")
	if not _cast_once.has(id):
		_cast_once[id] = true
		if not bu.enemy:
			first_cast.emit(bu)
	var lk: BoardFx.Look = BoardFx.look_for_spell(bu.data, bu.frames, bu.enemy)
	_cast_look = lk
	var tg: BoardUnit = _fu(target)
	if tg != null and tg != bu:
		var d: Vector2 = tg.position - bu.position
		bu.face(d.x, d.y)
	var glow := BoardFx.Land.new()
	glow.kind = BoardFx.Impact.RING
	glow.color = lk.color
	glow.radius = 60.0 * bu.depth
	glow.life = _dur(0.4)
	glow.position = bu.position
	fx_layer.add_child(glow)
	if tg == null:
		return
	var fight: int = _fight_no
	var hexes: float = BoardGeometry.hex_width(Hex.cell(clampi(target, 0, Hex.COUNT - 1)).y) if target >= 0 else 100.0
	var radius: float = (lk.area + 0.5) * hexes if lk.area > 0 else 55.0 * tg.depth
	var land: Callable = func() -> void: _spell_land(fight, target, lk, radius)
	if lk.shot != BoardFx.Shot.NONE and tg != bu:
		_later(_cast_release_time(bu), _shoot.bind(fight, id, target, lk, land))
	elif lk.slash and tg != bu:
		_later(_cast_release_time(bu), func() -> void:
			var t: BoardUnit = _fu(target)
			if fight != _fight_no or t == null or not is_instance_valid(t):
				return
			var sl := BoardFx.Slash.new()
			sl.color = lk.color
			sl.dir = (t.position - bu.position).normalized() if is_instance_valid(bu) else Vector2.RIGHT
			sl.size = t.depth
			sl.life = _dur(0.3)
			sl.position = t.position + t.chest()
			fx_layer.add_child(sl)
			land.call())
	elif lk.impact == BoardFx.Impact.ICE and tg != bu:
		var road := BoardFx.FrostRoad.new()
		road.to = tg.position - bu.position
		road.size = bu.depth
		road.life = _dur(0.9)
		road.position = bu.position
		fx_layer.add_child(road)
		_later(_dur(0.2), land)
	elif lk.impact in [BoardFx.Impact.FIRE, BoardFx.Impact.ARCANE, BoardFx.Impact.SPARK, BoardFx.Impact.ICE] and tg.enemy != bu.enemy:
		_later(_cast_release_time(bu), land)


func _spell_land(fight: int, target: int, lk: BoardFx.Look, radius: float) -> void:
	var tg: BoardUnit = _fu(target)
	if fight != _fight_no or tg == null or not is_instance_valid(tg):
		return
	var l := BoardFx.Land.new()
	l.kind = lk.impact
	l.color = lk.color
	l.radius = radius
	l.height = -tg.head_y()
	l.life = _dur(0.75 if lk.impact != BoardFx.Impact.SPARK else 0.35)
	l.position = tg.position
	fx_layer.add_child(l)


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


## A death that reads: she holds her hurt pose, tips over away from the blow and is knocked back,
## a puff of dust, enemies lose their helmet. The last kill of a fight plays slower, with a pause.
func _anim_death(id: int) -> void:
	var bu: BoardUnit = _fu(id)
	if bu == null:
		return
	AudioDirector.cue(&"fall")
	if _hover == bu:
		_set_hover(null)
	var last: bool = _is_last_death()
	var from: BoardUnit = _fu(_last_src.get(id, -1))
	var away: Vector2 = Vector2.ZERO
	if from != null and from != bu:
		away = (bu.position - from.position).normalized()
	var secs: float = _dur(0.9) * (2.2 if last else 1.0)
	bu.fall(away, secs)
	var dust := BoardFx.Dust.new()
	dust.size = bu.depth * (1.5 if last else 1.0)
	dust.life = secs * 0.8
	dust.position = bu.position + away * 18.0 * bu.depth
	fx_layer.add_child(dust)
	if bu.enemy and bu.data != null and not NO_HELMET.has(bu.data.id):
		var h := BoardFx.Helmet.new()
		h.dir = 1.0 if away.x >= 0.0 else -1.0
		h.size = bu.depth
		h.ground = -bu.head_y() * 0.92
		h.life = secs * 1.2
		h.position = bu.position + Vector2(0, bu.head_y() * 0.92)
		fx_layer.add_child(h)
	if last:
		_hold = maxf(_hold, LAST_KILL_HOLD / maxf(1.0, speed))
		_end_wait = maxf(_end_wait, 1.0) + secs * 0.6


## True when the fight is over and no other death waits in the event log after the one just read.
func _is_last_death() -> bool:
	if _sim == null or not _sim.is_over():
		return false
	var ev: PackedInt32Array = _sim.events
	var i: int = _ev
	while i + 4 < ev.size():
		if ev[i + 1] == CombatSim.Ev.DEATH:
			return false
		i += 5
	return true


## While you drag one of your units with the mouse: the shop row becomes one "Sell for N gold" area.
class _SellZone extends Control:
	var view: BoardView
	var price: int = 0
	## A second line: what happens to her gear ("" for a unit without gear).
	var note: String = ""
	## The unit is over the area (letting go sells).
	var armed: bool = false

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-4.0)
		var fill := Color(0.42, 0.1, 0.07, 0.9) if armed else Color(0.16, 0.1, 0.07, 0.88)
		var edge := Color(1.0, 0.82, 0.35) if armed else Color(0.85, 0.62, 0.3, 0.9)
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.border_color = edge
		sb.set_border_width_all(4 if armed else 3)
		sb.set_corner_radius_all(18)
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_size = 8
		draw_style_box(sb, r)
		# dashed inner line
		var inner: Rect2 = r.grow(-10.0)
		var dash: float = 14.0
		var x: float = inner.position.x
		while x < inner.end.x:
			var x2: float = minf(x + dash, inner.end.x)
			draw_line(Vector2(x, inner.position.y), Vector2(x2, inner.position.y), Color(edge, 0.5), 2.0)
			draw_line(Vector2(x, inner.end.y), Vector2(x2, inner.end.y), Color(edge, 0.5), 2.0)
			x += dash * 2.0
		var font: Font = FloatText.name_font()
		var fs: int = clampi(int(size.y * 0.3), 22, 34)
		var text: String = "Sell for %d gold" % price
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var coin_r: float = fs * 0.62
		var total: float = coin_r * 2.0 + 12.0 + tw
		var mid_y: float = size.y * 0.5 - (fs * 0.4 if note != "" else 0.0)
		var c := Vector2(size.x * 0.5 - total * 0.5 + coin_r, mid_y)
		draw_circle(c + Vector2(0, 2), coin_r + 2.0, Color(0, 0, 0, 0.4))
		draw_circle(c, coin_r + 1.5, Color(0.45, 0.3, 0.05))
		draw_circle(c, coin_r, Color(0.95, 0.74, 0.22))
		draw_circle(c, coin_r * 0.68, Color(1.0, 0.85, 0.4))
		draw_arc(c, coin_r * 0.68, 0.0, TAU, 24, Color(0.6, 0.42, 0.08), 1.5, true)
		var p := Vector2(c.x + coin_r + 12.0, mid_y + fs * 0.34)
		draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.05, 0.03, 0.02))
		draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.92, 0.7) if armed else Color(0.98, 0.9, 0.75))
		if note != "":
			var nfs: int = maxi(18, int(fs * 0.62))
			var nw: float = font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x
			var np := Vector2(size.x * 0.5 - nw * 0.5, mid_y + fs * 0.34 + nfs + 6.0)
			draw_string_outline(font, np, note, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, 5, Color(0.05, 0.03, 0.02))
			draw_string(font, np, note, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, Color(0.98, 0.9, 0.75))
