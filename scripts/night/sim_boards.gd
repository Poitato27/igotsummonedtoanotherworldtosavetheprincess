## Random but legal fight setups for bulk sims and the speed gate (a stand-in for the M2b bots).
## Your side: `level` units from the content's units, Knights in front, ranged at the back (like bot B1).
class_name SimBoards
extends RefCounted


static func make_setups(content: ContentSet, count: int, seed_base: int) -> Array[FightSetup]:
	var out: Array[FightSetup] = []
	var rng := Pcg32.new(seed_base, 99)
	for i: int in count:
		var night: int = 1 + rng.bounded(4)
		var fight: int = 1 + rng.bounded(content.config.fights_in_night(night) - 1)
		var et: EnemyTypeData = content.enemy_types[rng.bounded(content.enemy_types.size())]
		var nr := NightRunner.new(content, night, seed_base + i, et)
		nr.fight = fight
		var player: Array[UnitPlacement] = random_board(content, nr.level(), rng)
		out.append(nr.make_setup(player, false))
	return out


static func random_board(content: ContentSet, level: int, rng: Pcg32) -> Array[UnitPlacement]:
	var front: Array[int] = []
	var back: Array[int] = []
	for c: int in [3, 2, 4, 1, 5, 0, 6]:
		front.append(Hex.index(Vector2i(c, 4)))
		front.append(Hex.index(Vector2i(c, 5)))
		back.append(Hex.index(Vector2i(c, 6)))
		back.append(Hex.index(Vector2i(c, 7)))
	var out: Array[UnitPlacement] = []
	for k: int in level:
		var u: UnitData = content.units[rng.bounded(content.units.size())]
		var star: int = 2 if rng.bounded(4) == 0 else 1
		var list: Array[int] = back if u.is_ranged() else front
		out.append(UnitPlacement.new(u, star, list.pop_front()))
	return out
