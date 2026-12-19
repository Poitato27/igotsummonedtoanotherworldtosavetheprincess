extends GutTest
## Talk plates (src/ui/talk_plate.gd): every heroine's waist-up plate and faces, round portraits cut from
## them, the advisor on the day screen's wall, the faces in scenes, and the Start a run picture.

const HEROINES: Array[StringName] = [&"isolde", &"maren", &"greta", &"elodie", &"sera", &"wren", &"kes", &"astrid"]


func before_each() -> void:
	StoryText.reset("")
	StoryText.no_files()


func after_all() -> void:
	StoryText.reset(StoryText.SEEN_PATH)
	StoryText._seen_loaded = false
	Game.run = null


func test_every_heroine_has_a_plate_with_every_face() -> void:
	for id: StringName in HEROINES:
		assert_true(TalkPlate.has_plate(id), "%s has a plate" % id)
		var plain: Texture2D = TalkPlate.texture(id)
		assert_not_null(plain)
		for f: StringName in TalkPlate.FACES:
			var t: Texture2D = TalkPlate.texture(id, f)
			assert_not_null(t, "%s %s" % [id, f])
			assert_eq(t.resource_path, TalkPlate.path(id, f), "%s %s is its own picture" % [id, f])
			assert_eq(t.get_size(), plain.get_size())


func test_missing_face_or_plate_falls_back() -> void:
	assert_eq(TalkPlate.texture(&"isolde", &"no_such_face").resource_path, TalkPlate.path(&"isolde"))
	assert_false(TalkPlate.has_plate(&"brannoc"), "units other than heroines have no plate")
	assert_null(TalkPlate.texture(&"brannoc", &"smile"))


func test_round_portraits_come_from_the_plate_face() -> void:
	for id: StringName in HEROINES:
		var d: UnitData = Game.content.unit_by_id(id)
		var f: Array = Portrait.face_for(d)
		var t: Texture2D = f[0]
		var crop: Rect2 = f[1]
		assert_eq(t.resource_path, TalkPlate.path(id), "%s's portrait is cut from her plate" % id)
		assert_true(crop.has_area())
		assert_true(Rect2(Vector2.ZERO, t.get_size()).encloses(crop), "%s's face crop stays on the picture" % id)
		assert_lt(crop.position.y, t.get_size().y * 0.3, "%s's crop is at the top (her face)" % id)


func test_other_units_keep_their_bust_portrait() -> void:
	var d: UnitData = Game.content.unit_by_id(&"brannoc")
	if d == null or not ResourceLoader.exists("res://art/units/brannoc/bust.png"):
		pass_test("no bust to check")
		return
	assert_eq((Portrait.face_for(d)[0] as Texture2D).resource_path, "res://art/units/brannoc/bust.png")


func test_face_for_a_line() -> void:
	assert_eq(TalkPlate.face_for_line("She laughs, a real laugh, low and surprised."), &"laugh")
	assert_eq(TalkPlate.face_for_line("\"Oh.\" She blushes and looks away."), &"shy")
	assert_eq(TalkPlate.face_for_line("She smiles at you."), &"smile")
	assert_eq(TalkPlate.face_for_line("\"Hold the gate.\""), &"", "no clue: her plain face")
	assert_eq(TalkPlate.face_for_line("She smiles.", "sad"), &"sad", "the writer's face wins")
	assert_eq(TalkPlate.face_for_line("She smiles.", "wink"), &"smile", "an unknown face is ignored")


func test_dawn_face() -> void:
	assert_eq(TalkPlate.face_for_dawn("clean"), &"smile")
	assert_eq(TalkPlate.face_for_dawn("heavy_loss"), &"sad")
	assert_eq(TalkPlate.face_for_dawn("breached"), &"surprised")
	assert_eq(TalkPlate.face_for_dawn("plain"), &"")
	var day: GDScript = preload("res://scenes/day.gd")
	var r := RunState.new(Game.content, 3, &"kes")
	r.skip_first_night()
	r.night_log = [{"castle_start": 60, "castle_end": 60, "losses": 0}]
	assert_eq(day.call("dawn_mood", r), "clean")
	r.night_log = [{"castle_start": 60, "castle_end": 45, "losses": 2}]
	assert_eq(day.call("dawn_mood", r), "heavy_loss")
	r.castle_health = 1
	assert_eq(day.call("dawn_mood", r), "breached")


