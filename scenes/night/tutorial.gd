## The tutorial night: a fixed night 1 (same units and shops every time) with a guide that walks a new
## player through buying, traits, placing, fighting, combining, Level Up, reroll, selling and the
## Midnight Bonus. Each step either waits for "A: next" or for the player to do the thing.
## While a step waits for a thing, other actions are blocked with a short hint, so nobody gets lost.
## After the last step the night goes on as a normal night.
class_name Tutorial
extends RefCounted

## The tutorial's fixed start. Shops come from `forced_shops` in order (first shop, after fight 1,
## the reroll), then the normal random shop takes over.
static func options() -> NightOptions:
	var o := NightOptions.new()
	o.run_seed = 20261216
	o.night = 1
	o.run_number = 2
	o.start_level = 3
	o.start_gold = 10
	o.partner = &"knight_commander"
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	o.auto_place = true
	o.tutorial = true
	o.forced_tonight = PackedStringArray(["gate_spearman", "castle_archer", "flame_squire", "flame_acolyte",
		"shieldbearer", "ember_archer", "royal_physician", "battle_priest", "court_mage"])
	o.forced_shops = [
		PackedStringArray(["gate_spearman", "gate_spearman", "castle_archer", "flame_squire", "shieldbearer"]),
		PackedStringArray(["gate_spearman", "ember_archer", "royal_physician", "flame_acolyte", "shieldbearer"]),
		PackedStringArray(["shieldbearer", "battle_priest", "castle_archer", "flame_squire", "ember_archer"]),
	]
	return o


## One guide step.
## mode: the screen mode it shows in ("prep", "midnight", "result").
## wait: "next" (press A) or a goal: "buy:<slot>", "own:<id>:<n>", "star:<id>:<n>", "board:<id>", "fight", "level", "reroll".
## allow: actions allowed while it waits ("confirm" = buy/pick/place, "sell", "lock", "reroll", "level_up", "ready").
## point: where to point ("card<n>", "level", "reroll", "partner", "unit:<id>", "" = nowhere).
class Step:
	extends RefCounted
	var text: String
	var mode: String
	var wait: String
	var allow: PackedStringArray
	var point: String

	func _init(p_text: String, p_mode: String, p_wait: String, p_allow: PackedStringArray = PackedStringArray(), p_point: String = "") -> void:
		text = p_text
		mode = p_mode
		wait = p_wait
		allow = p_allow
		point = p_point


var steps: Array[Step] = []
var index: int = 0
var _start_level: int = 0
var _start_rerolls: int = 0


func _init() -> void:
	var S := Step
	steps = [
		S.new("[b]Welcome![/b] Every night, enemies attack the castle. Your units fight them on this board, like TFT. Win the fights to keep the castle safe.", "prep", "next"),
		S.new("This is [color=#ff7aa0]Isolde ♥[/color], your partner. She fights at your side every night. You can't sell her.", "prep", "next", PackedStringArray(), "partner"),
		S.new("Let's hire some help. The shop is at the bottom. Buy [b]Hilde[/b], the Gate Spearman: point at her card and press {A}.", "prep", "buy:0", PackedStringArray(["confirm"]), "card0"),
		S.new("Bought units walk onto the board when there is room. Now buy the [b]second Hilde[/b].", "prep", "own:gate_spearman:2", PackedStringArray(["confirm"]), "card1"),
		S.new("Look at the [b]traits[/b] on the left. Hilde and Isolde are both [b]Knights[/b] and [b]Royal Guard[/b]. 2 different units turn a trait on: now your Knights get more armor.", "prep", "next"),
		S.new("Now buy [b]Nell[/b], the Castle Archer. Your board is full (3 units at level 3), so she waits on the [b]bench[/b] for now.", "prep", "own:castle_archer:1", PackedStringArray(["confirm"]), "card2"),
		S.new("You can move units: point at one, press {A} to pick it up, point at a hex and press {A} to put it down. Tanky units go in front.", "prep", "next", PackedStringArray(["confirm"])),
		S.new("The dark ghosts on the far side are the [b]next wave[/b]. When you are ready, hold {READY} to fight.", "prep", "fight", PackedStringArray(["confirm", "ready"])),
		S.new("[b]Fight over![/b] Every fight gives gold, and a win gives a bit more. A lost fight costs castle health (the red bar, top left).", "prep", "next"),
		S.new("[b]3 copies[/b] of the same unit combine into a stronger [b]2★[/b] unit. Buy the third Hilde!", "prep", "star:gate_spearman:2", PackedStringArray(["confirm"]), "card0"),
		S.new("Hilde is now 2★: more health and more damage. Combining is the main way to get strong.", "prep", "next", PackedStringArray(), "unit:gate_spearman"),
		S.new("Your board has room again. Nell is waiting on the [b]bench[/b]: point at her, press {A} to pick her up, then put her on the back row with {A}.", "prep", "board:castle_archer", PackedStringArray(["confirm"]), "unit:castle_archer"),
		S.new("[b]Level Up[/b] lets you put one more unit on the board. Press {LEVEL} or click Level Up.", "prep", "level", PackedStringArray(["level_up"]), "level"),
		S.new("[b]Reroll[/b] gives you 5 new units for 2 gold. Press {REROLL} or click Reroll.", "prep", "reroll", PackedStringArray(["reroll"]), "reroll"),
		S.new("Buy what you like and fill the new spot. Units with a ★ glow fit your team. Then hold {READY} to fight.", "prep", "fight", PackedStringArray(["confirm", "ready", "reroll", "level_up", "lock", "sell"])),
		S.new("Good! To [b]sell[/b] a unit, point at it and hold {SELL}. You get back what you paid. [b]Lock[/b] ({LOCK} tap) keeps the shop for the next fight.", "prep", "next"),
		S.new("[b]Midnight Bonus![/b] Halfway through the night you get a free gift. It is random, so make the most of it.", "midnight", "next"),
		S.new("You know the basics. The last fight of the night is the [b]big fight[/b], led by an elite (!). Good luck, Commander!", "prep", "next"),
	]


