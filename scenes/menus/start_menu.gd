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
var _perk: int = 0
## 0 Normal, 1 Easy, 2.. levels 1-5.
var _difficulty: int = 0
var _difficulty_row: MenuList.Row
var _partner_row: MenuList.Row
## Assist (GDD §6): preset row + one row each. Index into ASSIST_CASTLE / ASSIST_ENEMY / retry.
const ASSIST_CASTLE: Array[int] = [0, 20, 40]
const ASSIST_ENEMY: Array[int] = [1000, 850, 700, 550]
var _assist: Array[int] = [0, 0, 0]
var _assist_rows: Array[MenuList.Row] = []
## Run-start toggle "Castle Works: All / Off" (GDD §6).
var _works_on: bool = true
var _perk_row: MenuList.Row
var _profile: Profile
var _meta: MetaContent = preload("res://data/meta/meta_content.tres")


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
	_menu.footer = "▲ ▼ pick · ◀ ▶ change · {A} confirm · mouse works too"
	_menu.add_button("Tutorial (start here)", _tutorial, "A guided first night: buying, traits, fighting, combining, Level Up and more.")
	if RunFlow.has_save():
		_menu.add_button("Continue the run", _continue_run, "Back to where you stopped: the day shop or the next prep.")
	var partners: PackedStringArray = PackedStringArray()
	for u: UnitData in content.romance_options():
		partners.append("%s (%s)" % [u.display_name, u.title])
	_profile = Profile.load_or_new(RunFlow.profile_path) if RunFlow.saving else Profile.new()
	UnitModel.outfits = _profile.outfits.duplicate()
	_partner_row = _menu.add_choice("Partner", partners, 0, func(i: int) -> void: _partner = i; _fix_perk(); _fix_difficulty(), "")
	var perks := PackedStringArray()
	for p: StartingPerkData in _meta.starting_perks:
		perks.append(p.display_name)
	_perk_row = _menu.add_choice("Starting perk", perks, 0, func(i: int) -> void: _perk = i; _fix_perk(), "", func(i: int) -> bool: return not _perk_open(i))
	var assist_row: MenuList.Row = _menu.add_choice("Assist", PackedStringArray(["Off", "Story", "Story+"]), 0, _assist_preset,
		"Story: castle +40, enemies 70%, retry a lost night once. Story+: enemies 55%, retry every night.")
	_assist_rows.append(_menu.add_choice("· Castle health", PackedStringArray(["+0", "+20", "+40"]), 0, func(i: int) -> void: _assist[0] = i; _fix_difficulty(), "Extra castle health (on top of Walls)."))
	_assist_rows.append(_menu.add_choice("· Enemy strength", PackedStringArray(["100%", "85%", "70%", "55%"]), 0, func(i: int) -> void: _assist[1] = i; _fix_difficulty(), "How strong the enemies are."))
	_assist_rows.append(_menu.add_choice("· Retry a lost night", PackedStringArray(["Off", "Once", "Every night"]), 0, func(i: int) -> void: _assist[2] = i; _fix_difficulty(), "When the castle falls, play that night again from its start."))
	var levels := PackedStringArray(["Normal", "Easy"])
	for i: int in range(1, _meta.max_difficulty + 1):
		levels.append("Level %d" % i)
	_difficulty_row = _menu.add_choice("Difficulty", levels, 0, func(i: int) -> void: _difficulty = i; _fix_difficulty(), "",
		func(i: int) -> bool: return i == 1 or (i >= 2 and (_assisted() or i - 1 > MetaRules.max_open_difficulty(_meta, _profile, _partner_id()))))
	_menu.add_choice("Castle Works", PackedStringArray(["All", "Off"]), 0, func(i: int) -> void: _works_on = i == 0,
		"Off: play without your Castle Works. A win still counts at its level and gets a Bare mark.")
	_menu.add_button("New run", _new_run, "4 nights with a day before each night (no day 1 on your first run). Uses the partner above.")
	_menu.add_choice("Veteran start", PackedStringArray(["Off", "On"]), 0, func(i: int) -> void: _veteran = i == 1; _fix_perk(), "On: every system is on from the start (Level Up, events, nerfs).")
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
	_menu.add_button("Roll of Arms", func() -> void: _menu.visible = false; _unlocks.open(), "Spend Unlock Points on Castle Works, relics and starting perks.")
	if not Settings.current().hide_gallery:
		_menu.add_button("Gallery", func() -> void: _menu.visible = false; _gallery.open(), "Every chat and scene you have opened, and what the rest need.")
	_menu.add_button("Settings", func() -> void: _menu.visible = false; _settings.visible = true; _settings.redraw())
	_menu.add_button("Quit", func() -> void: get_tree().quit())
	add_child(_menu)
	_unlocks = UnlocksMenu.new()
	add_child(_unlocks)
	_unlocks.visible = false
	_unlocks.closed.connect(func() -> void:
		_profile = Profile.load_or_new(RunFlow.profile_path) if RunFlow.saving else _unlocks.profile
		_menu.visible = true
		_fix_perk())
	_gallery = Gallery.new()
	add_child(_gallery)
	_gallery.visible = false
	_gallery.closed.connect(func() -> void: _menu.visible = true; _menu.redraw())
	_settings = SettingsMenu.new()
	add_child(_settings)
	_settings.visible = false
	_settings.closed.connect(func() -> void: _menu.visible = true; _menu.redraw())
	_on_setup(0)
	_fix_perk()
	_fix_difficulty()
	if _profile.story_next:
		# The "Next run with Story help?" offer was taken (GDD §6).
		assist_row.index = 1
		_assist_preset(1)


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
	var perk: StringName = _meta.starting_perks[_perk].id if _perk_open(_perk) else &""
	var level: int = _difficulty - 1 if _difficulty >= 2 else 0
	if _assisted():
		level = 0
	var assist: Array[int] = [ASSIST_CASTLE[_assist[0]], ASSIST_ENEMY[_assist[1]], _assist[2]]
	get_tree().change_scene_to_file(RunFlow.new_run(_partner_id(), _veteran, 0, perk, level, false, _works_on, assist))


