## Checks a unit model (.glb) against docs/pipelines/unit-models.md before it goes into the game.
##   godot --headless --path . -s tools/art/check_unit_model.gd -- art/units3d/aldric/aldric.glb [kind=unit|romance|big|boss] [humanoid=no]
## Exit code 1 when any check fails.
extends SceneTree


func _initialize() -> void:
	var path: String = ""
	var kind: String = "unit"
	var humanoid: bool = true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kind="):
			kind = a.substr(5)
		elif a == "humanoid=no":
			humanoid = false
		else:
			path = a
	if path == "":
		print("Usage: -- <file.glb> [kind=unit|romance|big|boss] [humanoid=no]")
		quit(2)
		return
	var full: String = path if path.is_absolute_path() else ProjectSettings.globalize_path("res://" + path)
	var doc := GLTFDocument.new()
	var gstate := GLTFState.new()
	var err: Error = doc.append_from_file(full, gstate)
	if err != OK:
		print("FAIL  could not read %s (error %d)" % [path, err])
		quit(1)
		return
	var root: Node = doc.generate_scene(gstate)
	print("%s: %s" % [path, UnitModelCheck.summary(root)])
	var problems: PackedStringArray = UnitModelCheck.check(root, kind, humanoid)
	for p: String in problems:
		print("FAIL  " + p)
	if problems.is_empty():
		print("PASS  fits the unit model contract (%s)." % kind)
	root.free()
	quit(1 if not problems.is_empty() else 0)
