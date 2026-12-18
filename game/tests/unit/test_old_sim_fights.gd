## Build step 1 check (GDD section 14): the new fight sim gives the same results as the old balanced
## sim on 100 stored fights. tests/golden/old_sim_fights.json was made with the old game's sim
## (branch archive/main-2026-12-18), using the same 20 units on both sides and the old enemy types.
## If a fight rule changes on purpose, this test stops matching: say so in the PR and remake the file.
## Unit traits that changed on purpose after the old sim (so each trait fits who the unit is) are set
## back to the old lists here, so this test keeps checking the fight rules and not the roster.
extends GutTest

const OLD_IDS: Dictionary = {
	"castle_archer": &"nell", "elven_ranger": &"lira", "flame_acolyte": &"tilly", "flame_squire": &"tobin",
	"gate_spearman": &"hilde", "gate_warden": &"wren", "elven_druid": &"thalia", "ember_archer": &"dario",
	"royal_physician": &"elodie", "shieldbearer": &"magda", "wildfire_scout": &"kes", "battle_priest": &"agnes",
	"court_mage": &"maren", "knight_commander": &"isolde", "merc_captain": &"greta", "flame_spellblade": &"sera",
	"pyromancer": &"zara", "royal_champion": &"roland", "flame_high_priestess": &"celeste", "winter_duchess": &"astrid",
}

## Traits as they were in the old sim, for units whose traits changed since.
const OLD_TRAITS: Dictionary = {
	&"wren": [&"royal_guard", &"mage", &"archer"],
	&"elodie": [&"royal_guard", &"mage", &"cleric"],
	&"thalia": [&"elven", &"cleric"],
	&"maren": [&"order_of_the_flame", &"mage", &"cleric"],
}


func _fights() -> Array:
	var f := FileAccess.open("res://tests/golden/old_sim_fights.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _enemy_type(d: Dictionary) -> EnemyTypeData:
	if d.is_empty():
		return null
	var et := EnemyTypeData.new()
	et.id = StringName(d.id)
	et.target_rule = int(d.target_rule)
	et.health_pm = int(d.health_pm)
	et.armor_bonus = int(d.armor_bonus)
	et.attack_speed_pm = int(d.attack_speed_pm)
	et.early_attack_pm = int(d.early_attack_pm)
	et.early_ticks = int(d.early_ticks)
	et.ability_taken_pm = int(d.ability_taken_pm)
	et.move_ticks = int(d.move_ticks)
	return et


func _unit(cs: ContentSet, old_id: String) -> UnitData:
	var id: StringName = OLD_IDS[old_id]
	var u: UnitData = cs.unit_by_id(id)
	if not OLD_TRAITS.has(id):
		return u
	u = u.duplicate()
	var t: Array[TraitData] = []
	for tid: StringName in OLD_TRAITS[id]:
		t.append(cs.trait_by_id(tid))
	u.traits = t
	return u


func _setup(f: Dictionary) -> FightSetup:
	var cs: ContentSet = FightKit.content()
	var s := FightSetup.new()
	s.config = cs.config
	s.rng_seed = int(f.seed)
	s.is_boss = bool(f.boss_clock)
	s.enemy_type = _enemy_type(f.enemy_type)
	s.record_events = true
	for p: Array in f.player:
		s.player.append(UnitPlacement.new(_unit(cs, p[0]), int(p[1]), int(p[2])))
	for p: Array in f.enemies:
		var e := UnitPlacement.new(_unit(cs, p[0]), int(p[1]), int(p[2]))
		e.rule_x = int(p[3])
		s.enemies.append(e)
	return s


func test_there_are_100_stored_fights() -> void:
	assert_eq(_fights().size(), 100)


func test_new_sim_matches_the_old_sim_on_every_stored_fight() -> void:
	var bad: int = 0
	for i: int in _fights().size():
		var f: Dictionary = _fights()[i]
		var r: FightResult = CombatSim.new(_setup(f)).run()
		var same: bool = r.outcome == int(f.outcome) and r.ticks == int(f.ticks) \
				and r.threat_alive == int(f.threat_alive) and r.units_alive == int(f.units_alive) \
				and r.enemies_alive == int(f.enemies_alive) and r.player_damage == int(f.player_damage) \
				and r.enemy_damage == int(f.enemy_damage) and str(r.event_hash) == String(f.event_hash)
		if not same:
			bad += 1
			gut.p("fight %d differs: outcome %d/%d ticks %d/%d hash %d/%s" % [i, r.outcome, int(f.outcome), r.ticks, int(f.ticks), r.event_hash, f.event_hash])
	assert_eq(bad, 0, "fights that differ from the old sim")