func current() -> Step:
	return steps[index] if index < steps.size() else null


func done() -> bool:
	return index >= steps.size()


## Text with the right button names for the input in use.
func text(pad: bool) -> String:
	var s: Step = current()
	if s == null:
		return ""
	var t: String = s.text
	var names: Dictionary[String, String] = {"{A}": KeyBindings.shown("A", "Space", pad) + ("" if pad else " / click"),
		"{READY}": KeyBindings.shown("R2", "C", pad), "{LEVEL}": KeyBindings.shown("L2", "Z", pad),
		"{REROLL}": KeyBindings.shown("X", "R", pad), "{SELL}": KeyBindings.shown("Y", "F", pad), "{LOCK}": KeyBindings.shown("Y", "F", pad)}
	for k: String in names:
		t = t.replace(k, "[b]%s[/b]" % names[k])
	return t


func shows_in(mode_name: String) -> bool:
	var s: Step = current()
	return s != null and s.mode == mode_name


## True when the action must wait (the screen then shows a hint).
func blocks(action: String, mode_name: String) -> bool:
	var s: Step = current()
	if s == null:
		return false
	if s.mode != mode_name:
		return false
	return not s.allow.has(action)


## Press A on a "next" step.
func next() -> void:
	var s: Step = current()
	if s != null and s.wait == "next":
		_advance(null)


## Moves to the next step; goals then measure what changed from here.
func _advance(state: NightState) -> void:
	index += 1
	if state != null:
		begin(state)


## Checks the goal of the current step; moves on when it is met. Returns true when the step changed.
func update(state: NightState, fight_started: bool) -> bool:
	var s: Step = current()
	if s == null:
		return false
	var parts: PackedStringArray = s.wait.split(":")
	var met: bool = false
	match parts[0]:
		"buy":
			met = state.owned_count(StringName(_shop_id(int(parts[1]))), 1) > 0
		"own":
			met = state.owned_count(StringName(parts[1]), 1) >= int(parts[2])
		"star":
			met = _has_star(state, StringName(parts[1]), int(parts[2]))
		"board":
			for h: int in state.board:
				if state.board[h].data.id == StringName(parts[1]):
					met = true
		"fight":
			met = fight_started
		"level":
			met = state.level() > _start_level
		"reroll":
			met = state.rerolls > _start_rerolls
	if met:
		_advance(state)
		return true
	return false


## Begins tracking a step (sets the level and reroll counts it compares against).
func begin(state: NightState) -> void:
	_start_level = state.level()
	_start_rerolls = state.rerolls


func _shop_id(slot: int) -> String:
	var first: PackedStringArray = options().forced_shops[0]
	return first[slot] if slot < first.size() else ""


static func _has_star(state: NightState, id: StringName, star: int) -> bool:
	for h: int in state.board:
		if state.board[h].data.id == id and state.board[h].star >= star:
			return true
	for b: OwnedUnit in state.bench:
		if b != null and b.data.id == id and b.star >= star:
			return true
	return false
