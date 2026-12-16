## Data checks for the run-1 content (GDD §8 "Data checks": the build fails if these break).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")
const BANNED: Array[String] = ["capped", "buff limit", "threat", "planned level", "tier", "trait count"]
const STARTERS: Array[StringName] = [&"knight", &"archer", &"mage", &"cleric", &"royal_guard", &"order_of_the_flame"]


func test_18_units_5_4_4_3_2() -> void:
	var n := PackedInt32Array([0, 0, 0, 0, 0])
	for u: UnitData in K.run1().units:
		n[u.cost - 1] += 1
	assert_eq(n, PackedInt32Array([5, 4, 4, 3, 2]))


func test_everyone_is_an_adult_and_romance_options_are_21_plus() -> void:
	for u: UnitData in K.run1().units:
		assert_gte(u.age, 18, "%s is an adult" % u.id)
		if u.is_romance():
			assert_gte(u.age, 21, "%s: romance options are 21+" % u.id)


func test_8_romance_options_with_a_heart3_trait() -> void:
	var opts: Array[UnitData] = K.run1().romance_options()
	assert_eq(opts.size(), 8)
	for u: UnitData in opts:
		assert_not_null(u.heart3_trait, String(u.id))
		assert_eq(u.classes.size(), 2, "%s: romance options have 1 origin + 2 classes" % u.id)


func test_all_6_starter_traits_are_active_on_run_1() -> void:
	var active: Dictionary[StringName, bool] = TonightsUnits.active_traits(K.run1().units)
	for t: StringName in STARTERS:
		assert_true(active.has(t), "%s: 4+ units, 2+ costing 1-2" % t)
	assert_false(active.has(&"rogue"))
	assert_false(active.has(&"elven"))


func test_run1_traits_use_their_first_two_steps() -> void:
	var want: Dictionary = {&"knight": [2, 4], &"archer": [2, 4], &"mage": [2, 4], &"royal_guard": [2, 4], &"cleric": [2, 3], &"order_of_the_flame": [3, 5]}
	for t: TraitData in K.run1().traits:
		if want.has(t.id):
			assert_eq(Array(t.tiers), want[t.id], String(t.id))
			if t.bonus_stat != Stat.Kind.NONE:
				assert_eq(t.bonus_values.size(), t.tiers.size())
			if t.special != TraitData.Special.NONE:
				assert_eq(t.special_values.size(), t.tiers.size())
		assert_ne(t.main_stat, Stat.Kind.NONE)


func test_abilities_use_only_shared_effects_and_short_text() -> void:
	for u: UnitData in K.run1().units:
		assert_not_null(u.ability, String(u.id))
		assert_lte(u.ability.text.length(), 90, "%s ability text <= 90 characters" % u.id)
		for e: EffectData in u.ability.effects:
			assert_ne(e.kind, EffectData.Kind.SUMMON, "SUMMON is not built yet")


func test_each_trait_is_buffed_once_and_nerfed_once() -> void:
	var buffed: Dictionary[StringName, int] = {}
	var nerfed: Dictionary[StringName, int] = {}
	for e: NightEffectData in K.run1().night_effects:
		buffed[e.buff_trait] = buffed.get(e.buff_trait, 0) + 1
		nerfed[e.nerf_trait] = nerfed.get(e.nerf_trait, 0) + 1
	for t: TraitData in K.run1().traits:
		assert_eq(buffed.get(t.id, 0), 1, "%s buffed once" % t.id)
		assert_eq(nerfed.get(t.id, 0), 1, "%s nerfed once" % t.id)


func test_every_partner_has_4_legal_night_effects() -> void:
	for p: UnitData in K.run1().romance_options():
		var o := NightOptions.new()
		o.night = 2
		o.run_number = 3
		var n: int = NightState.legal_night_effects(K.run1(), o, p).size()
		assert_gte(n, 4, "%s has %d legal Night Effects" % [p.id, n])


func test_every_buff_leaves_2_enemy_types() -> void:
	for e: NightEffectData in K.run1().night_effects:
		var n: int = 0
		for t: EnemyTypeData in K.run1().enemy_types:
			if not t.counter_tags.has(e.buff_trait):
				n += 1
		assert_gte(n, 2, String(e.id))


func test_card_lengths() -> void:
	for m: MidnightBonusData in K.run1().midnight_bonuses:
		assert_lte(m.card_text.length(), 120, "%s card <= 120 characters" % m.id)
	assert_eq(K.run1().midnight_bonuses.size(), 10)
	assert_eq(K.run1().night_effects.size(), 8)


func test_player_facing_text_has_no_banned_words() -> void:
	var cs: ContentSet = K.run1()
	var texts: PackedStringArray = PackedStringArray()
	for u: UnitData in cs.units:
		texts.append_array([u.display_name, u.title, u.ability.display_name, u.ability.text])
	for t: TraitData in cs.traits:
		texts.append_array([t.display_name, t.text])
	for e: EnemyTypeData in cs.enemy_types:
		texts.append_array([e.display_name, e.style, e.rule_text])
	for e: NightEffectData in cs.night_effects:
		texts.append_array([e.display_name, e.flavor, e.buff_text, e.nerf_text])
	for m: MidnightBonusData in cs.midnight_bonuses:
		texts.append(m.card_text)
	for o: int in 3:
		texts.append(NightOptions.setup_name(o))
	var re := RegEx.new()
	for txt: String in texts:
		for w: String in BANNED:
			re.compile("(?i)\\b" + w + "\\b")
			assert_null(re.search(txt), "banned word '%s' in: %s" % [w, txt])
