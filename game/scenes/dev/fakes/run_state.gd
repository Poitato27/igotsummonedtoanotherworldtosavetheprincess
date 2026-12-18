## DEV FAKE of the LOGIC agent's RunState (contract API), just enough to drive the screens.
class_name RunState
extends RefCounted

var content: ContentSet
var night: int = 1
var gold: int = 10
var castle_health: int = 60
var castle_max: int = 60
var keep_tier: int = 1
var advisor: StringName
var story_mode: bool = false
var ledger: Dictionary = {"castle_income": 5, "interest": 0, "combat": 0, "spent": 0}
var board: Dictionary = {}
var bench: Array[OwnedUnit] = []
var rng := RandomNumberGenerator.new()
var _bought: Dictionary = {}


func _init(p_content: ContentSet, run_seed: int, p_advisor: StringName, p_story: bool = false) -> void:
	content = p_content
	rng.seed = run_seed
	advisor = p_advisor
	story_mode = p_story
	bench.resize(9)
	if story_mode:
		castle_max += 20
		castle_health = castle_max


func night_kind(n: int) -> StringName:
	if n == 10:
		return &"final"
	if n == 5:
		return &"boss"
	if n == 1:
		return &"calm"
	return &"hard" if n % 3 == 0 else &"normal"


func enemy_type_for(n: int) -> EnemyTypeData:
	var e := EnemyTypeData.new()
	var names: Array[String] = ["Raiders", "Archers", "Shieldmen"]
	var rules: Array[String] = ["fast, and they hit hard in the first 5 seconds.", "they go for your back row first.", "slow, but they take less damage from spells."]
	e.id = StringName(names[n % 3].to_lower())
	e.display_name = names[n % 3]
	e.rule_text = rules[n % 3]
	e.color = Color("8e2a22")
	return e


func modifiers_for(n: int) -> Array[NightModifierData]:
	var out: Array[NightModifierData] = []
	if n >= 2:
		var m := NightModifierData.new()
		m.id = &"full_moon"
		m.display_name = "Full moon"
		m.rule_text = "enemies attack 10% faster."
		out.append(m)
	if n >= 4:
		var f := NightModifierData.new()
		f.id = &"frost"
		f.display_name = "Frost"
		f.rule_text = "spells need 10 more mana."
		out.append(f)
	return out


func team_size() -> int:
	return 2 + keep_tier + mini(night / 3, 3)


func keep_price() -> int:
	return 0 if keep_tier >= 4 else 10 + keep_tier * 8


func upgrade_keep() -> bool:
	var p: int = keep_price()
	if p == 0 or gold < p:
		return false
	gold -= p
	ledger["spent"] = int(ledger["spent"]) + p
	keep_tier += 1
	return true


func ready_to_buy() -> Array[DayBuy]:
	var out: Array[DayBuy] = []
	var rows: Array = [
		[&"feast", "Feast", "Your units get +10% health tonight.", 8, "Kitchens"],
		[&"drill", "Drill", "Your units get +10% attack tonight.", 8, "Training Field"],
		[&"keep", "Upgrade Keep", "One more unit on the board.", keep_price(), "Keep"],
		[&"repair", "Repair", "Fix 10 castle health.", 6, "Walls"],
	]
	for r: Array in rows:
		if r[0] == &"keep" and keep_price() == 0:
			continue
		if _bought.has(r[0]):
			continue
		var b := DayBuy.new()
		b.id = r[0]
		b.display_name = r[1]
		b.effect_text = r[2]
		b.price = r[3]
		b.building = r[4]
		out.append(b)
	return out


func buy_day(id: StringName) -> bool:
	if id == &"keep":
		return upgrade_keep()
	for b: DayBuy in ready_to_buy():
		if b.id == id and gold >= b.price:
			gold -= b.price
			ledger["spent"] = int(ledger["spent"]) + b.price
			if id == &"repair":
				castle_health = mini(castle_max, castle_health + 10)
			_bought[id] = true
			return true
	return false


func start_night() -> NightState:
	return NightState.new(self)


func end_night() -> void:
	night += 1
	_bought.clear()
	var interest: int = mini(gold / 10, 5)
	ledger = {"castle_income": 5, "interest": interest, "combat": 0, "spent": 0}
	gold += 5 + interest


func is_over() -> bool:
	return castle_health <= 0 or night > 10


func won() -> bool:
	return castle_health > 0 and night > 10
