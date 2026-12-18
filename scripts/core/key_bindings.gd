## Button remapping (GDD §10, full UI from M3). Every button action can be moved, on keyboard and on
## controller. One binding per action and device: a new binding replaces all of that device's
## buttons for the action (so remapping the arrows drops WASD too). "Reset to default" puts the
## project.godot map back. If the new button is already used by another action, the two swap, so no
## action is ever left without a button (the conflict warning says what moved).
## Bindings are saved in user://settings.cfg as small strings ("key:65", "btn:0", "axis:5:1").
## Replays never notice: the input log stores what each action did, not the button (GDD §8b).
class_name KeyBindings
extends RefCounted

enum Device { KEYS, PAD }

## The actions players can move, in the order the Controls page lists them. The left stick stays
## the cursor stick (it is an axis, not a button).
const REMAPPABLE: Array[StringName] = [
	InputActions.CONFIRM, InputActions.CANCEL, InputActions.REROLL, InputActions.LOCK_SELL,
	InputActions.LEVEL_UP, InputActions.READY_SPEED, InputActions.ZONE_PREV, InputActions.ZONE_NEXT,
	InputActions.VIEW_INFO, InputActions.UNIT_CARD, InputActions.SHOP_CHANCE, InputActions.PAUSE,
	InputActions.CURSOR_UP, InputActions.CURSOR_DOWN, InputActions.CURSOR_LEFT, InputActions.CURSOR_RIGHT,
	InputActions.SCROLL_UP, InputActions.SCROLL_DOWN,
]

const NAMES: Dictionary[StringName, String] = {
	InputActions.CONFIRM: "Confirm / buy",
	InputActions.CANCEL: "Back / cancel",
	InputActions.REROLL: "Reroll",
	InputActions.LOCK_SELL: "Lock shop / sell (hold)",
	InputActions.LEVEL_UP: "Level Up",
	InputActions.READY_SPEED: "Ready (hold) / fight speed",
	InputActions.ZONE_PREV: "Previous zone / tab",
	InputActions.ZONE_NEXT: "Next zone / tab",
	InputActions.VIEW_INFO: "Traits panel",
	InputActions.UNIT_CARD: "Unit card",
	InputActions.SHOP_CHANCE: "Shop chance",
	InputActions.PAUSE: "Pause",
	InputActions.CURSOR_UP: "Cursor up",
	InputActions.CURSOR_DOWN: "Cursor down",
	InputActions.CURSOR_LEFT: "Cursor left",
	InputActions.CURSOR_RIGHT: "Cursor right",
	InputActions.SCROLL_UP: "Scroll up",
	InputActions.SCROLL_DOWN: "Scroll down",
}

## The default controller names the HUD text is written with ("A buy"), so legends can show the
## button the player moved the action to.
const DEFAULT_PAD_LABEL: Dictionary[String, StringName] = {
	"A": InputActions.CONFIRM, "B": InputActions.CANCEL, "X": InputActions.REROLL, "Y": InputActions.LOCK_SELL,
	"L1": InputActions.ZONE_PREV, "R1": InputActions.ZONE_NEXT, "L2": InputActions.LEVEL_UP, "R2": InputActions.READY_SPEED,
	"View": InputActions.VIEW_INFO, "Start": InputActions.PAUSE, "L3": InputActions.UNIT_CARD, "R3": InputActions.SHOP_CHANCE,
}

## The default keyboard names, used only if an action somehow has no key.
## GDD §4 keyboard map: Enter = A, Backspace = B, R = Reroll, E = Lock (hold S = Sell), Q / W = L1 / R1,
## F = Level Up, Space = R2, Tab = traits, C = Shop chance, Esc = pause.
const DEFAULT_KEY_LABEL: Dictionary[String, String] = {
	"A": "Enter", "B": "Backspace", "X": "R", "Y": "E", "L1": "Q", "R1": "W", "L2": "F", "R2": "Space",
	"View": "Tab", "Start": "Escape", "L3": "1", "R3": "C",
}

## Xbox names by JoyButton index (the button icons setting comes later).
const PAD_BUTTONS: PackedStringArray = ["A", "B", "X", "Y", "View", "Guide", "Start", "L3", "R3", "L1", "R1",
	"D-pad up", "D-pad down", "D-pad left", "D-pad right", "Share", "Paddle 1", "Paddle 2", "Paddle 3", "Paddle 4", "Touchpad"]

