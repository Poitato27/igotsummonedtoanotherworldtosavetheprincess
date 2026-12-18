## The night screen's first-time tips (GDD section 7). In the tutorial run each fight's prep teaches its
## lesson (TutorialRun.LESSONS); in any other run the same tips show the first time they matter, for a player
## who skipped the tutorial. scenes/night.gd calls check() after every change and when a tip closes. One tip
## shows at a time; the next one waits for the next check.
class_name NightTips
extends RefCounted


## Shows the first tip that fits the prep now, if any.
static func check(scene: Control) -> void:
	if not Tips.on() or Tips.busy() or scene == null or not scene.is_inside_tree():
		return
	var night: NightState = scene.get("night")
	if night == null or night.is_over() or bool(scene.get("_fighting")) or scene.get("_result") != null:
		return
	var card: Variant = scene.get("_boss_card")
	if card is Control and is_instance_valid(card) and not (card as Control).is_queued_for_deletion():
		Tips.show(scene, "boss", func() -> Rect2: return panel_rect(card as Control))
		return
	for t: Array in due(night):
		if Tips.show(scene, t[0], _target(scene, night, t[1])):
			return


## The tips that fit this prep, in the order they teach: [[id, what to light], ...]. Seen ones are left out.
static func due(night: NightState) -> Array[Array]:
	var run: RunState = night.run
	var tut: bool = run is TutorialRun
	var f: int = night.fight
	var units: int = run.all_units().size()
	var bought: bool = units >= (2 if tut else 1)
	var on_bench: int = 0
	for o: OwnedUnit in run.bench:
		if o != null:
			on_bench += 1
	var trait_on: bool = false
	for t: Dictionary in night.active_traits():
		if int(t["tier"]) >= 0:
			trait_on = true
	var pair: bool = false
	for d: UnitData in night.shop:
		if d != null and ShopCard.copies_owned(run, d) >= 2:
			pair = true
	var two_star: bool = false
	for o: OwnedUnit in run.all_units():
		if o.star >= 2:
			two_star = true
	var list: Array[Array] = []
	if tut and f == 1:
		list.append(["isolde", "isolde"])
	list.append(["shop", "shop"])
	if bought:
		list.append(["board", "board"])
		list.append(["start_fight", "start"])
	if (tut and f >= 2) or on_bench > 0:
		list.append(["bench", "bench"])
	if (tut and f >= 2) or (on_bench > 0 and night.on_board_count() >= run.team_size()):
		list.append(["team", "team"])
	if (tut and f >= 3) or trait_on:
		list.append(["traits", "traits"])
	if (tut and f >= 3) or on_bench >= 2:
		list.append(["sell", "shop"])
	if (tut and f >= 4) or pair or two_star:
		list.append(["combine", "pair"])
	if (tut and f >= 5) or (not tut and run.night >= 1):
		list.append(["reroll", "reroll"])
		list.append(["lock", "lock"])
	if night.is_elite_fight():
		list.append(["elite", "enemies"])
	var out: Array[Array] = []
	for t: Array in list:
		if Tips.would_show(t[0]):
			out.append(t)
	return out


## What to light, as a Callable read when the tip opens (the layout is done by then).
static func _target(scene: Control, night: NightState, what: String) -> Callable:
	return func() -> Rect2: return target_rect(scene, night, what)


static func target_rect(scene: Control, night: NightState, what: String) -> Rect2:
	var board: BoardView = scene.get("board")
	match what:
		"shop":
			return _cards_rect(scene, false)
		"pair":
			var r: Rect2 = _cards_rect(scene, true)
			return r if r.has_area() else _cards_rect(scene, false)
		"start":
			return _control_rect(scene.get("_start"))
		"team":
			return _control_rect(scene.get("_team"))
		"traits":
			return _control_rect(scene.get("_traits"))
		"reroll":
			return _control_rect(scene.get("_reroll"))
		"lock":
			return _control_rect(scene.get("_lock"))
		"bench":
			return bench_rect(board)
		"board":
			return side_rect(board, true)
		"enemies":
			return side_rect(board, false)
		"isolde":
			for h: int in night.run.board:
				var o: OwnedUnit = night.run.board[h]
				if o.data.id == Tutorial.ADVISOR:
					return hex_rect(board, h)
			return side_rect(board, true)
	return Rect2()


static func _control_rect(c: Variant) -> Rect2:
	return (c as Control).get_global_rect() if c is Control and is_instance_valid(c) else Rect2()


## The shop cards (only those with a pair you own when `pairs`).
static func _cards_rect(scene: Control, pairs: bool) -> Rect2:
	var out := Rect2()
	var cards: Variant = scene.get("_cards")
	if not (cards is Array):
		return out
	for c: Variant in cards:
		var sc := c as ShopCard
		if sc == null or (pairs and (sc.unit == null or sc.owned < 2)):
			continue
		var r: Rect2 = sc.get_global_rect()
		out = r if not out.has_area() else out.merge(r)
	return out


static func _to_global(board: BoardView, p: Vector2) -> Vector2:
	return board.get_global_transform() * p


## The stone wall under the board.
static func bench_rect(board: BoardView) -> Rect2:
	if board == null:
		return Rect2()
	var s: float = board.stage.scale.x
	var a: Vector2 = _to_global(board, board.bench_to_screen(0))
	var b: Vector2 = _to_global(board, board.bench_to_screen(BoardGeometry.BENCH_SLOTS - 1))
	var half := Vector2(BoardGeometry.BENCH_STEP * 0.5, 70.0) * s
	return Rect2(a - half - Vector2(0, 40.0 * s), b - a + half * 2.0 + Vector2(0, 40.0 * s))


## Your half of the field (`mine`), or the enemies' half.
static func side_rect(board: BoardView, mine: bool) -> Rect2:
	if board == null:
		return Rect2()
	var out := Rect2()
	for h: int in Hex.COUNT:
		if Hex.is_player_side(h) != mine:
			continue
		var p: Vector2 = _to_global(board, board.hex_to_screen(h))
		out = Rect2(p, Vector2.ZERO) if out.size == Vector2.ZERO and out.position == Vector2.ZERO else out.expand(p)
	var s: float = board.stage.scale.x
	return out.grow_individual(60.0 * s, 120.0 * s, 60.0 * s, 30.0 * s)


## One unit's place on the board.
static func hex_rect(board: BoardView, h: int) -> Rect2:
	var s: float = board.stage.scale.x
	var p: Vector2 = _to_global(board, board.hex_to_screen(h))
	return Rect2(p - Vector2(60, 140) * s, Vector2(120, 170) * s)


## The panel of an overlay card (the boss card), else the whole control.
static func panel_rect(c: Control) -> Rect2:
	for n: Node in c.find_children("*", "PeriodPanel", true, false):
		return (n as Control).get_global_rect()
	return c.get_global_rect()
