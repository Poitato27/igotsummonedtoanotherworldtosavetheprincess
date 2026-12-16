## Screenshots for M3 part 3 (needs a real renderer, not --headless):
##   xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/settings_screens.gd -- out=docs/m3/img
## Run 1 night 1 with its first tip, Settings, the Controls page (and waiting for a button), Tips.
extends SceneTree

var out: String = "docs/m3/img"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	_run.call_deferred()


func _shot(name: String, frames: int = 8) -> void:
	for i: int in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [out, name]))
	print("shot ", name)


func _press(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	var u := InputEventAction.new()
	u.action = action
	u.pressed = false
	Input.parse_input_event(u)
	await process_frame


func _run() -> void:
	NightScreen.saving = false
	RunFlow.saving = false
	KeyBindings.reset_defaults()
	# Run 1, night 1: the fixed first night, and the first tip once prep opens.
	var scene: String = RunFlow.new_run(&"knight_commander", false, 99)
	var night: Node = (load(scene) as PackedScene).instantiate()
	root.add_child(night)
	await _shot("14_run1_night1_card", 20)
	await _press(InputActions.CONFIRM)
	await _shot("15_run1_first_tip", 12)
	night.queue_free()
	await process_frame
	var s := SettingsMenu.new()
	root.add_child(s)
	s.row = s.rows.size() - 6
	s.redraw()
	await _shot("16_settings", 12)
	s._open_controls()
	await _shot("17_controls", 12)
	s._controls.row = 3
	s._controls._listen(KeyBindings.REMAPPABLE[3])
	await _shot("18_controls_waiting", 6)
	var k := InputEventKey.new()
	k.physical_keycode = KEY_R
	k.pressed = true
	s._controls._unhandled_input(k)
	s._controls.redraw()
	await _shot("19_controls_swapped", 6)
	KeyBindings.reset_defaults()
	s.queue_free()
	var t := TipsMenu.new()
	root.add_child(t)
	t.row = 2
	t.redraw()
	await _shot("20_tips_page", 12)
	quit()
