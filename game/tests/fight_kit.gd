## Helpers for the fight tests: load content and build fights by hand.
class_name FightKit
extends RefCounted

static var _content: ContentSet


static func content() -> ContentSet:
	if _content == null:
		_content = load("res://data/content.tres")
	return _content


static func h(col: int, row: int) -> int:
	return Hex.index(Vector2i(col, row))


static func place(id: StringName, col: int, row: int, star: int = 1) -> UnitPlacement:
	return UnitPlacement.new(content().unit_by_id(id), star, h(col, row))


static func setup(player: Array[UnitPlacement], enemies: Array[UnitPlacement], seed: int = 42) -> FightSetup:
	var s := FightSetup.new()
	s.config = content().config
	s.player = player
	s.enemies = enemies
	s.rng_seed = seed
	s.record_events = true
	return s
