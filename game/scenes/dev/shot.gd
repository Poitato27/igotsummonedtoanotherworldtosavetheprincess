## Dev tool: renders a scene and saves a PNG.
## xvfb-run -a godot --path game --rendering-driver opengl3 -s res://scenes/dev/shot.gd -- <scene.tscn> <out.png> [frames] [setup method]
extends SceneTree


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scene_path: String = args[0]
	var out: String = args[1]
	var frames: int = int(args[2]) if args.size() > 2 else 20
	var call: String = args[3] if args.size() > 3 else ""
	root.theme = Period.theme()
	var node: Node = (load(scene_path) as PackedScene).instantiate() if scene_path.ends_with(".tscn") else (load(scene_path) as GDScript).new()
	root.add_child(node)
	if call != "" and node.has_method(call):
		node.call(call)
	for i: int in frames:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(out)
	print("saved ", out, " ", img.get_size())
	quit()
