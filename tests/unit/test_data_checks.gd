## Data checks for M1 content (GDD §8 "Data checks": the build fails if these break).
extends GutTest

const BANNED: Array[String] = ["capped", "buff limit", "threat", "planned level", "tier", "trait count"]


func _cs() -> ContentSet:
	return FightTestKit.content()


func test_m1_has_6_units_and_3_traits() -> void:
	assert_eq(_cs().units.size(), 6)
	assert_eq(_cs().traits.size(), 3)


func test_every_unit_is_well_formed() -> void:
	var trait_ids: Array[StringName] = []
	for t: TraitData in _cs().traits:
		trait_ids.append(t.id)
	var ids: Dictionary[StringName, bool] = {}
	for u: UnitData in _cs().units:
		assert_false(ids.has(u.id), "unique id %s" % u.id)
		ids[u.id] = true
		assert_between(u.cost, 1, 5)
		assert_between(u.classes.size(), 1, 2, "%s: 1-2 classes" % u.id)
		assert_false(u.is_enemy)
		assert_ne(u.short_name, "", "%s needs a short name for its token" % u.id)
		for t: TraitData in u.traits():
			assert_true(trait_ids.has(t.id), "%s uses a trait that is not in the set" % u.id)
		if u.origin != null:
			assert_eq(u.origin.type, TraitData.Type.ORIGIN)
		for c: TraitData in u.classes:
			assert_eq(c.type, TraitData.Type.CLASS)


func test_abilities_use_only_shared_effects_and_short_text() -> void:
	assert_eq(EffectData.Kind.size(), 12, "exactly 12 shared effects")
	for u: UnitData in _cs().units:
		assert_not_null(u.ability, "%s has an ability" % u.id)
		assert_lte(u.ability.text.length(), 90, "%s ability text <= 90 characters" % u.id)
		assert_gt(u.ability.effects.size(), 0)
		for e: EffectData in u.ability.effects:
			assert_ne(e.kind, EffectData.Kind.SUMMON, "SUMMON is not built yet")


func test_traits_have_matching_values_per_tier() -> void:
	for t: TraitData in _cs().traits:
		assert_eq(t.tiers.size(), 2, "M1 uses the first two tiers")
		if t.bonus_stat != Stat.Kind.NONE:
			assert_eq(t.bonus_values.size(), t.tiers.size(), t.id)
		if t.special != TraitData.Special.NONE:
			assert_eq(t.special_values.size(), t.tiers.size(), t.id)
		assert_ne(t.main_stat, Stat.Kind.NONE)


func test_every_m1_trait_can_turn_on() -> void:
	for t: TraitData in _cs().traits:
		var n: int = 0
		for u: UnitData in _cs().units:
			if u.has_trait(t.id):
				n += 1
		assert_gte(n, t.tiers[0], "%s can reach its first bonus" % t.id)


func test_enemy_set() -> void:
	assert_eq(_cs().enemy_types.size(), 4, "4 enemy types, reskins of one set")
	for u: UnitData in _cs().enemy_templates:
		assert_true(u.is_enemy)
		assert_eq(u.traits().size(), 0, "enemy templates have no traits")


func test_player_facing_text_has_no_banned_words() -> void:
	var texts: PackedStringArray = PackedStringArray()
	for u: UnitData in _cs().units:
		texts.append(u.display_name)
		texts.append(u.ability.display_name)
		texts.append(u.ability.text)
	for t: TraitData in _cs().traits:
		texts.append(t.display_name)
		texts.append(t.text)
	for e: EnemyTypeData in _cs().enemy_types:
		texts.append(e.display_name)
		texts.append(e.style)
	var re := RegEx.new()
	for txt: String in texts:
		for w: String in BANNED:
			re.compile("(?i)\\b" + w + "\\b")
			assert_null(re.search(txt), "banned word '%s' in: %s" % [w, txt])
