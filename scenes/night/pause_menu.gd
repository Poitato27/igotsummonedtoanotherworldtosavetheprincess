## Pause menu for the M1 prototype (Start always pauses, GDD §10). Controller first:
## up/down pick a row, left/right change it, A confirms, B or Start closes.
## Rows: Resume, Enemy type, Night, Restart (same seed), Restart (new seed), Quit.
class_name PauseMenu
extends Control

const ROWS: Array[String] = ["Resume", "Enemies", "Night", "Restart night (same seed)", "Restart night (new seed)", "Quit"]

var _screen: Node
var _row: int = 0
var _enemy_type: int = 0
var _night: int = 1
var _label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_label = Label.new()
	_label.position = Vector2(440, 220)
	_label.size = Vector2(400, 360)
	_label.add_theme_font_size_override("font_size", 20)
	add_child(_label)


func open(screen: Node) -> void:
	_screen = screen
	_enemy_type = screen.enemy_type_index
	_night = screen.night
	_row = 0
	visible = true
	get_tree().paused = false   # the screen checks `visible` itself; the sim only steps from _process
	_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var handled: bool = true
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(InputActions.CANCEL):
		visible = false
	elif event.is_action_pressed(InputActions.CURSOR_UP) or event.is_action_pressed(InputActions.STICK_UP):
		_row = posmod(_row - 1, ROWS.size())
	elif event.is_action_pressed(InputActions.CURSOR_DOWN) or event.is_action_pressed(InputActions.STICK_DOWN):
		_row = posmod(_row + 1, ROWS.size())
	elif event.is_action_pressed(InputActions.CURSOR_LEFT) or event.is_action_pressed(InputActions.STICK_LEFT):
		_change(-1)
	elif event.is_action_pressed(InputActions.CURSOR_RIGHT) or event.is_action_pressed(InputActions.STICK_RIGHT):
		_change(1)
	elif event.is_action_pressed(InputActions.CONFIRM):
		_activate()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
		_redraw()


func _change(d: int) -> void:
	match _row:
		1:
			_enemy_type = posmod(_enemy_type + d, _screen.content.enemy_types.size())
		2:
			_night = clampi(_night + d, 1, 4)


func _activate() -> void:
	match _row:
		0:
			visible = false
		1, 2:
			_change(1)
		3:
			visible = false
			_screen.apply_options(_enemy_type, _night, false)
		4:
			visible = false
			_screen.apply_options(_enemy_type, _night, true)
		5:
			get_tree().quit()


func _redraw() -> void:
	var et: EnemyTypeData = _screen.content.enemy_types[_enemy_type]
	var values: Array[String] = ["", "< %s >" % et.display_name, "< %d >" % _night, "", "", ""]
	var lines: PackedStringArray = PackedStringArray(["PAUSED", ""])
	for i: int in ROWS.size():
		lines.append("%s %s  %s" % ["▶" if i == _row else "  ", ROWS[i], values[i]])
	lines.append("")
	lines.append("Changes apply when you restart the night.")
	_label.text = "\n".join(lines)
