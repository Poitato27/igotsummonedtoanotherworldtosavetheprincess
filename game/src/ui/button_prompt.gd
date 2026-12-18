## A small button prompt: the pad button (A, B, X, Y, LB, RB, LT, RT, View) when a pad was used last,
## else the keyboard key, read from the input map for one action. Optional "Hold" before it and a
## caption after it ("Hold [Y] Sell"). All prompts switch together when the player changes device.
class_name ButtonPrompt
extends Control

const GROUP := &"button_prompts"
## Pad face buttons: letter and color (Xbox layout, GDD section 10).
const FACE := {0: ["A", Color("4f9a3a")], 1: ["B", Color("b8382c")], 2: ["X", Color("3a6ac0")], 3: ["Y", Color("d8a828")]}
const PAD_NAMES := {4: "View", 6: "Menu", 9: "LB", 10: "RB", 7: "L3", 8: "R3"}
const AXIS_NAMES := {4: "LT", 5: "RT", 2: "R stick", 3: "R stick"}
const FONT_SIZE: int = Period.CAPTION

## True when the last input came from a pad (shared by every prompt).
static var pad_last: bool = false

var action: StringName = &"":
	set(v):
		action = v
		_refresh()
var hold: bool = false:
	set(v):
		hold = v
		_refresh()
var caption: String = "":
	set(v):
		caption = v
		_refresh()
## Light text for dark wood (true) or dark ink for parchment (false).
var on_dark: bool = true


static func make(p_action: StringName, p_caption: String = "", p_hold: bool = false) -> ButtonPrompt:
	var b := ButtonPrompt.new()
	b.action = p_action
	b.caption = p_caption
	b.hold = p_hold
	return b


## Pins a prompt to a button's top-left (or top-right) corner; it hangs half outside, like a tag.
static func attach(host: Control, p_action: StringName, p_hold: bool = false, right: bool = false) -> ButtonPrompt:
	var b := make(p_action, "", p_hold)
	if right:
		b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.offset_right = 10.0
		b.offset_top = -14.0
		b._refresh()
	else:
		b.position = Vector2(-10, -14)
	host.add_child(b)
	return b


## e presses `action` now. A trigger or stick sends many events while held; only its first counts.
static func pressed(e: InputEvent, p_action: StringName) -> bool:
	if not InputMap.has_action(p_action) or not e.is_action_pressed(p_action):
		return false
	return not (e is InputEventJoypadMotion) or Input.is_action_just_pressed(p_action)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(GROUP)


func _ready() -> void:
	_refresh()
	var host: BaseButton = get_parent() as BaseButton
	if host != null:   # fade with a disabled button (it redraws on every state change)
		host.draw.connect(func() -> void: modulate.a = 0.35 if host.disabled else 1.0)


## What the glyph shows now: ["face", letter, color] / ["pill", text] / ["key", text]; [] = nothing bound.
func glyph() -> Array:
	if action == &"" or not InputMap.has_action(action):
		return []
	var key: String = ""
	var pad: Array = []
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey and key == "":
			var k := e as InputEventKey
			var code: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			key = OS.get_keycode_string(code)
		elif e is InputEventJoypadButton and pad.is_empty():
			var bi: int = (e as InputEventJoypadButton).button_index
			if FACE.has(bi):
				pad = ["face", FACE[bi][0], FACE[bi][1]]
			else:
				pad = ["pill", PAD_NAMES.get(bi, "Pad %d" % bi)]
		elif e is InputEventJoypadMotion and pad.is_empty():
			pad = ["pill", AXIS_NAMES.get((e as InputEventJoypadMotion).axis, "Stick")]
	if pad_last and not pad.is_empty():
		return pad
	if key != "":
		return ["key", key]
	return pad


func _glyph_w(g: Array) -> float:
	if g.is_empty():
		return 0.0
	if g[0] == "face":
		return 26.0
	return maxf(26.0, Period.XBOLD_FONT.get_string_size(String(g[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 14.0)


func _get_minimum_size() -> Vector2:
	var g: Array = glyph()
	var w: float = _glyph_w(g)
	if hold:
		w += Period.BOLD_FONT.get_string_size("Hold", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 5.0
	if caption != "":
		w += Period.XBOLD_FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 6.0
	return Vector2(w, 28.0)


func _refresh() -> void:
	update_minimum_size()
	var m: Vector2 = get_combined_minimum_size()
	if anchor_left > 0.0:   # pinned to a top-right corner: keep the right edge
		offset_left = offset_right - m.x
		offset_bottom = offset_top + m.y
	else:
		size = m
	queue_redraw()


func _input(e: InputEvent) -> void:
	var pad: bool = pad_last
	if e is InputEventJoypadButton and (e as InputEventJoypadButton).pressed:
		pad = true
	elif e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5:
		pad = true
	elif (e is InputEventKey and (e as InputEventKey).pressed) or (e is InputEventMouseButton and (e as InputEventMouseButton).pressed):
		pad = false
	if pad != pad_last:
		pad_last = pad
		get_tree().call_group(GROUP, "_refresh")


func _draw() -> void:
	var g: Array = glyph()
	if g.is_empty():
		return

	var text_col: Color = Period.CREAM if on_dark else Period.INK
	var sh: Color = Color(0, 0, 0, 0.85) if on_dark else Color(0, 0, 0, 0)
	var cy: float = size.y * 0.5
	var x: float = 0.0
	if hold:
		var hw: float = Period.BOLD_FONT.get_string_size("Hold", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		Period.text_centered(self, Period.BOLD_FONT, FONT_SIZE, "Hold", Vector2(x + hw * 0.5, cy), text_col, sh)
		x += hw + 5.0
	var gw: float = _glyph_w(g)
	var gc := Vector2(x + gw * 0.5, cy)
	match String(g[0]):
		"face":
			var col: Color = g[2]
			draw_circle(gc + Vector2(0, 1.5), 13.0, Color(0, 0, 0, 0.5))
			draw_circle(gc, 12.5, Color("141012"))
			draw_circle(gc, 11.0, col.darkened(0.15))
			draw_circle(gc + Vector2(-2, -2), 6.0, Color(col.lightened(0.25), 0.6))
			Period.text_centered(self, Period.XBOLD_FONT, FONT_SIZE, String(g[1]), gc, Color.WHITE, Color(0, 0, 0, 0.6))
		"pill":
			var pr := Rect2(x, cy - 11.0, gw, 22.0)
			var pts := Period.round_rect(pr, 11.0)
			draw_colored_polygon(Period.grow(pts, 1.5), Color("141012"))
			draw_colored_polygon(pts, Color("3a3638"))
			Period.text_centered(self, Period.XBOLD_FONT, FONT_SIZE - 2, String(g[1]), gc, Color.WHITE)
		_:
			var kr := Rect2(x, cy - 12.0, gw, 24.0)
			var pts := Period.round_rect(kr, 5.0)
			draw_colored_polygon(Period.grow(pts, 1.5), Color("2a1c10"))
			draw_colored_polygon(pts, Color("efe4c8"))
			draw_rect(Rect2(kr.position.x + 2, kr.end.y - 5, kr.size.x - 4, 3), Color(0, 0, 0, 0.18))
			Period.text_centered(self, Period.XBOLD_FONT, FONT_SIZE - 2, String(g[1]), gc + Vector2(0, -1), Period.INK)
	x += gw
	if caption != "":
		var cw: float = Period.XBOLD_FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		Period.text_centered(self, Period.XBOLD_FONT, FONT_SIZE, caption, Vector2(x + 6.0 + cw * 0.5, cy), text_col, sh)
