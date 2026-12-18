## Base for the kit's buttons: draws itself (no theme boxes), takes focus on hover so mouse and
## controller share one highlight, and redraws on every state change.
class_name PeriodButton
extends BaseButton

@export var text: String = "":
	set(v):
		text = v
		update_minimum_size()
		queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for s: Signal in [focus_entered, focus_exited, mouse_exited, button_down, button_up, toggled]:
		s.connect(func(_a: Variant = null) -> void: queue_redraw())
	mouse_entered.connect(_on_hover)


func _on_hover() -> void:
	if not disabled and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	queue_redraw()


func lit() -> bool:
	return not disabled and (has_focus() or is_hovered())

