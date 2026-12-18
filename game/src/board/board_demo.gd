## Demo of the board on its own: a sample prep (drag units around, hold S sells), then a sample fight.
##   godot --path game res://src/board/board_demo.tscn
class_name BoardDemo
extends Control

## Stand-in for OwnedUnit (the board only reads .data and .star).
class DemoUnit extends RefCounted:
	var data: UnitData
	var star: int = 1

	func _init(d: UnitData, s: int) -> void:
		data = d
		star = s

const MINE: Array[Array] = [[&"isolde", 3, 4, 2], [&"maren", 3, 6, 2], [&"hilde", 1, 4, 1], [&"agnes", 4, 6, 1], [&"kes", 5, 7, 1], [&"tobin", 2, 5, 1], [&"wren", 1, 7, 2]]
const BENCH: Array[Array] = [[&"nell", 0, 1], [&"dario", 1, 1], [&"zara", 2, 1], [&"lira", 4, 1]]
const FOES: Array[Array] = [[&"tobin", 2, 2, 1], [&"magda", 3, 2, 2], [&"sera", 4, 2, 1], [&"roland", 3, 1, 1], [&"greta", 1, 0, 1], [&"thalia", 5, 0, 1]]

var board_view: BoardView
var board: Dictionary = {}
var bench: Array = []
var _speed: float = 1.0


static func content() -> ContentSet:
	return load("res://data/content.tres") as ContentSet


static func sample_board(c: ContentSet) -> Dictionary:
	var out: Dictionary = {}
	for m: Array in MINE:
		out[Hex.index(Vector2i(m[1], m[2]))] = DemoUnit.new(c.unit_by_id(m[0]), m[3])
	return out


static func sample_bench(c: ContentSet) -> Array:
	var out: Array = []
	out.resize(BoardGeometry.BENCH_SLOTS)
	for b: Array in BENCH:
		out[b[1]] = DemoUnit.new(c.unit_by_id(b[0]), b[2])
	return out


static func sample_enemies(c: ContentSet) -> Array[UnitPlacement]:
	var out: Array[UnitPlacement] = []
	for f: Array in FOES:
		out.append(UnitPlacement.new(c.unit_by_id(f[0]), f[3], Hex.index(Vector2i(f[1], f[2]))))
	return out


static func setup_from(c: ContentSet, p_board: Dictionary, seed: int = 7) -> FightSetup:
	var s := FightSetup.new()
	s.config = c.config
	s.rng_seed = seed
	s.record_events = true
	for hex: Variant in p_board:
		var du: Object = p_board[hex]
		s.player.append(UnitPlacement.new(du.get("data") as UnitData, int(du.get("star")), int(hex)))
	s.enemies = sample_enemies(c)
	return s


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var c: ContentSet = content()
	board = sample_board(c)
	bench = sample_bench(c)
	board_view = BoardView.new()
	board_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board_view)
	board_view.move_requested.connect(_on_move)
	board_view.sell_requested.connect(_on_sell)
	board_view.fight_finished.connect(func(r: FightResult) -> void: print("fight over: ", r.outcome, " ticks ", r.ticks))
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 20)
	add_child(bar)
	for spec: Array in [["Prep", _prep], ["Fight", _fight], ["x0.5", func() -> void: _set_speed(0.5)], ["x1", func() -> void: _set_speed(1.0)], ["x2", func() -> void: _set_speed(2.0)]]:
		var b := Button.new()
		b.text = spec[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(spec[1])
		bar.add_child(b)
	_prep()


func _set_speed(x: float) -> void:
	_speed = x
	board_view.set_speed(x)


func _prep() -> void:
	board_view.show_prep(board, bench, sample_enemies(content()))


func _fight() -> void:
	board_view.set_speed(_speed)
	board_view.play_fight(CombatSim.new(setup_from(content(), board, randi())))


func _on_move(fz: int, fi: int, tz: int, ti: int) -> void:
	var a: Variant = _slot_get(fz, fi)
	var b: Variant = _slot_get(tz, ti)
	_slot_put(tz, ti, a)
	_slot_put(fz, fi, b)
	_prep()


func _on_sell(z: int, i: int) -> void:
	_slot_put(z, i, null)
	_prep()


func _slot_get(z: int, i: int) -> Variant:
	return board.get(i) if z == BoardView.ZONE_BOARD else bench[i]


func _slot_put(z: int, i: int, v: Variant) -> void:
	if z == BoardView.ZONE_BOARD:
		if v == null:
			board.erase(i)
		else:
			board[i] = v
	else:
		bench[i] = v
