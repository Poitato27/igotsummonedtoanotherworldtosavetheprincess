## Every input is a named InputMap action (GDD §4), and the sim stays pure (GDD §8b static checks).
extends GutTest


func test_every_action_exists_with_controller_and_keyboard() -> void:
	for a: StringName in InputActions.ALL:
		assert_true(InputMap.has_action(a), "missing action %s" % a)
		var pad: bool = false
		var key: bool = false
		for e: InputEvent in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				pad = true
			if e is InputEventKey:
				key = true
		assert_true(pad, "%s has a controller button" % a)
		if not String(a).begins_with("stick_"):
			assert_true(key, "%s has a key" % a)


func test_no_controller_button_does_two_jobs() -> void:
	var seen: Dictionary[String, StringName] = {}
	for a: StringName in InputActions.ALL:
		for e: InputEvent in InputMap.action_get_events(a):
			var k: String = ""
			if e is InputEventJoypadButton:
				k = "b%d" % e.button_index
			elif e is InputEventJoypadMotion:
				k = "a%d:%d" % [e.axis, signi(roundi(e.axis_value))]
			elif e is InputEventKey:
				k = "k%d" % e.physical_keycode
			if k == "":
				continue
			assert_false(seen.has(k), "%s is on both %s and %s" % [k, seen.get(k, ""), a])
			seen[k] = a


func _sim_files() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for dir: String in ["res://scripts/combat/", "res://scripts/night/"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				out.append(dir + f)
	return out


func _code_lines(path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var code: String = line
		var hash_at: int = code.find("#")
		if hash_at >= 0:
			code = code.substr(0, hash_at)
		# Drop string literals.
		var re := RegEx.create_from_string("\"[^\"]*\"")
		code = re.sub(code, "\"\"", true)
		out.append(code if not line.contains("lint:float") else "")
	return out


func test_sim_code_is_pure() -> void:
	var banned: Array[String] = ["Settings", "RandomNumberGenerator", "randf", "randi(", "randomize", "AStar", "Navigation", "Time.", "OS."]
	for path: String in _sim_files():
		var n: int = 0
		for code: String in _code_lines(path):
			n += 1
			for b: String in banned:
				assert_false(code.contains(b), "%s:%d uses %s" % [path, n, b])


func test_sim_code_has_no_plain_division() -> void:
	for path: String in _sim_files():
		var n: int = 0
		for code: String in _code_lines(path):
			n += 1
			assert_false(code.contains("/"), "%s:%d uses '/': use FixedMath.floor_div" % [path, n])


func test_sim_code_has_no_floats() -> void:
	for path: String in _sim_files():
		var n: int = 0
		for code: String in _code_lines(path):
			n += 1
			assert_false(code.contains("float"), "%s:%d uses float" % [path, n])
