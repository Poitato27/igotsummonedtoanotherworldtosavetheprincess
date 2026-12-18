## Plays a Hang Out evening: her picture on the left (her painted plate if we have one, else her medal),
## a parchment text box, one line per click. A / Enter / click goes on, B / Esc skips to the end.
class_name EveningPlayer
extends Control

signal finished

const PLATES := {&"isolde": "res://art/ui/plates/isolde.png", &"maren": "res://art/ui/plates/maren_front.png"}
const REVEAL_SECONDS: float = 0.5

var lines: Array[String] = []
var index: int = -1
var _text: Label
var _hint: Label
var _count: Label
var _tween: Tween
var _done: bool = false


## Builds the player for this unit and these lines. `heading` goes on the ribbon (her name, or
## "Heart 2 · Isolde").
static func make(d: UnitData, p_lines: Array[String], heading: String) -> EveningPlayer:
	var e := EveningPlayer.new()
	e.lines = p_lines
	e._build(d, heading)
	return e


func _build(d: UnitData, heading: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Period.theme()
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0c0806")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var glow := _Glow.new()
	glow.tint = d.color if d != null else Period.GOLD
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	if d != null and PLATES.has(d.id):
		var tr := TextureRect.new()
		tr.texture = load(PLATES[d.id])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		tr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		tr.size = Vector2(520, 820)
		tr.position = Vector2(70, -820)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	elif d != null:
		var por := Portrait.new()
		por.radius = 150.0
		por.set_unit(d)
		por.picture = null   # the medal, not a cropped face, next to the text box
		por.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		por.position = Vector2(150, -260)
		por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(por)
	var box := PeriodPanel.new()
	box.title = heading
	box.ribbon_blue = true
	box.title_size = 28
	box.pad = Vector4(44, 10, 44, 24)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 520
	box.offset_right = -90
	box.offset_top = -330
	box.offset_bottom = -60
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	_text = Period.label("", 26, Period.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(600, 150)
	v.add_child(_text)
	var foot := HBoxContainer.new()
	_count = Period.label("", 15, Period.INK3, Period.BOLD_FONT)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_count)
	_hint = Period.label("Click or press A to go on", 15, Period.INK2, Period.ITALIC_FONT)
	foot.add_child(_hint)
	v.add_child(foot)


func _ready() -> void:
	grab_focus()
	advance()


## Shows the next line (or finishes the one still appearing). After the last line: finished.
func advance() -> void:
	if _done:
		return
	if _tween != null and _tween.is_running():
		_tween.kill()
		_text.visible_ratio = 1.0
		return
	index += 1
	if index >= lines.size():
		_finish()
		return
	_text.text = lines[index]
	_text.visible_ratio = 0.0
	_count.text = "%d / %d" % [index + 1, lines.size()]
	_hint.text = "Click or press A to finish" if index == lines.size() - 1 else "Click or press A to go on"
	if is_inside_tree():
		_tween = create_tween()
		_tween.tween_property(_text, "visible_ratio", 1.0, REVEAL_SECONDS)
	else:
		_text.visible_ratio = 1.0


func skip() -> void:
	if _done:
		return
	index = lines.size()
	_finish()


func _finish() -> void:
	_done = true
	finished.emit()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
	elif e.is_action_pressed("ui_accept"):
		accept_event()
		advance()
	elif e.is_action_pressed("ui_cancel"):
		accept_event()
		skip()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down") or e.is_action_pressed("ui_focus_next") or e.is_action_pressed("ui_focus_prev"):
		accept_event()   # keep focus here


## Soft light in her house color behind her.
class _Glow extends Control:
	var tint: Color = Color.WHITE

	func _draw() -> void:
		var c := Vector2(330, size.y * 0.55)
		for i: int in 12:
			var t: float = float(i) / 12.0
			draw_circle(c, 520.0 * (1.0 - t), Color(tint, 0.018 + t * 0.012))
