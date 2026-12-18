## Data checks (GDD section 5, "The units" and "Traits").
extends GutTest


func test_twenty_units_by_cost_6_5_4_3_2() -> void:
	var cs: ContentSet = FightKit.content()
	assert_eq(cs.units.size(), 20)
	var by_cost: Array[int] = [0, 0, 0, 0, 0]
	for u: UnitData in cs.units:
		by_cost[u.cost - 1] += 1
	assert_eq(by_cost, [6, 5, 4, 3, 2] as Array[int])


func test_seven_traits() -> void:
	assert_eq(FightKit.content().traits.size(), 7)


func test_every_unit_is_filled_in() -> void:
	var ids: Dictionary = {}
	for u: UnitData in FightKit.content().units:
		assert_false(ids.has(u.id), "two units with id %s" % u.id)
		ids[u.id] = true
		assert_ne(u.short_name, "", String(u.id))
		assert_false(u.short_name.contains(" "), "short name is one word: %s" % u.short_name)
		assert_ne(u.full_name, "", String(u.id))
		assert_between(u.traits.size(), 2, 3, "%s has 2 or 3 traits" % u.id)
		assert_not_null(u.ability, String(u.id))
		assert_lte(u.ability.text.length(), 90, "ability text is short: %s" % u.id)
		for t: TraitData in u.traits:
			assert_not_null(FightKit.content().trait_by_id(t.id), "%s uses a trait that is not in the list" % u.id)


func test_every_character_is_an_adult() -> void:
	for u: UnitData in FightKit.content().units:
		assert_gte(u.age, 19, "%s must be 19 or older" % u.id)


func test_eight_heroines() -> void:
	var names: Array[String] = []
	for u: UnitData in FightKit.content().units:
		if u.is_heroine:
			names.append(u.short_name)
	names.sort()
	assert_eq(names, ["Astrid", "Elodie", "Greta", "Isolde", "Kes", "Maren", "Sera", "Wren"] as Array[String])


func test_every_trait_can_turn_on_at_keep_tier_1() -> void:
	# Every trait has at least two units costing 1 or 2.
	for t: TraitData in FightKit.content().traits:
		var cheap: int = 0
		for u: UnitData in FightKit.content().units:
			if u.cost <= 2 and u.has_trait(t.id):
				cheap += 1
		assert_gte(cheap, 2, String(t.id))


func test_no_two_traits_share_more_than_six_units() -> void:
	var ts: Array[TraitData] = FightKit.content().traits
	for i: int in ts.size():
		for j: int in range(i + 1, ts.size()):
			var both: int = 0
			for u: UnitData in FightKit.content().units:
				if u.has_trait(ts[i].id) and u.has_trait(ts[j].id):
					both += 1
			assert_lte(both, 6, "%s and %s share %d units" % [ts[i].id, ts[j].id, both])


func test_trait_numbers_match_the_gdd() -> void:
	var cs: ContentSet = FightKit.content()
	assert_eq(cs.trait_by_id(&"knight").tiers, PackedInt32Array([2, 4]))
	assert_eq(cs.trait_by_id(&"knight").bonus_values, PackedInt32Array([20, 45]))
	assert_eq(cs.trait_by_id(&"archer").special_values, PackedInt32Array([50, 100]))
	assert_eq(cs.trait_by_id(&"mage").bonus_values, PackedInt32Array([200, 500]))
	assert_eq(cs.trait_by_id(&"cleric").tiers, PackedInt32Array([2, 3]))
	assert_eq(cs.trait_by_id(&"cleric").special_values, PackedInt32Array([100, 220]))
	assert_eq(cs.trait_by_id(&"royal_guard").bonus_values, PackedInt32Array([150, 300]))
	assert_eq(cs.trait_by_id(&"order_of_the_flame").tiers, PackedInt32Array([3, 5]))
	assert_eq(cs.trait_by_id(&"elven").tiers, PackedInt32Array([2]))
	assert_eq(cs.trait_by_id(&"elven").special_values, PackedInt32Array([150]))
