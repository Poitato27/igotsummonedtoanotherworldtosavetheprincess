## Makes the run-1 data (M2a): 8 traits, the 18 starter units from writing/roster.csv, 8 Night Effects,
## 10 Midnight Bonuses, the 4 enemy types (GDD v1.6 rules) and data/run1_content.tres.
##   godot --headless --path . -s tools/data/gen_run1.gd
## Names, ages and Heart 3 traits come from writing/roster.csv; card texts from writing/night_effects.csv
## and writing/midnight_bonuses.csv. Numbers (abilities, trait bonuses) live here and in the .tres files:
## after the first run, tune the .tres files in the editor or change this script and run it again.
extends SceneTree

const K := EffectData.Kind
const T := AbilityData.Target
const R := UnitData.Role

var traits: Dictionary = {}


func eff(kind: int, value: int = 0, dur: int = 0, radius: int = 0, stat: int = 0) -> EffectData:
	var e := EffectData.new()
	e.kind = kind as EffectData.Kind
	e.value = value
	e.duration_ticks = dur
	e.radius = radius
	e.stat = stat as Stat.Kind
	return e


func ab(name: String, text: String, target: int, effects: Array[EffectData]) -> AbilityData:
	assert(text.length() <= 90, "ability text too long: " + text)
	var a := AbilityData.new()
	a.display_name = name
	a.text = text
	a.target = target as AbilityData.Target
	a.effects = effects
	return a


func make_trait(id: String, name: String, type: int, text: String, main: int, tiers: Array, bstat: int, bvals: Array, special: int, svals: Array, max_stacks: int, effect_ticks: int, color: String) -> void:
	var t := TraitData.new()
	t.id = StringName(id)
	t.display_name = name
	t.type = type as TraitData.Type
	t.text = text
	t.main_stat = main as Stat.Kind
	t.tiers = PackedInt32Array(tiers)
	t.bonus_stat = bstat as Stat.Kind
	t.bonus_values = PackedInt32Array(bvals)
	t.special = special as TraitData.Special
	t.special_values = PackedInt32Array(svals)
	t.max_stacks = max_stacks
	t.effect_ticks = effect_ticks
	t.color = Color(color)
	var path: String = "res://data/run1/traits/%s.tres" % id
	ResourceSaver.save(t, path)
	traits[id] = load(path)


func trait_id(name: String) -> String:
	return {"Royal Guard": "royal_guard", "Order of the Flame": "order_of_the_flame", "Elven": "elven",
		"Knight": "knight", "Archer": "archer", "Mage": "mage", "Cleric": "cleric", "Rogue": "rogue"}[name]


