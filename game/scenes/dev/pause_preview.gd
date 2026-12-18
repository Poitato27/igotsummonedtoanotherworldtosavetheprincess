## Dev: the day screen with the pause menu and settings open, for screenshots.
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child((load("res://scenes/day.tscn") as PackedScene).instantiate())
	await get_tree().process_frame
	Game.open_pause()
	await get_tree().process_frame
	Game.get("_pause").call("_open_settings")
