## GDD §4 targeting and moving: nearest foe (ties lowest id), Ambushers jump, units block hexes,
## BFS over free hexes with the fixed neighbor order.
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _attacks_of(sim: CombatSim, src: int) -> Array[int]:
	var out: Array[int] = []
	var ev: PackedInt32Array = sim.events
	for i: int in range(0, ev.size(), 5):
		if ev[i + 1] == CombatSim.Ev.ATTACK and ev[i + 2] == src:
			out.append(ev[i + 3])
	return out


func _run_ticks(sim: CombatSim, n: int) -> void:
	for i: int in n:
		sim.step()


func test_attacks_nearest_foe() -> void:
	# Footman at (3,3): Squire at (3,4) is next to it, Bowman further back.
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 3, 4), K.place(K.unit(&"bowman"), 3, 7)], [K.place(K.enemy(&"footman"), 3, 3)])
	var sim := CombatSim.new(s)
	_run_ticks(sim, 60)
	var hits: Array[int] = _attacks_of(sim, 2)
	assert_gt(hits.size(), 0)
	assert_eq(sim.units[hits[0]].data.id, &"squire")


func test_ties_go_to_lowest_id() -> void:
	# Two of your units at the same distance from the Footman: the lower id is hit.
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 2, 4), K.place(K.unit(&"gate_warden"), 3, 4)], [K.place(K.enemy(&"footman"), 2, 3)])
	var sim := CombatSim.new(s)
	assert_eq(Hex.distance(K.h(2, 3), K.h(2, 4)), Hex.distance(K.h(2, 3), K.h(3, 4)))
	_run_ticks(sim, 60)
	var hits: Array[int] = _attacks_of(sim, 2)
	assert_eq(hits[0], 0)


func test_ambusher_jumps_next_to_lowest_id_ranged_unit() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 3, 4), K.place(K.unit(&"bowman"), 5, 5), K.place(K.unit(&"crossbow_guard"), 2, 6)],
		[K.place(K.enemy(&"footman"), 3, 0)], &"ambushers")
	var sim := CombatSim.new(s)
	var foe: CombatUnit = sim.units[3]
	assert_eq(foe.side, CombatUnit.Team.ENEMY)
	assert_eq(foe.hex, K.h(5, 4), "neighbors of (5,5): (6,5) (6,4) (5,4) (4,5) (5,6) (6,6); lowest index is (5,4)")


func test_ambushers_prefer_ranged_units_in_range() -> void:
	var s: FightSetup = K.setup([K.place(K.unit(&"squire"), 4, 5), K.place(K.unit(&"bowman"), 5, 5)], [K.place(K.enemy(&"footman"), 0, 0)], &"ambushers")
	var sim := CombatSim.new(s)
	_run_ticks(sim, 60)
	var hits: Array[int] = _attacks_of(sim, 2)
	assert_gt(hits.size(), 0)
	assert_eq(sim.units[hits[0]].data.id, &"bowman")


func test_bfs_walks_around_blockers() -> void:
	var blocked := PackedByteArray()
	blocked.resize(Hex.COUNT)
	for c: int in range(0, 6):
		blocked[K.h(c, 2)] = 1
	var p := HexPathing.new()
	p.search_from(K.h(0, 0), blocked)
	assert_eq(p.dist[K.h(0, 4)], 14, "out to column 6, through the gap, and back")
	assert_eq(p.first_step_to(K.h(3, 0)), K.h(1, 0))


func test_unit_walks_around_its_own_front_line() -> void:
	# Your Squire is boxed in behind your own Knights; it must still reach the Footman.
	var s: FightSetup = K.setup([
		K.place(K.unit(&"squire"), 3, 6),
		K.place(K.unit(&"gate_warden"), 2, 5), K.place(K.unit(&"gate_warden"), 3, 5), K.place(K.unit(&"shield_captain"), 4, 5),
	], [K.place(K.enemy(&"footman"), 3, 0)])
	var sim := CombatSim.new(s)
	_run_ticks(sim, 200)
	var moved: bool = false
	var ev: PackedInt32Array = sim.events
	for i: int in range(0, ev.size(), 5):
		if ev[i + 1] == CombatSim.Ev.MOVE and ev[i + 2] == 3:
			moved = true
	assert_true(moved, "the Squire found a way out")


func test_two_units_never_share_a_hex() -> void:
	var cs: ContentSet = K.content()
	for s: FightSetup in SimBoards.make_setups(cs, 20, 11):
		s.record_events = false
		var sim := CombatSim.new(s)
		while not sim.is_over():
			sim.step()
			var seen: Dictionary[int, bool] = {}
			for u: CombatUnit in sim.units:
				if u.alive:
					assert_false(seen.has(u.hex), "two units on hex %d at tick %d" % [u.hex, sim.tick])
					seen[u.hex] = true
