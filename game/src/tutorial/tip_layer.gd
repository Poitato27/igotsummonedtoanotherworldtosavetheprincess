## One tip on the screen (Tips.show opens it): everything dims but a lit, gold-framed window over the thing
## the tip is about, and a parchment note beside it with one sentence. Any press (click, key or pad button)
## closes it. It takes the focus while it's up, so a pad press never reaches the screen under it.
class_name TipLayer
extends Control

signal closed

## Presses in this many seconds after it opens don't count (the press that made the tip).
const GUARD_SECONDS: float = 0.35
const NOTE_W: float = 470.0
const PAD: float = 10.0

var text: String = ""
## The lit window, in screen pixels. Empty: no window, the note sits in the middle.
var hole: Rect2 = Rect2()
var note: PeriodPanel
var _age: float = 0.0
var _closing: bool = false
var _host: Node


## Lays a tip over `host` in its own top layer.
static func open(host: Node, p_text: String, p_hole: Rect2) -> TipLayer:
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.name = "TipLayer"
	host.add_child(layer)
	var t := TipLayer.new()
	t.text = p_text
	t.hole = p_hole.grow(PAD) if p_hole.has_area() else Rect2()
	t._host = host
	layer.add_child(t)
	return t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	theme = Period.theme()   # a CanvasLayer cuts the theme off from the screen under it
	add_to_group(&"focus_overlay")
	note = PeriodPanel.new()
	note.radius = 14.0
	note.pad = Vector4(22, 14, 22, 12)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(v)
	var l := Period.label(text, Period.BODY, Period.INK, Period.BOLD_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(NOTE_W - 44.0, 0)
	l.name = "Text"
	v.add_child(l)
	var go := Period.label(Tips.line("go_on"), Period.CAPTION, Period.INK2, Period.ITALIC_FONT)
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(go)
	add_child(note)
	resized.connect(_place_note)
	_place_note.call_deferred()
	grab_focus.call_deferred()


## The note goes under the lit window when there's room, else over it, else beside it; always on screen.
func _place_note() -> void:
	if note == null:
		return
	note.reset_size()
	var s: Vector2 = note.size
	var view: Vector2 = size if size.x > 0.0 else get_viewport_rect().size
	var at: Vector2
	if not hole.has_area():
		at = (view - s) * 0.5
	elif hole.end.y + 18.0 + s.y < view.y - 8.0:
		at = Vector2(hole.get_center().x - s.x * 0.5, hole.end.y + 18.0)
	elif hole.position.y - 18.0 - s.y > 8.0:
		at = Vector2(hole.get_center().x - s.x * 0.5, hole.position.y - 18.0 - s.y)
	elif hole.get_center().x > view.x * 0.5:
		at = Vector2(hole.position.x - 18.0 - s.x, hole.get_center().y - s.y * 0.5)
	else:
		at = Vector2(hole.end.x + 18.0, hole.get_center().y - s.y * 0.5)
	at.x = clampf(at.x, 8.0, maxf(8.0, view.x - s.x - 8.0))
	at.y = clampf(at.y, 8.0, maxf(8.0, view.y - s.y - 8.0))
	note.position = at
	queue_redraw()


func _process(d: float) -> void:
	_age += d
	queue_redraw()


func _draw() -> void:
	var view := Rect2(Vector2.ZERO, size)
	var dim := Color(0.02, 0.01, 0.0, 0.62)
	if not hole.has_area():
		draw_rect(view, dim)
		return
	var h: Rect2 = hole.intersection(view)
	# four bands around the window
	draw_rect(Rect2(0, 0, view.size.x, h.position.y), dim)
	draw_rect(Rect2(0, h.end.y, view.size.x, view.size.y - h.end.y), dim)
	draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), dim)
	draw_rect(Rect2(h.end.x, h.position.y, view.size.x - h.end.x, h.size.y), dim)
	# a soft gold frame that breathes
	var glow: float = 0.55 + 0.45 * sin(_age * 3.2)
	var pts: PackedVector2Array = Period.round_rect(h, 12.0)
	Period.outline(self, Period.grow(pts, 4.0), Color(Period.GOLD, 0.25 * glow), 6.0)
	Period.outline(self, pts, Color(Period.GOLD, 0.75 + 0.25 * glow), 3.0)


func _gui_input(e: InputEvent) -> void:
	_press(e)


func _input(e: InputEvent) -> void:
	_press(e)


func _press(e: InputEvent) -> void:
	if _closing:
		return
	var press: bool = false
	if e is InputEventMouseButton:
		press = (e as InputEventMouseButton).pressed
	elif e is InputEventKey:
		press = (e as InputEventKey).pressed and not (e as InputEventKey).echo
	elif e is InputEventJoypadButton:
		press = (e as InputEventJoypadButton).pressed
	if e is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if press and _age >= GUARD_SECONDS:
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	var layer: Node = get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	else:
		queue_free()
	if _host != null and is_instance_valid(_host) and _host.has_method("restore_focus") and not Tips.busy():
		_host.call_deferred("restore_focus")


func restore_focus() -> void:
	grab_focus()
