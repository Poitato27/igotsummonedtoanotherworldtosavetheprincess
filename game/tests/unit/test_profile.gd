## Profile: what you keep between runs, saved as JSON.
extends GutTest

const TEST_PATH := "user://test_profile.json"


func after_each() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)


func test_new_profile_defaults() -> void:
	var p := Profile.load_or_new(TEST_PATH)
	assert_eq(p.renown, 0)
	assert_eq(p.castle_level, 1)
	assert_eq(p.building_level(&"keep"), 1)
	assert_eq(p.building_level(&"bank"), 0)
	assert_false(p.tutorial_done)


func test_save_and_load_round_trip() -> void:
	var p := Profile.load_or_new(TEST_PATH)
	p.renown = 123
	p.castle_level = 3
	p.buildings[&"bank"] = 2
	p.bond[&"isolde"] = 7
	p.hearts_seen[&"maren"] = 2
	p.hearts_ready[&"maren"] = 1
	p.runs_won = 1
	p.runs_played = 4
	p.tutorial_done = true
	p.save()
	var q := Profile.load_or_new(TEST_PATH)
	assert_eq(q.renown, 123)
	assert_eq(q.castle_level, 3)
	assert_eq(q.building_level(&"bank"), 2)
	assert_eq(q.building_level(&"keep"), 1)
	assert_eq(q.bond.get(&"isolde"), 7)
	assert_true(q.bond.keys()[0] is StringName, "keys come back as StringName")
	assert_eq(q.hearts_seen.get(&"maren"), 2)
	assert_eq(q.hearts_ready.get(&"maren"), 1)
	assert_eq(q.runs_won, 1)
	assert_eq(q.runs_played, 4)
	assert_true(q.tutorial_done)
	assert_eq(q.to_dict(), p.to_dict())


func test_broken_file_gives_new_profile() -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	var p := Profile.load_or_new(TEST_PATH)
	assert_eq(p.renown, 0)