func test_every_advisor_stands_on_the_wall() -> void:
	for id: StringName in HEROINES:
		var r := RunState.new(Game.content, 5, id)
		r.skip_first_night()
		r.night_log = [{"castle_start": 60, "castle_end": 60, "losses": 0}]
		Game.run = r
		var scene: Node = (load("res://scenes/day.tscn") as PackedScene).instantiate()
		add_child(scene)
		await wait_process_frames(2)
		var fig: TextureRect = scene.get("_figure")
		assert_not_null(fig, "%s has a figure on the wall" % id)
		if fig != null:
			assert_eq(fig.texture.resource_path, TalkPlate.path(id, &"smile"), "%s smiles after a clean night" % id)
		var medals: int = 0
		for c: Node in scene.get_children():
			if c is Portrait:
				medals += 1
		assert_eq(medals, 0, "no round medal stands in for %s" % id)
		scene.free()
	Game.run = null


func test_scene_faces_follow_the_lines_and_the_speaker() -> void:
	var scene: Array[Dictionary] = StoryText.lines_from([
		{"who": "isolde", "line": "\"Good evening.\""},
		{"who": "", "line": "She laughs."},
		{"who": "you", "line": "\"What's funny?\""},
		{"who": "maren", "line": "\"Nothing at all,\" Maren says, and blushes."},
		{"who": "isolde", "line": "\"Go to bed.\"", "face": "angry"},
	])
	assert_eq(String(scene[4].get("face", "")), "angry", "lines_from keeps the writer's face")
	var d: UnitData = Game.content.unit_by_id(&"isolde")
	var e: EveningPlayer = EveningPlayer.make_scene(d, scene, "Heart 1")
	add_child_autofree(e)
	await wait_process_frames(2)
	assert_eq(e.figures, [&"isolde", &"isolde", &"isolde", &"maren", &"isolde"] as Array[StringName])
	assert_eq(e.faces, [&"", &"laugh", &"laugh", &"shy", &"angry"] as Array[StringName])
	var fig: TextureRect = e.get("_figure")
	assert_eq(fig.texture.resource_path, TalkPlate.path(&"isolde"))
	e.advance()
	e.advance()
	assert_eq(fig.texture.resource_path, TalkPlate.path(&"isolde", &"laugh"))
	for i: int in 4:
		e.advance()
	assert_eq(fig.texture.resource_path, TalkPlate.path(&"maren", &"shy"), "Maren shows while she speaks")


func test_hang_out_evening_shows_her_plate() -> void:
	var d: UnitData = Game.content.unit_by_id(&"greta")
	var lines: Array[String] = ["\"Evening.\"", "Greta grins at you."]
	var e: EveningPlayer = EveningPlayer.make(d, lines, "Greta")
	add_child_autofree(e)
	await wait_process_frames(2)
	var fig: TextureRect = e.get("_figure")
	assert_not_null(fig, "a plate, not a round medal")
	assert_eq(fig.texture.resource_path, TalkPlate.path(&"greta"))
	e.advance()
	e.advance()
	assert_eq(fig.texture.resource_path, TalkPlate.path(&"greta", &"smile"))


func test_run_start_picture_uses_her_plate() -> void:
	var hp: Control = preload("res://scenes/new_run.gd").HeroPicture.new()
	add_child_autofree(hp)
	for id: StringName in HEROINES:
		hp.call("set_unit", Game.content.unit_by_id(id))
		var t: Texture2D = hp.get("_tex")
		assert_not_null(t)
		assert_true(t.resource_path.begins_with("res://art/units/%s/plate" % id), "%s: %s" % [id, t.resource_path])
