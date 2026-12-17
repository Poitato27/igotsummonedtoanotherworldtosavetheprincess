## The way game code plays sound: Audio.play("buy"), Audio.music("fight"), Audio.ambience("amb_night").
## It finds the AudioManager autoload at run time, so scripts that use it also compile in tools that run
## with `godot -s` (where autoload names don't exist yet). With no AudioManager it does nothing.
class_name Audio
extends RefCounted


static func manager() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("AudioManager") if tree != null else null


## One-shot sound effect, UI click or Music stinger. False if it did not play.
static func play(id: String, pitch: float = 1.0) -> bool:
	var m: Node = manager()
	return m != null and bool(m.call("play", id, pitch))


## Music loop with a cross-fade. "" fades the music out.
static func music(id: String, fade: float = 1.2) -> void:
	var m: Node = manager()
	if m != null:
		m.call("play_music", id, fade)


## Background loop on the Ambience bus. "" fades it out.
static func ambience(id: String, fade: float = 2.0) -> void:
	var m: Node = manager()
	if m != null:
		m.call("play_ambience", id, fade)


## Settings: a short sample on the bus whose slider moved.
static func preview(bus_name: String) -> void:
	var m: Node = manager()
	if m != null:
		m.call("preview", bus_name)


## A voiced line (GDD §7): audio/vo/<speaker lowercase>/<key>.ogg, made by tools/voice/bake.py on the
## voice PC. False when the line isn't baked yet (the text still shows).
static func voice(speaker: String, key: String) -> bool:
	if not Settings.current().voice_on:
		return false
	var m: Node = manager()
	return m != null and bool(m.call("play_voice", voice_path(speaker, key)))


static func voice_path(speaker: String, key: String) -> String:
	return "res://audio/vo/%s/%s.ogg" % [speaker.to_lower(), key]