func _assisted() -> bool:
	return _assist != [0, 0, 0]


func _assist_preset(i: int) -> void:
	var presets: Array = [[0, 0, 0], [2, 2, 1], [2, 3, 2]]
	_assist.assign(presets[i])
	for k: int in 3:
		_assist_rows[k].index = _assist[k]
	_fix_difficulty()


func _partner_id() -> StringName:
	return content.romance_options()[_partner].id


## What each difficulty adds (GDD §6). Each level keeps the rules of the levels below it.
static func difficulty_help(i: int, open_max: int) -> String:
	match i:
		0:
			return "The normal game." + (" Win a run to open Level 1." if open_max == 0 else "")
		1:
			return "Castle health 60. Unlock Points x0.75."
		2:
			return "Level 1: enemies are 10% stronger (15% on nights 2-3). Points +10%."
		3:
			return "Level 2: castle health -15, Heal costs more, plus Level 1. Points +20%."
		4:
			return "Level 3: Reroll costs 3, plus Levels 1-2. Points +30%."
		5:
			return "Level 4: enemies are 12% stronger again, plus Levels 1-3. Points +40%."
		6:
			return "Level 5: no final boss retry, enemies +5% health, plus Levels 1-4. Points +50%."
	return ""


func _fix_difficulty() -> void:
	var open_max: int = MetaRules.max_open_difficulty(_meta, _profile, _partner_id())
	_partner_row.help = "She stays on your side every night. %s" % MetaRules.climb_line(_meta, _profile, _partner_id())
	if _difficulty == 1 or (_difficulty >= 2 and (_assisted() or _difficulty - 1 > open_max)):
		_difficulty = 0
	_difficulty_row.index = _difficulty
	_difficulty_row.help = difficulty_help(_difficulty, open_max)
	_menu.redraw()


func _perk_open(i: int) -> bool:
	var id: StringName = _meta.starting_perks[i].id
	for p: StartingPerkData in RunFlow.open_starting_perks(_profile, content.romance_options()[_partner].id, _veteran):
		if p.id == id:
			return true
	return false


## Keeps the starting perk row on an open perk, with its text as the help line.
func _fix_perk() -> void:
	if not _perk_open(_perk):
		_perk = 0
	_perk_row.index = _perk
	var p: StartingPerkData = _meta.starting_perks[_perk]
	_perk_row.help = "%s. Buy more on the Roll of Arms." % p.text
	_menu.redraw()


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
