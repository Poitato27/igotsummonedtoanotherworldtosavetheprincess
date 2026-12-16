## Helpers for the fight tests: load content and build small fights by hand.
class_name FightTestKit
extends RefCounted

static var _content: ContentSet


static func content() -> ContentSet:
	if _content == null:
		_content = load("res://data/m1_content.tres")
	return _content


static func unit(id: StringName) -> UnitData:
	return content().unit_by_id(id)


static func enemy(id: StringName) -> UnitData:
	for u: UnitData in content().enemy_templates:
		if u.id == id:
			return u
	return null


static func etype(id: StringName) -> EnemyTypeData:
	return content().enemy_type_by_id(id)


static func h(col: int, row: int) -> int:
	return Hex.index(Vector2i(col, row))


static func setup(player: Array[UnitPlacement], enemies: Array[UnitPlacement], enemy_type: StringName = &"") -> FightSetup:
	var s := FightSetup.new()
	s.config = content().config
	s.player = player
	s.enemies = enemies
	s.enemy_type = etype(enemy_type) if enemy_type != &"" else null
	s.rng_seed = 42
	s.record_events = true
	return s


static func place(data: UnitData, col: int, row: int, star: int = 1) -> UnitPlacement:
	return UnitPlacement.new(data, star, h(col, row))
