## The boss card (GDD section 5, "Bosses"): laid over the prep before a boss fight. The boss's name, its
## rule in one line, how to beat it, and Lord Malgrave's line before the fight. One button closes it.
## In the "focus_overlay" group while open, so closing the pause menu gives focus back here.
class_name BossCard
extends Control

signal closed

## Set these before adding it to the tree.
var kicker: String = "Boss fight"
var boss_name: String = ""
var rule: String = ""
var answer: String = ""
var quote: String = ""
## Who says the quote ("Lord Malgrave", or the boss's own name).
var speaker: String = "Lord Malgrave"
var button_text: String = "Get ready"

var close_button: WaxSeal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Period.theme()
	add_to_group(&"focus_overlay")
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.4)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var p := PeriodPanel.new()
	p.shape = PeriodPanel.Shape.ARCH
	p.arch_height = 70.0
	p.title = boss_name
	p.ribbon_blue = false
	p.pad = Vector4(40, 0, 40, 26)
	p.custom_minimum_size = Vector2(600, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var k := Period.label(kicker, Period.SMALL, Period.RED_TEXT, Period.XBOLD_FONT)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.name = "Kicker"
	v.add_child(k)
	for t: Array in [[rule, Period.BODY, Period.INK, Period.BOLD_FONT, "Rule"], [answer, Period.BODY, Period.INK2, Period.BODY_FONT, "Answer"]]:
		if String(t[0]) == "":
			continue
		var l := Period.label(String(t[0]), int(t[1]), t[2], t[3])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(520, 0)
		l.name = String(t[4])
		v.add_child(l)
	if quote != "":
		var q := Period.label("%s: “%s”" % [speaker, quote], Period.BODY, Period.RED_TEXT, Period.ITALIC_FONT)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.custom_minimum_size = Vector2(520, 0)
		q.name = "Quote"
		v.add_child(q)
	close_button = WaxSeal.new()
	close_button.radius = 46.0
	close_button.font_size = 20
	close_button.text = button_text.replace(" ", "\n") if button_text.length() > 8 else button_text
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	v.add_child(close_button)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_bottom = -80
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	add_child(c)
	close_button.call_deferred(&"grab_focus")


func restore_focus() -> void:
	if close_button != null:
		close_button.grab_focus()


func close() -> void:
	if is_queued_for_deletion():
		return
	remove_from_group(&"focus_overlay")
	closed.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
