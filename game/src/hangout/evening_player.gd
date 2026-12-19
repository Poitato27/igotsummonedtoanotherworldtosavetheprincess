## Plays a Hang Out evening or a story scene: her picture on the left (her painted plate if we have one,
## else the same portrait as the Hang Out list), a parchment text box that fits its text, one line per click,
## with the speaker's name over a line when a scene names one. A / Enter / click goes on, B / Esc skips to
## the end.
class_name EveningPlayer
extends Control

signal finished

const PLATES := {&"isolde": "res://art/ui/plates/isolde.png", &"maren": "res://art/ui/plates/maren_front.png"}
const REVEAL_SECONDS: float = 0.5

var lines: Array[String] = []
## Who says each line ("" = no name shown). Same length as `lines`, or empty.
var speakers: Array[String] = []
var index: int = -1
## Per beat: "<unit id>/<voice key>" of its voiced line (AudioDirector.say), or "" for none.
var voice_ids: Array[String] = []
var _text: Label
var _who: Label
var _hint: Label
var _count: Label
var _tween: Tween
var _done: bool = false


## Builds the player for this unit and these lines. `heading` goes on the ribbon (her name, or
## "Heart 2 · Isolde").
static func make(d: UnitData, p_lines: Array[String], heading: String) -> EveningPlayer:
	var e := EveningPlayer.new()
	e.lines = p_lines
	e._build(d, heading)
	return e


## A written scene: [{"who", "line"}, ...] (StoryText.lines_from()). voice_key (e.g. "heart_2") voices each
## beat a heroine speaks with her baked line "<voice_key>_<beat number, 2 digits>" when there is one.
static func make_scene(d: UnitData, scene: Array[Dictionary], heading: String, voice_key: String = "") -> EveningPlayer:
	var ls: Array[String] = []
	var ws: Array[String] = []
	var vs: Array[String] = []
	for i: int in scene.size():
		var e: Dictionary = scene[i]
		var who: String = String(e.get("who", ""))
		ls.append(String(e.get("line", "")))
		ws.append(StoryText.speaker_name(who))
		vs.append(voice_id(who, voice_key, i) if voice_key != "" and AudioDirector.SPEAKERS.has(StringName(who)) else "")
	var p := make(d, ls, heading)
	p.speakers = ws
	p.voice_ids = vs
	return p


## The voice line id of beat `i` (from 0) of a scene: "isolde/heart_1_03". Keys match tools/voice/voice_rows.py.
static func voice_id(who: String, voice_key: String, i: int) -> String:
	return "%s/%s_%02d" % [who, voice_key, i + 1]


## Plays a written scene over everything on `host` (in its own top layer) and frees itself when it ends.
## `d` is the unit whose picture shows (null: none, for the narrator). Listen to `finished` for the end.
static func play_over(host: Node, d: UnitData, scene: Array[Dictionary], heading: String, voice_key: String = "") -> EveningPlayer:
	var layer := CanvasLayer.new()
	layer.layer = 30
	host.add_child(layer)
	var p := make_scene(d, scene, heading, voice_key)
	p.finished.connect(p._free_layer, CONNECT_DEFERRED)
	layer.add_child(p)
	return p


func _free_layer() -> void:
	var l: Node = get_parent()
	if l is CanvasLayer:
		l.queue_free()
	else:
		queue_free()


## The unit who speaks first in a scene (for its picture), or null.
static func first_speaker(scene: Array[Dictionary]) -> UnitData:
	var c: Variant = Game.get("content")
	if not (c is ContentSet):
		return null
	for e: Dictionary in scene:
		var d: UnitData = (c as ContentSet).unit_by_id(StringName(String(e.get("who", ""))))
		if d != null:
			return d
	return null


