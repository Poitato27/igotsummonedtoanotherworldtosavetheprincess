extends GutTest
## Start a run: focus, the one difficulty row and its locks, and what "Start the run" passes on.

const SCENE := "res://scenes/new_run.tscn"

var _saved: Dictionary = {}


func before_each() -> void:
	_saved = Game.profile.to_dict()
	Game.profile.castle_level = 1
	Game.profile.runs_won = 0
	_set_open(0)


func after_each() -> void:
	Game.profile.from_dict(_saved)


func _set_open(level: int) -> void:
	if "difficulty_open" in Game.profile:
		Game.profile.set("difficulty_open", level)
	Game.profile.runs_won = 1 if level >= 1 else 0


func _open() -> Node:
	var scene: Node = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	return scene


func test_focus_starts_on_the_chosen_heroine() -> void:
	var scene: Node = await _open()
	var f: Control = get_viewport().gui_get_focus_owner()
	assert_not_null(f)
	assert_true(scene.is_ancestor_of(f), "focus is on this screen")
	assert_eq(f.get("unit").id, scene.call("selected_advisor"), "the focused medal is the chosen heroine")


func test_one_difficulty_row_with_story_normal_and_five_levels() -> void:
	var scene: Node = await _open()
	var chips: Array = scene.get("_chips")
	assert_eq(chips.size(), 7)
	var levels: Array[int] = []
	for c: Variant in chips:
		levels.append(int(c.get("level")))
	assert_eq(levels, [-1, 0, 1, 2, 3, 4, 5] as Array[int])


func test_new_profile_has_only_story_and_normal_open() -> void:
	var scene: Node = await _open()
	assert_true(scene.call("choose", -1), "Story is always open")
	assert_true(scene.call("choose", 0), "Normal is always open")
	for level: int in range(1, 6):
		assert_false(scene.call("choose", level), "level %d is locked" % level)
	assert_eq(scene.call("selected_difficulty"), 0)
	var chips: Array = scene.get("_chips")
	assert_true(chips[2].get("locked"), "level 1 shows a lock")


func test_a_win_on_normal_opens_level_1_only() -> void:
	_set_open(1)
	var scene: Node = await _open()
	assert_true(scene.call("choose", 1))
	assert_false(scene.call("choose", 2), "levels 2-5 need castle level 4")
	assert_eq(scene.call("selected_difficulty"), 1)


func test_higher_levels_need_castle_level_4() -> void:
	if not ("difficulty_open" in Game.profile):
		pending("Profile.difficulty_open isn't on main yet")
		return
	_set_open(3)
	Game.profile.castle_level = 3
	var scene: Node = await _open()
	assert_false(scene.call("choose", 2))
	Game.profile.castle_level = 4
	scene = await _open()
	assert_true(scene.call("choose", 3))
	assert_false(scene.call("choose", 4))


func test_start_passes_the_chosen_heroine_and_difficulty() -> void:
	var scene: Node = await _open()
	var got: Array = []
	scene.set("starter", func(advisor: StringName, difficulty: int) -> void: got.append_array([advisor, difficulty]))
	scene.call("pick", &"sera")
	scene.call("choose", -1)
	var seal: WaxSeal = scene.get("_start")
	seal.pressed.emit()
	assert_eq(got, [&"sera", -1])


func test_writer_text_or_fallback_shows() -> void:
	var scene: Node = await _open()
	var intro: Label = scene.get("_intro")
	assert_ne(intro.text, "")
	scene.call("pick", &"maren")
	var blurb: Label = scene.get("_blurb")
	assert_ne(blurb.text, "")
	var text: Dictionary = scene.call("load_text")
	if text.has("intro"):
		assert_eq(intro.text, text.intro, "the writer's intro shows")