## Left stick axes belong to the cursor stick and can't be bound to a button action.
const STICK_AXES: Array[int] = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]

static var _defaults: Dictionary = {}
## True when the last input came from a controller (screens set it); prompts show that device's names.
static var pad_in_use: bool = false


## Notes which device the player is using from any input event.
static func note_device(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad_in_use = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad_in_use = false   # action -> Array[InputEvent] from project.godot


## Remembers the project.godot map once, before any change.
static func capture_defaults() -> void:
	if not _defaults.is_empty():
		return
	for a: StringName in REMAPPABLE:
		var evs: Array[InputEvent] = []
		for e: InputEvent in InputMap.action_get_events(a):
			evs.append(e.duplicate())
		_defaults[a] = evs


static func is_device(e: InputEvent, device: Device) -> bool:
	if device == Device.KEYS:
		return e is InputEventKey
	return e is InputEventJoypadButton or e is InputEventJoypadMotion


## The binding the Controls page shows for an action (the first of that device), or null.
static func primary(action: StringName, device: Device) -> InputEvent:
	for e: InputEvent in InputMap.action_get_events(action):
		if is_device(e, device):
			return e
	return null


## A short name for a button: "Space", "A", "R2", "Right stick up".
static func label(e: InputEvent) -> String:
	if e == null:
		return "-"
	if e is InputEventKey:
		var k := e as InputEventKey
		var code: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if k.physical_keycode != KEY_NONE:
			code = DisplayServer.keyboard_get_keycode_from_physical(k.physical_keycode) if DisplayServer.get_name() != "headless" else k.physical_keycode
		return OS.get_keycode_string(code)
	if e is InputEventJoypadButton:
		var i: int = (e as InputEventJoypadButton).button_index
		return PAD_BUTTONS[i] if i >= 0 and i < PAD_BUTTONS.size() else "Button %d" % i
	if e is InputEventJoypadMotion:
		var m := e as InputEventJoypadMotion
		match m.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return "L2"
			JOY_AXIS_TRIGGER_RIGHT:
				return "R2"
			JOY_AXIS_RIGHT_X:
				return "Right stick " + ("left" if m.axis_value < 0.0 else "right")
			JOY_AXIS_RIGHT_Y:
				return "Right stick " + ("up" if m.axis_value < 0.0 else "down")
		return "Axis %d %s" % [m.axis, "-" if m.axis_value < 0.0 else "+"]
	return e.as_text()


## The text for a button in HUD legends: the default controller name ("A") or key ("Space") turned
## into whatever the player bound that action to.
static func shown(pad: String, key: String, use_pad: bool) -> String:
	# "Ysell": the sell button. On keyboard Lock and Sell have their own keys (E, hold S): the last key
	# bound to the action is the sell key.
	if pad == "Ysell":
		if use_pad:
			return shown("Y", key, true)
		var last: InputEvent = null
		for e: InputEvent in InputMap.action_get_events(InputActions.LOCK_SELL):
			if e is InputEventKey:
				last = e
		return label(last) if last != null else key
	var action: StringName = DEFAULT_PAD_LABEL.get(pad, &"")
	if action == &"":
		return pad if use_pad else key
	var e: InputEvent = primary(action, Device.PAD if use_pad else Device.KEYS)
	if e == null:
		return pad if use_pad else key
	return label(e)


## Fills button tokens in written text ("Press {A} to buy") with the player's buttons. Tokens are
## the default controller names: {A} {B} {X} {Y} {L1} {R1} {L2} {R2} {View} {Start} {L3} {R3}.
static func fill(text: String, use_pad: bool) -> String:
	if not text.contains("{"):
		return text
	var out: String = text
	for pad: String in DEFAULT_PAD_LABEL:
		var tok: String = "{%s}" % pad
		if out.contains(tok):
			out = out.replace(tok, shown(pad, DEFAULT_KEY_LABEL.get(pad, pad), use_pad))
	return out


## A pressed button event that can be bound for this device, or null (releases, mouse, left stick,
## small stick moves).
static func bindable(event: InputEvent, device: Device) -> InputEvent:
	if device == Device.KEYS and event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return null
		var out := InputEventKey.new()
		if k.physical_keycode != KEY_NONE:
			out.physical_keycode = k.physical_keycode
		else:
			out.keycode = k.keycode
		return out
	if device == Device.PAD and event is InputEventJoypadButton:
		var b := event as InputEventJoypadButton
		if not b.pressed:
			return null
		var ob := InputEventJoypadButton.new()
		ob.button_index = b.button_index
		ob.device = -1
		return ob
	if device == Device.PAD and event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if STICK_AXES.has(m.axis) or absf(m.axis_value) < 0.6:
			return null
		var om := InputEventJoypadMotion.new()
		om.axis = m.axis
		om.axis_value = 1.0 if m.axis_value > 0.0 else -1.0
		om.device = -1
		return om
	return null


static func same(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	return to_code(a) == to_code(b)


## Binds `event` to `action` for its device. Returns the action that had that button before and now
## has this action's old button (a swap), or &"" when nothing clashed.
static func bind(action: StringName, event: InputEvent) -> StringName:
	capture_defaults()
	var device: Device = Device.KEYS if event is InputEventKey else Device.PAD
	var old: InputEvent = primary(action, device)
	if same(old, event):
		return &""
	var clash: StringName = &""
	for a: StringName in REMAPPABLE:
		if a == action:
			continue
		for e: InputEvent in InputMap.action_get_events(a):
			if is_device(e, device) and same(e, event):
				clash = a
				break
		if clash != &"":
			break
	_set_device(action, device, event)
	if clash != &"":
		_set_device(clash, device, old)
	return clash


static func _set_device(action: StringName, device: Device, event: InputEvent) -> void:
	for e: InputEvent in InputMap.action_get_events(action):
		if is_device(e, device):
			InputMap.action_erase_event(action, e)
	if event != null:
		InputMap.action_add_event(action, event)


## Puts every action back to the project.godot map.
static func reset_defaults() -> void:
	capture_defaults()
	for a: StringName in REMAPPABLE:
		InputMap.action_erase_events(a)
		for e: InputEvent in _defaults[a]:
			InputMap.action_add_event(a, e.duplicate())


static func to_code(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		return "key:%d" % int(k.physical_keycode) if k.physical_keycode != KEY_NONE else "vkey:%d" % int(k.keycode)
	if e is InputEventJoypadButton:
		return "btn:%d" % int((e as InputEventJoypadButton).button_index)
	if e is InputEventJoypadMotion:
		var m := e as InputEventJoypadMotion
		return "axis:%d:%d" % [int(m.axis), 1 if m.axis_value > 0.0 else -1]
	return ""


static func from_code(s: String) -> InputEvent:
	var p: PackedStringArray = s.split(":")
	if p.size() < 2 or not p[1].is_valid_int():
		return null
	match p[0]:
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(p[1]) as Key
			return k
		"vkey":
			var v := InputEventKey.new()
			v.keycode = int(p[1]) as Key
			return v
		"btn":
			var b := InputEventJoypadButton.new()
			b.button_index = int(p[1]) as JoyButton
			b.device = -1
			return b
		"axis":
			if p.size() < 3 or not p[2].is_valid_int():
				return null
			var m := InputEventJoypadMotion.new()
			m.axis = int(p[1]) as JoyAxis
			m.axis_value = 1.0 if int(p[2]) > 0 else -1.0
			m.device = -1
			return m
	return null


## Only the bindings that differ from the defaults: {"confirm.keys": "key:32", ...}.
static func changed() -> Dictionary[String, String]:
	capture_defaults()
	var out: Dictionary[String, String] = {}
	for a: StringName in REMAPPABLE:
		for d: Device in [Device.KEYS, Device.PAD]:
			var now: PackedStringArray = _codes(InputMap.action_get_events(a), d)
			var was: PackedStringArray = _codes(_defaults[a], d)
			if now != was:
				out["%s.%s" % [a, "keys" if d == Device.KEYS else "pad"]] = now[0] if not now.is_empty() else ""
	return out


static func _codes(evs: Array, d: Device) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for e: InputEvent in evs:
		if is_device(e, d):
			out.append(to_code(e))
	return out


## Applies saved bindings on top of the defaults. Unknown or broken entries are skipped.
static func apply(saved: Dictionary) -> void:
	reset_defaults()
	for k: String in saved:
		var p: PackedStringArray = k.split(".")
		if p.size() != 2 or not REMAPPABLE.has(StringName(p[0])):
			continue
		var d: Device = Device.KEYS if p[1] == "keys" else Device.PAD
		var e: InputEvent = from_code(String(saved[k]))
		if e != null and is_device(e, d):
			_set_device(StringName(p[0]), d, e)
