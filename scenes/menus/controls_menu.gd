## The Controls page (GDD §10, full remapping from M3). One row per action: left/right picks
## keyboard or controller, A waits for the new button. A button another action uses swaps with it,
## and the help line says what moved. "Reset to default" puts the whole map back.
## Saved at once to user://settings.cfg.
class_name ControlsMenu
extends MenuList

## How long it waits for a button before it gives up.
const LISTEN_SECONDS: float = 5.0

var _s: Settings
var _action_rows: Array[Row] = []
var _listening: StringName = &""
var _listen_device: KeyBindings.Device = KeyBindings.Device.KEYS
var _listen_left: float = 0.0
var _note: String = ""


func _ready() -> void:
	_s = Settings.current()
	title = "CONTROLS"
	footer = "◀ ▶ keyboard or controller · {A} change · {B} back"
	panel_width = 860.0
	for a: StringName in KeyBindings.REMAPPABLE:
		var act: StringName = a
		var r: Row = add_choice(KeyBindings.NAMES[a], PackedStringArray(["", ""]), 0, func(_i: int) -> void: _refresh_values())
		r.on_confirm = func() -> void: _listen(act)
		_action_rows.append(r)
	add_button("Reset to default", func() -> void:
		KeyBindings.reset_defaults()
		_save()
		_note = "Every button is back to the default map.")
	add_button("Back", func() -> void: visible = false; closed.emit())
	_refresh_values()
	super._ready()


func _process(delta: float) -> void:
	if _listening == &"":
		return
	_listen_left -= delta
	if _listen_left <= 0.0:
		_listening = &""
		_note = "No button pressed. Nothing changed."
		redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _listening != &"":
		get_viewport().set_input_as_handled()
		var e: InputEvent = KeyBindings.bindable(event, _listen_device)
		if e == null:
			return
		var act: StringName = _listening
		_listening = &""
		var clash: StringName = KeyBindings.bind(act, e)
		_save()
		Audio.play("ui_confirm")
		if clash != &"":
			_note = "%s was also used by %s. They swapped: %s is now on %s." % [
				KeyBindings.label(e), KeyBindings.NAMES[clash], KeyBindings.NAMES[clash],
				KeyBindings.label(KeyBindings.primary(clash, _listen_device))]
		else:
			_note = "%s is now on %s." % [KeyBindings.NAMES[act], KeyBindings.label(e)]
		redraw()
		return
	# A on an action row starts listening (MenuList would only flip left/right on a choice row).
	if event.is_action_pressed(InputActions.CONFIRM) and row < _action_rows.size():
		get_viewport().set_input_as_handled()
		Audio.play("ui_confirm")
		_listen(KeyBindings.REMAPPABLE[row])
		return
	super._unhandled_input(event)


func _listen(action: StringName) -> void:
	var r: Row = rows[KeyBindings.REMAPPABLE.find(action)]
	_listen_device = KeyBindings.Device.KEYS if r.index == 0 else KeyBindings.Device.PAD
	_listening = action
	_listen_left = LISTEN_SECONDS
	_note = ""
	redraw()


## Listening right now (for tests and the screenshot tool).
func listening() -> StringName:
	return _listening


func _save() -> void:
	_s.store_bindings()
	_s.save_file()
	_refresh_values()


func _refresh_values() -> void:
	for i: int in _action_rows.size():
		var a: StringName = KeyBindings.REMAPPABLE[i]
		var r: Row = _action_rows[i]
		r.values = PackedStringArray([
			"Keyboard: " + KeyBindings.label(KeyBindings.primary(a, KeyBindings.Device.KEYS)),
			"Controller: " + KeyBindings.label(KeyBindings.primary(a, KeyBindings.Device.PAD)),
		])
		r.help = ""


func redraw() -> void:
	if _action_rows.size() == KeyBindings.REMAPPABLE.size():
		for i: int in _action_rows.size():
			var r: Row = _action_rows[i]
			if _listening == KeyBindings.REMAPPABLE[i]:
				r.help = "Press a %s for %s now..." % ["key" if _listen_device == KeyBindings.Device.KEYS else "controller button", KeyBindings.NAMES[_listening]]
			elif _note != "":
				r.help = _note
			else:
				r.help = "A: pick a new %s button." % ["keyboard" if r.index == 0 else "controller"]
		for r: Row in rows.slice(_action_rows.size()):
			r.help = _note
	super.redraw()
