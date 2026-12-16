## Start menu (playable build): the Tutorial first, then a free night from one of the three test setups (GDD §11: level 3 + 20 gold, 4 + 30, 5 + 40),
## your partner, the Night Effect and the enemy type, then play one night. "Continue" loads the night
## saved between fights. Controller first (d-pad / stick, A, B); keyboard does the same.
extends Control

const NIGHT_SCENE: String = "res://scenes/night/night_screen.tscn"

var content: ContentSet = preload("res://data/run1_content.tres")
var _menu: MenuList
var _settings: SettingsMenu
var _setup: int = 0
var _partner: int = 0
var _effect: int = 0      # 0 none, 1 random, 2.. the 8 Night Effects
var _enemy: int = 0       # 0 random, 1.. the 4 enemy types
var _effect_row: MenuList.Row
var _veteran: bool = false
var _gallery: Gallery
var _unlocks: UnlocksMenu


func _ready() -> void:
	Settings.current().apply_audio()
	# Back at the menu: no run is being played (a saved run stays on disk for Continue).
	RunFlow.run = null
	RunFlow.day = null
	Audio.music("menu")
	Audio.ambience("amb_day")
	# The 3D board behind the menu.
	var backdrop := Board3D.new()
	add_child(backdrop)
	_menu = MenuList.new()
	_menu.close_on_back = false
	_menu.dim_alpha = 0.55
	_menu.title = "I Got Summoned to Another World to Save the Princess"
	_menu.footer = "▲ ▼ pick · ◀ ▶ change · A confirm · mouse works too"
	_menu.add_button("Tutorial (start here)", _tutorial, "A guided first night: buying, traits, fighting, combining, Level Up and more.")
	if RunFlow.has_save():
		_menu.add_button("Continue the run", _continue_run, "Back to where you stopped: the day shop or the next prep.")
	var partners: PackedStringArray = PackedStringArray()
	for u: UnitData in content.romance_options():
		partners.append("%s (%s)" % [u.display_name, u.title])
	_menu.add_choice("Partner", partners, 0, func(i: int) -> void: _partner = i, "She stays on your side every night. Isolde is a good first pick.")
	_menu.add_button("New run", _new_run, "4 nights with a day before each night (no day 1 on your first run). Uses the partner above.")
	_menu.add_choice("Veteran start", PackedStringArray(["Off", "On"]), 0, func(i: int) -> void: _veteran = i == 1, "On: every system is on from the start (Level Up, events, nerfs).")
	if FileAccess.file_exists(SaveSystem.RUN_PATH):
		_menu.add_button("Continue the saved night", _continue, "Picks up at the next prep (a fight that was running plays again).")
	var setups: PackedStringArray = PackedStringArray()
	for i: int in 3:
		setups.append(NightOptions.setup_name(i))
	_menu.add_choice("Night", setups, 0, _on_setup, "Which night to play: night 1, 2 or 3, with that night's level and gold.")
	var effects: PackedStringArray = PackedStringArray(["None", "Random"])
	for e: NightEffectData in content.night_effects:
		effects.append(e.display_name)
	_effect_row = _menu.add_choice("Night Effect", effects, 0, func(i: int) -> void: _effect = i, "Tonight's buff. Night 1 normally has none.",
		func(i: int) -> bool: return i >= 2 and not TonightsUnits.active_traits(content.units).has(content.night_effects[i - 2].buff_trait))
	var enemies: PackedStringArray = PackedStringArray(["Random"])
	for e: EnemyTypeData in content.enemy_types:
		enemies.append(e.display_name)
	_menu.add_choice("Enemies", enemies, 0, func(i: int) -> void: _enemy = i)
	_menu.add_button("Play a night", _start)
	_menu.add_button("Unlocks", func() -> void: _menu.visible = false; _unlocks.open(), "Spend Unlock Points from your runs on new units, relics and more.")
	_menu.add_button("Gallery", func() -> void: _menu.visible = false; _gallery.open(), "Every chat and scene you have opened, and what the rest need.")
	_menu.add_button("Settings", func() -> void: _menu.visible = false; _settings.visible = true; _settings.redraw())
	_menu.add_button("Quit", func() -> void: get_tree().quit())
	add_child(_menu)
	_unlocks = UnlocksMenu.new()
	add_child(_unlocks)
	_unlocks.visible = false
	_unlocks.closed.connect(func() -> void: _menu.visible = true; _menu.redraw())
	_gallery = Gallery.new()
	add_child(_gallery)
	_gallery.visible = false
	_gallery.closed.connect(func() -> void: _menu.visible = true; _menu.redraw())
	_settings = SettingsMenu.new()
	add_child(_settings)
	_settings.visible = false
	_settings.closed.connect(func() -> void: _menu.visible = true; _menu.redraw())
	_on_setup(0)


func _on_setup(i: int) -> void:
	_setup = i
	var o: NightOptions = NightOptions.setup(i)
	_effect = 0
	if o.night_effect != NightOptions.NONE:
		for k: int in content.night_effects.size():
			if content.night_effects[k].id == o.night_effect:
				_effect = k + 2
	_effect_row.index = _effect
	_menu.redraw()


func _start() -> void:
	var o: NightOptions = NightOptions.setup(_setup)
	o.partner = content.romance_options()[_partner].id
	o.night_effect = [NightOptions.NONE, NightOptions.ROLL][_effect] if _effect < 2 else content.night_effects[_effect - 2].id
	o.enemy_type = NightOptions.ROLL if _enemy == 0 else content.enemy_types[_enemy - 1].id
	NightScreen.pending_options = o
	get_tree().change_scene_to_file(NIGHT_SCENE)


func _new_run() -> void:
	get_tree().change_scene_to_file(RunFlow.new_run(content.romance_options()[_partner].id, _veteran))


func _continue_run() -> void:
	var scene: String = RunFlow.continue_run()
	if scene == "":
		RunFlow.close_run()
		get_tree().reload_current_scene()
		return
	get_tree().change_scene_to_file(scene)


func _tutorial() -> void:
	NightScreen.pending_options = Tutorial.options()
	get_tree().change_scene_to_file(NIGHT_SCENE)


func _continue() -> void:
	NightScreen.continue_save = true
	get_tree().change_scene_to_file(NIGHT_SCENE)