func read_csv(path: String) -> Array[Dictionary]:
	var f := FileAccess.open(path, FileAccess.READ)
	var head: PackedStringArray = f.get_csv_line()
	var out: Array[Dictionary] = []
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() < head.size():
			continue
		var d: Dictionary = {}
		for i: int in head.size():
			d[head[i]] = row[i]
		out.append(d)
	return out


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/run1/traits")
	DirAccess.make_dir_recursive_absolute("res://data/run1/units")
	DirAccess.make_dir_recursive_absolute("res://data/run1/night_effects")
	DirAccess.make_dir_recursive_absolute("res://data/run1/midnight")
	var S := Stat.Kind
	var SP := TraitData.Special
	var CL := TraitData.Type.CLASS
	var OR := TraitData.Type.ORIGIN

	# ---- 8 traits (run 1 uses the first 6, first two tiers; GDD §4)
	make_trait("knight", "Knight", CL, "Knights get +20 / +45 armor.", S.ARMOR, [2, 4], S.ARMOR, [20, 45], SP.NONE, [], 0, 0, "6f8fb3")
	make_trait("archer", "Archer", CL, "Each attack gives Archers +5% / +10% attack speed (max 5 times).", S.ATTACK_SPEED, [2, 4], S.NONE, [], SP.ATTACK_SPEED_STACKS, [50, 100], 5, 0, "6fb36f")
	make_trait("mage", "Mage", CL, "Mage abilities hit and heal 20% / 50% harder.", S.ABILITY_POWER, [2, 4], S.ABILITY_POWER, [200, 500], SP.NONE, [], 0, 0, "8f6fc8")
	make_trait("cleric", "Cleric", CL, "All your units start with a 100 / 220 shield for 6 s. Clerics heal 20% / 40% more.", S.HEALING, [2, 3], S.HEALING, [200, 400], SP.TEAM_SHIELD_AT_START, [100, 220], 0, 120, "e0e0a0")
	make_trait("rogue", "Rogue", CL, "Rogues jump to the back line and land big hits. (Comes with their units.)", S.CRIT, [2, 4], S.NONE, [], SP.NONE, [], 0, 0, "5a5a7a")
	make_trait("royal_guard", "Royal Guard", OR, "Royal Guard get +15% / +30% health.", S.HEALTH, [2, 4], S.HEALTH, [150, 300], SP.NONE, [], 0, 0, "c9a640")
	make_trait("order_of_the_flame", "Order of the Flame", OR, "Flame units' attacks burn for 20% / 40% of their attack each second, for 3 s.", S.BURN, [3, 5], S.NONE, [], SP.BURN_ON_HIT, [200, 400], 0, 60, "d0603a")
	make_trait("elven", "Elven", OR, "Elven units dodge some attacks. (Comes with their units.)", S.DODGE, [2, 4, 6], S.NONE, [], SP.NONE, [], 0, 0, "6ab08a")

	# ---- 18 starter units: abilities built only from the 12 shared effects (text <= 90 characters)
	var abilities: Dictionary = {
		"gate_warden": [R.ARCHER, "Wr", ab("Ward Bolt", "Shoots the target for 180 damage and stuns it for 1 s.", T.CURRENT_ENEMY, [eff(K.PROJECTILE), eff(K.DAMAGE, 180), eff(K.STUN, 0, 20)])],
		"gate_spearman": [R.KNIGHT, "Hi", ab("Shield Up", "Gets a 150 shield for 3 s and taunts enemies next to her for 2 s.", T.SELF, [eff(K.SHIELD, 150, 60), eff(K.AREA, 0, 0, 1), eff(K.TAUNT, 0, 40)])],
		"flame_squire": [R.KNIGHT, "To", ab("Burning Strike", "Hits the target for 140 damage and burns it for 40 a second for 3 s.", T.CURRENT_ENEMY, [eff(K.DAMAGE, 140), eff(K.BURN, 40, 60)])],
		"castle_archer": [R.ARCHER, "Ne", ab("Lucky Shot", "Shoots the target for 200 damage.", T.CURRENT_ENEMY, [eff(K.PROJECTILE), eff(K.DAMAGE, 200)])],
		"flame_acolyte": [R.CLERIC, "Ot", ab("Small Flame", "Heals the most hurt ally for 200.", T.LOWEST_HEALTH_ALLY, [eff(K.HEAL, 200)])],
		"royal_physician": [R.CLERIC, "El", ab("Blue Light", "Heals the most hurt ally for 240 and shields it for 120 for 3 s.", T.LOWEST_HEALTH_ALLY, [eff(K.HEAL, 240), eff(K.SHIELD, 120, 60)])],
		"wildfire_scout": [R.ARCHER, "Ke", ab("Fire Arrow", "Shoots the target for 180 damage and burns it for 50 a second for 4 s.", T.CURRENT_ENEMY, [eff(K.PROJECTILE), eff(K.DAMAGE, 180), eff(K.BURN, 50, 80)])],
		"shieldbearer": [R.KNIGHT, "Ma", ab("Tower Shield", "Gets a 300 shield for 4 s.", T.SELF, [eff(K.SHIELD, 300, 80)])],
		"ember_archer": [R.ARCHER, "Da", ab("Ember Volley", "Hits the target and enemies next to it for 150 damage.", T.CURRENT_ENEMY, [eff(K.PROJECTILE), eff(K.AREA, 0, 0, 1), eff(K.DAMAGE, 150)])],
		"knight_commander": [R.KNIGHT, "Is", ab("Hold the Gate", "Shields the most hurt ally and allies next to it for 200 for 4 s.", T.LOWEST_HEALTH_ALLY, [eff(K.AREA, 0, 0, 1), eff(K.SHIELD, 200, 80)])],
		"court_mage": [R.MAGE, "Mr", ab("Fireball", "Hits the target and enemies next to it for 260 damage.", T.CURRENT_ENEMY, [eff(K.PROJECTILE), eff(K.AREA, 0, 0, 1), eff(K.DAMAGE, 260)])],
		"merc_captain": [R.ARCHER, "Gr", ab("Heavy Bolt", "Shoots the farthest enemy in range for 380 damage.", T.FARTHEST_ENEMY_IN_RANGE, [eff(K.PROJECTILE), eff(K.DAMAGE, 380)])],
		"battle_priest": [R.CLERIC, "Ag", ab("Prayer and Hammer", "Heals the most hurt ally for 280 and gives it +30% armor for 4 s.", T.LOWEST_HEALTH_ALLY, [eff(K.HEAL, 280), eff(K.BUFF, 300, 80, 0, S.ARMOR)])],
		"flame_spellblade": [R.KNIGHT, "Se", ab("Flame Duel", "Hits the target for 420 damage and burns it for 60 a second for 3 s.", T.CURRENT_ENEMY, [eff(K.DAMAGE, 420), eff(K.BURN, 60, 60)])],
		"royal_champion": [R.KNIGHT, "Ro", ab("Champion's Stand", "Gets a 400 shield for 4 s and stuns enemies next to him for 1.5 s.", T.SELF, [eff(K.SHIELD, 400, 80), eff(K.AREA, 0, 0, 1), eff(K.STUN, 0, 30)])],
		"pyromancer": [R.MAGE, "Za", ab("Big Boom", "Hits the target and enemies within 2 hexes for 300 damage.", T.CURRENT_ENEMY, [eff(K.PROJECTILE), eff(K.AREA, 0, 0, 2), eff(K.DAMAGE, 300)])],
		"winter_duchess": [R.KNIGHT, "As", ab("Frozen Road", "Hits enemies within 2 hexes for 300 damage and stuns them for 1.5 s.", T.SELF, [eff(K.AREA, 0, 0, 2), eff(K.DAMAGE, 300), eff(K.STUN, 0, 30)])],
		"flame_high_priestess": [R.CLERIC, "Ce", ab("Sunrise", "Heals the most hurt ally and allies next to it for 350.", T.LOWEST_HEALTH_ALLY, [eff(K.AREA, 0, 0, 1), eff(K.HEAL, 350)])],
	}
	var units: Array[UnitData] = []
	for row: Dictionary in read_csv("res://writing/roster.csv"):
		if row["availability"] != "run1":
			continue
		var id: String = row["id"]
		var spec: Array = abilities[id]
		var u := UnitData.new()
		u.id = StringName(id)
		u.display_name = row["name"]
		u.title = row["title"]
		u.cost = int(row["cost"])
		u.role = spec[0] as UnitData.Role
		u.short_name = spec[1]
		u.ability = spec[2]
		u.age = int(row["age"])
		u.romance_no = int(row["romance_no"]) if row["romance_no"] != "" else 0
		u.origin = traits[trait_id(row["origin"])]
		var cls: Array[TraitData] = []
		for c: String in row["classes"].split(";"):
			cls.append(traits[trait_id(c)])
		u.classes = cls
		if row["heart3_trait"] != "":
			u.heart3_trait = traits[trait_id(row["heart3_trait"])]
		# Placeholder color: origin color, lighter for cheap units.
		var base: Color = u.origin.color
		u.color = base.lerp(Color.WHITE, 0.35 - 0.06 * float(u.cost))
		var path: String = "res://data/run1/units/%s.tres" % id
		ResourceSaver.save(u, path)
		units.append(load(path))
	assert(units.size() == 18, "18 starter units")

	# ---- 8 Night Effects (writing/night_effects.csv)
	var ne_spec: Dictionary = {
		"fog": ["rogue", 0, "knight"], "blood_moon": ["order_of_the_flame", 0, "cleric"],
		"holy_night": ["cleric", 1, "rogue"], "iron_rain": ["knight", 0, "order_of_the_flame"],
		"the_king_rides_out": ["royal_guard", 0, "elven"], "elven_moon": ["elven", 1, "mage"],
		"storm": ["mage", 0, "archer"], "hunters_moon": ["archer", 0, "royal_guard"],
	}
	var effects: Array[NightEffectData] = []
	for row: Dictionary in read_csv("res://writing/night_effects.csv"):
		var spec: Array = ne_spec[row["id"]]
		var e := NightEffectData.new()
		e.id = StringName(row["id"])
		e.display_name = row["name"]
		e.flavor = row["flavor"]
		e.buff_trait = StringName(spec[0])
		e.buff_kind = NightEffectData.BuffKind.TRAIT_COUNT if spec[1] == 1 else NightEffectData.BuffKind.MAIN_STAT
		e.buff_value = 1 if spec[1] == 1 else 150
		e.nerf_trait = StringName(spec[2])
		e.nerf_value = -150
		e.buff_text = row["buff"]
		e.nerf_text = row["nerf"]
		var path: String = "res://data/run1/night_effects/%s.tres" % row["id"]
		ResourceSaver.save(e, path)
		effects.append(load(path))

	# ---- 10 Midnight Bonuses (writing/midnight_bonuses.csv)
	var MB := MidnightBonusData.Kind
	var mb_spec: Dictionary = {
		"gold_6": [MB.GOLD, 6], "level_up": [MB.LEVEL, 1], "war_banner": [MB.WAR_BANNER, 1],
		"free_2star": [MB.FREE_2STAR, 0], "free_rerolls": [MB.FREE_REROLLS, 3], "pick_free": [MB.PICK_FREE, 2],
		"health_boost": [MB.HEALTH_BOOST, 250], "reinforcements": [MB.REINFORCEMENTS, 2],
		"armory": [MB.ARMORY, 100], "heart3_rally": [MB.HEART3_RALLY, 1],
	}
	var bonuses: Array[MidnightBonusData] = []
	for row: Dictionary in read_csv("res://writing/midnight_bonuses.csv"):
		var spec: Array = mb_spec[row["id"]]
		var m := MidnightBonusData.new()
		m.id = StringName(row["id"])
		m.kind = spec[0] as MidnightBonusData.Kind
		m.value = spec[1]
		m.giver = row["giver"]
		m.card_text = row["card_text"]
		m.enabled = m.kind != MB.PICK_FREE   # needs the pick card (M4)
		var path: String = "res://data/run1/midnight/%s.tres" % row["id"]
		ResourceSaver.save(m, path)
		bonuses.append(load(path))

	# ---- Enemy types: one rule each (GDD v1.6 §4). Shared with the M1 content.
	var blurbs: Dictionary = {}
	for row: Dictionary in read_csv("res://writing/enemies.csv"):
		blurbs[row["id"]] = row["blurb"]
	var types: Array[EnemyTypeData] = []
	for spec: Array in [
		["shieldwall", "Shieldwall", "Take 20% less damage from abilities.", [&"mage", &"order_of_the_flame"], "8a8a8a"],
		["raiders", "Raiders", "+20% attack speed, +20% damage in the first 5 s.", [&"archer"], "b34040"],
		["engineers", "Engineers", "+20 armor, -10% attack speed.", [&"rogue"], "a07a3a"],
		["ambushers", "Ambushers", "Jump to your ranged units and hit them first.", [&"archer", &"mage"], "6a3a8a"],
	]:
		var e := EnemyTypeData.new()
		e.id = StringName(spec[0])
		e.display_name = spec[1]
		e.style = blurbs[spec[0]]
		e.rule_text = spec[2]
		var counters: Array[StringName] = []
		counters.assign(spec[3])
		e.counter_tags = counters
		e.color = Color(spec[4])
		match spec[0]:
			"shieldwall":
				e.ability_taken_pm = 800
			"raiders":
				e.attack_speed_pm = 1200
				e.early_attack_pm = 1200
				e.early_ticks = 100
			"engineers":
				e.armor_bonus = 20
				e.attack_speed_pm = 900
			"ambushers":
				e.target_rule = EnemyTypeData.TargetRule.BACKLINE_FIRST
		var path: String = "res://data/enemies/type_%s.tres" % spec[0]
		ResourceSaver.save(e, path)
		types.append(load(path))

	var m1: ContentSet = load("res://data/m1_content.tres")
	var cs := ContentSet.new()
	cs.config = load("res://data/config/economy.tres")
	cs.units = units
	for id: String in ["knight", "archer", "mage", "cleric", "rogue", "royal_guard", "order_of_the_flame", "elven"]:
		cs.traits.append(traits[id])
	for u: UnitData in m1.enemy_templates:
		if u.threat > 1:
			cs.elite_templates.append(u)
		else:
			cs.enemy_templates.append(u)
	cs.enemy_types = types
	cs.night_effects = effects
	cs.midnight_bonuses = bonuses
	ResourceSaver.save(cs, "res://data/run1_content.tres")
	print("run1 data ok: %d units, %d traits, %d night effects, %d midnight bonuses" % [units.size(), cs.traits.size(), effects.size(), bonuses.size()])
	quit()
