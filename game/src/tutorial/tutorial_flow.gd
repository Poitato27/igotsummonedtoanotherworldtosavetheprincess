## The tutorial's screens (GDD section 7): the offer on a new player's first "New run", the arrival scene and
## the tutorial run, and Isolde's Heart 1 before the run end. The rules are in Tutorial.
class_name TutorialFlow
extends RefCounted

## Isolde's Heart 1 at the end of the tutorial run counts as seen, and her bond reaches it.
static func heart_seen(p: Profile) -> void:
	p.hearts_seen[Tutorial.ADVISOR] = maxi(1, Bond.hearts_seen(p, Tutorial.ADVISOR))
	p.bond[Tutorial.ADVISOR] = maxi(Bond.HEART_STEP, Bond.bond_of(p, Tutorial.ADVISOR))
	p.save()


## "New run" for a player who hasn't played the tutorial: asks to play it or skip it.
static func offer(host: Node) -> Control:
	var box := OfferBox.new()
	var tree := Engine.get_main_loop() as SceneTree
	var on: Node = host if host != null else tree.current_scene
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.name = "TutorialOffer"
	on.add_child(layer)
	box.host = on
	layer.add_child(box)
	box.chose.connect(func(play: bool) -> void:
		if play:
			start(on)
		else:
			Tutorial.skip(Game.profile)
			Game.goto(Game.NEW_RUN))
	return box


## Plays the arrival scene (once) over `host`, then starts the tutorial run.
static func start(host: Node) -> void:
	var scene: Array[Dictionary] = StoryText.arrival()
	if host != null and not scene.is_empty() and not StoryText.seen("arrival"):
		var p := EveningPlayer.play_over(host, EveningPlayer.first_speaker(scene), scene, "Greywall")
		p.finished.connect(func() -> void:
			StoryText.mark_seen("arrival")
			begin())
		return
	begin()


## Makes the tutorial run and opens its night.
static func begin() -> void:
	Game.run = TutorialRun.make(Game.content, int(Time.get_unix_time_from_system()))
	Game.night = Game.run.start_night()
	Game.watch_run()
	Game.goto(Game.NIGHT)


## The tutorial night is over: Isolde's Heart 1 plays over `host`, then the run end screen.
static func end_night(host: Node) -> void:
	var scene: Array[Dictionary] = StoryText.heart(Tutorial.ADVISOR, 1)
	var p: Profile = Game.profile
	if host == null or scene.is_empty() or (p != null and Bond.hearts_seen(p, Tutorial.ADVISOR) >= 1):
		if p != null and not scene.is_empty():
			heart_seen(p)
		Game.goto(Game.RUN_END)
		return
	var d: UnitData = Game.content.unit_by_id(Tutorial.ADVISOR)
	AudioDirector.cue(&"sting_heart")
	var player := EveningPlayer.play_over(host, d, scene, "Heart 1 with %s" % (d.short_name if d != null else "Isolde"), "heart_1")
	player.finished.connect(func() -> void:
		if p != null:
			heart_seen(p)
		Game.goto(Game.RUN_END))


## The tutorial offer: one line, "Play it" (the focus) and the small "Skip tutorial". B / Esc closes it.
class OfferBox extends Control:
	signal chose(play: bool)

	var host: Node
	var play_button: IronButton
	var skip_button: IronButton

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		theme = Period.theme()
		add_to_group(&"focus_overlay")
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, 0.5)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
		var p := PeriodPanel.new()
		p.title = "Your first night"
		p.title_size = 28
		p.pad = Vector4(36, 8, 36, 24)
		p.custom_minimum_size = Vector2(560, 0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 20)
		p.add_child(v)
		var q := Period.label(Tips.line("offer"), Period.BODY, Period.INK)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.custom_minimum_size = Vector2(480, 0)
		v.add_child(q)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 28)
		play_button = IronButton.new()
		play_button.text = Tips.line("offer_play")
		play_button.font_size = Period.LARGE
		play_button.custom_minimum_size = Vector2(170, 50)
		play_button.pressed.connect(_answer.bind(true))
		row.add_child(play_button)
		skip_button = IronButton.new()
		skip_button.text = Tips.line("offer_skip")
		skip_button.font_size = Period.CAPTION
		skip_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		skip_button.pressed.connect(_answer.bind(false))
		row.add_child(skip_button)
		v.add_child(row)
		var c := CenterContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.add_child(p)
		add_child(c)
		restore_focus()

	func restore_focus() -> void:
		if play_button != null:
			play_button.grab_focus()

	func _answer(play: bool) -> void:
		_close()
		chose.emit(play)

	func _close() -> void:
		if is_queued_for_deletion():
			return
		remove_from_group(&"focus_overlay")
		var layer: Node = get_parent()
		if layer is CanvasLayer:
			layer.queue_free()
		else:
			queue_free()

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel") and not e.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close()
			if host != null and is_instance_valid(host) and host.has_method("restore_focus"):
				host.call_deferred("restore_focus")
