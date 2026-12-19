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
	# answers to the player (UiFx): lift on hover or focus, press down, spring back on release
	for s: Signal in [focus_entered, focus_exited, mouse_exited]:
		s.connect(func() -> void: _fx_settle(0.12))
	button_down.connect(func() -> void: UiFx.scale_to(self, 0.94, 0.06, false, lift_pivot()))
	button_up.connect(func() -> void: _fx_settle(0.3))


func _on_hover() -> void:
	if not disabled and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	queue_redraw()
	_fx_settle(0.12)


## How much the button grows while hovered or focused (1.0 = not at all).
func lift() -> float:
	return 1.03


## Where it grows from: 0.5 the middle, 1.0 its bottom edge (cards rise up off the shelf).
func lift_pivot() -> float:
	return 0.5


func _fx_settle(seconds: float) -> void:
	UiFx.scale_to(self, lift() if lit() else 1.0, seconds, true, lift_pivot())


func lit() -> bool:
	return not disabled and (has_focus() or is_hovered())

