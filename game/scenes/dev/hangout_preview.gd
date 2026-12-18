## Dev: the Hang Out screens with some bond, for screenshots. Pass a setup method to shot.gd:
## (none) the Hang Out screen, day = the day screen with a heart ready, evening / heart = an evening playing.
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var run := RunState.new(Game.content, 4, &"isolde")
	run.skip_first_night()
	run.gold = 14
	Game.run = run
	var p: Profile = Bond.profile()
	p.bond = {&"isolde": 41, &"maren": 12, &"greta": 6, &"kes": 27, &"wren": 3}
	p.hearts_seen = {&"isolde": 1, &"kes": 1}
	p.hearts_ready = {&"isolde": 1}



func _process(_d: float) -> void:
	if get_child_count() == 0 and not has_meta("mode"):
		set_meta("mode", "list")
		Hangout.open(&"", self)


func day() -> void:
	set_meta("mode", "day")
	await (Engine.get_main_loop() as SceneTree).process_frame
	add_child((load("res://scenes/day.tscn") as PackedScene).instantiate())


func evening() -> void:
	set_meta("mode", "evening")
	await (Engine.get_main_loop() as SceneTree).process_frame
	var d: UnitData = Game.content.unit_by_id(&"greta")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	add_child(EveningPlayer.make(d, ShortEvenings.lines_for(ShortEvenings.pick(&"greta", rng), d.short_name), d.short_name))


func heart() -> void:
	set_meta("mode", "heart")
	await (Engine.get_main_loop() as SceneTree).process_frame
	var d: UnitData = Game.content.unit_by_id(&"isolde")
	var lines: Array[String] = ["[Heart 2 for Isolde is being written]"]
	add_child(EveningPlayer.make(d, lines, "Heart 2 · Isolde"))