func _build(d: UnitData, heading: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Period.theme()
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0c0806")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var glow := _Glow.new()
	glow.tint = d.color if d != null else Period.GOLD
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	if d != null and PLATES.has(d.id):
		var tr := TextureRect.new()
		tr.texture = load(PLATES[d.id])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		tr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		tr.size = Vector2(520, 820)
		tr.position = Vector2(70, -820)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	elif d != null:
		var por := Portrait.new()
		por.radius = 150.0
		por.set_unit(d)   # the same face as on her Hang Out card
		por.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		por.position = Vector2(150, -260)
		por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(por)
	var box := PeriodPanel.new()
	box.title = heading
	box.ribbon_blue = true
	box.title_size = 28
	box.pad = Vector4(44, 10, 44, 22)
	# Anchored to the bottom and grows up: as tall as its text, no empty parchment.
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 520
	box.offset_right = -90
	box.offset_top = -60
	box.offset_bottom = -60
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	_who = Period.label("", Period.LARGE, Period.RED_TEXT, Period.XBOLD_FONT)
	_who.visible = false
	v.add_child(_who)
	_text = Period.label("", 26, Period.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(600, 0)
	v.add_child(_text)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	_count = Period.label("", Period.CAPTION, Period.INK2, Period.BOLD_FONT)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_count)
	var a := ButtonMark.new()
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(a)
	_hint = Period.label("Go on", Period.SMALL, Period.INK, Period.XBOLD_FONT)
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_hint)
	v.add_child(foot)


func _ready() -> void:
	grab_focus()
	advance()


## Shows the next line (or finishes the one still appearing). After the last line: finished.
func advance() -> void:
	if _done:
		return
	if _tween != null and _tween.is_running():
		_tween.kill()
		_text.visible_ratio = 1.0
		return
	index += 1
	if index >= lines.size():
		_finish()
		return
	_text.text = lines[index]
	_text.visible_ratio = 0.0
	_say(index)
	var who: String = speakers[index] if index < speakers.size() else ""
	_who.text = who
	_who.visible = who != ""
	_count.text = "%d of %d" % [index + 1, lines.size()]
	_hint.text = "Finish" if index == lines.size() - 1 else "Go on"
	if is_inside_tree():
		_tween = create_tween()
		_tween.tween_property(_text, "visible_ratio", 1.0, REVEAL_SECONDS)
	else:
		_text.visible_ratio = 1.0


func skip() -> void:
	if _done:
		return
	index = lines.size()
	_finish()


## Plays a beat's voiced line (nothing when it isn't baked), stopping the one before.
func _say(i: int) -> void:
	var a := AudioDirector.get_director()
	if a == null:
		return
	a.stop_voice()
	var vid: String = voice_ids[i] if i < voice_ids.size() else ""
	if vid == "":
		return
	var cut: int = vid.find("/")
	a.voice(StringName(vid.substr(0, cut)), vid.substr(cut + 1))


func _finish() -> void:
	var a := AudioDirector.get_director()
	if a != null:
		a.stop_voice()
	_done = true
	finished.emit()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
	elif e.is_action_pressed("ui_accept"):
		accept_event()
		advance()
	elif e.is_action_pressed("ui_cancel"):
		accept_event()
		skip()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down") or e.is_action_pressed("ui_focus_next") or e.is_action_pressed("ui_focus_prev"):
		accept_event()   # keep focus here


## The A button (or a click) that moves the scene on: a round green A, big enough to read from the couch.
class ButtonMark extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(30, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c + Vector2(0, 2), 14.0, Color(0, 0, 0, 0.35))
		draw_circle(c, 14.0, Color("1d2a1a"))
		draw_circle(c, 12.0, Color("4f8a3a"))
		draw_circle(c + Vector2(-2, -3), 7.0, Color(1, 1, 1, 0.12))
		Period.text_centered(self, Period.XBOLD_FONT, 18, "A", c, Color("f6f0dc"))


## Soft light in her house color behind her.
class _Glow extends Control:
	var tint: Color = Color.WHITE

	func _draw() -> void:
		var c := Vector2(330, size.y * 0.55)
		for i: int in 12:
			var t: float = float(i) / 12.0
			draw_circle(c, 520.0 * (1.0 - t), Color(tint, 0.018 + t * 0.012))
