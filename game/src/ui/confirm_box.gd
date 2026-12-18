## A yes / no question laid over the current screen: a parchment panel with the question and two iron
## buttons. Focus starts on No, so a stray A press never says yes. B / Esc says no.
## ConfirmBox.ask(host, "Give up your run?", on_yes) opens it; it frees itself after either answer,
## then gives focus back to the host's restore_focus() if it has one.
## While it is open it is in the "focus_overlay" group, so closing the pause menu gives focus back here.
class_name ConfirmBox
extends Control

signal answered(yes: bool)

var question: String = ""
var host: Node
var yes_button: IronButton
var no_button: IronButton


## Lays the box over `on` (or the current scene). `on_yes` runs after Yes.
static func ask(on: Node, p_question: String, on_yes: Callable) -> ConfirmBox:
	var box := ConfirmBox.new()
	box.question = p_question
	var tree := Engine.get_main_loop() as SceneTree
	box.host = on if on != null else tree.current_scene
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.name = "ConfirmLayer"
	(box.host if box.host != null else tree.root).add_child(layer)
	layer.add_child(box)
	box.answered.connect(func(yes: bool) -> void:
		if yes:
			on_yes.call())
	return box


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Period.theme()   # a CanvasLayer cuts the theme off from the screen under it
	add_to_group(&"focus_overlay")
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var p := PeriodPanel.new()
	p.pad = Vector4(36, 28, 36, 26)
	p.custom_minimum_size = Vector2(520, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	p.add_child(v)
	var q := Period.label(question, 20, Period.INK)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.custom_minimum_size = Vector2(440, 0)
	v.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	yes_button = IronButton.new()
	yes_button.text = "Yes"
	yes_button.custom_minimum_size = Vector2(130, 46)
	yes_button.pressed.connect(answer.bind(true))
	row.add_child(yes_button)
	no_button = IronButton.new()
	no_button.text = "No"
	no_button.custom_minimum_size = Vector2(130, 46)
	no_button.pressed.connect(answer.bind(false))
	row.add_child(no_button)
	v.add_child(row)
	# Left / right only move between the two buttons; focus never leaves the box.
	yes_button.focus_neighbor_left = yes_button.get_path_to(yes_button)
	yes_button.focus_neighbor_right = yes_button.get_path_to(no_button)
	no_button.focus_neighbor_left = no_button.get_path_to(yes_button)
	no_button.focus_neighbor_right = no_button.get_path_to(no_button)
	for b: IronButton in [yes_button, no_button]:
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
		b.focus_next = b.get_path_to(no_button if b == yes_button else yes_button)
		b.focus_previous = b.focus_next
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	add_child(c)
	restore_focus()


func restore_focus() -> void:
	if no_button != null:
		no_button.grab_focus()


## Closes the box and tells whoever listens. Yes runs the ask() callback.
func answer(yes: bool) -> void:
	if is_queued_for_deletion():
		return
	remove_from_group(&"focus_overlay")
	var layer: Node = get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	else:
		queue_free()
	answered.emit(yes)
	if not yes and host != null and is_instance_valid(host) and host.has_method("restore_focus"):
		host.call_deferred("restore_focus")


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		answer(false)
