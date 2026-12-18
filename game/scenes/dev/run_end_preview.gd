## Dev: the run end screen for a run lost on night 4, for screenshots.
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var run := RunState.new(Game.content, 4, &"isolde")
	run.night = 4
	run.castle_health = 0
	run.fights_won = 9
	Game.run = run
	add_child((load("res://scenes/run_end.tscn") as PackedScene).instantiate())
