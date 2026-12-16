## Draws the fight board with placeholder art: hexes, units, cursor, bench and shop rows, and the
## next wave as ghosts. Reads state; never changes the sim.
## Body text is 16 px or more (GDD §9 readability).
class_name BoardView
extends Node2D

const HEX_SIZE: float = 38.0
const ORIGIN: Vector2 = Vector2(70, 58)
const SLOT: Vector2 = Vector2(62, 62)
const BENCH_Y: float = 610.0
const SHOP_Y: float = 690.0
const SQRT3: float = 1.7320508

var prep: PrepBoard
var state: NightState
var sim: CombatSim
## Board label sizes follow the UI scale setting.
var label_px: int = 16
var good_pick_glow: bool = true
var font: Font
var in_fight: bool = false
var hold_progress: float = 0.0       # 0..1 fill ring for hold Y / hold R2
var hold_at: Vector2 = Vector2.ZERO

# Smooth positions for the fight playback, by unit id.
var _pos: Dictionary[int, Vector2] = {}
var _flashes: Array[Dictionary] = []   # {from, to, t}
var _floaters: Array[Dictionary] = []  # {pos, text, t, color}


func _ready() -> void:
	font = ThemeDB.fallback_font


func hex_center(i: int) -> Vector2:
	var c: Vector2i = Hex.cell(i)
	return ORIGIN + Vector2(HEX_SIZE * SQRT3 * (float(c.x) + (0.5 if (c.y & 1) == 1 else 0.0)) + HEX_SIZE * SQRT3 * 0.5,
		HEX_SIZE * 1.5 * float(c.y) + HEX_SIZE)


func hex_at(p: Vector2) -> int:
	var best: int = Hex.INVALID
	var best_d: float = HEX_SIZE * HEX_SIZE
	for i: int in Hex.COUNT:
		var d: float = hex_center(i).distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = i
	return best


func bench_rect(slot: int) -> Rect2:
	return Rect2(Vector2(ORIGIN.x + float(slot) * (SLOT.x + 4.0), BENCH_Y), SLOT)


func shop_rect(slot: int) -> Rect2:
	return Rect2(Vector2(ORIGIN.x - 40.0 + float(slot) * 140.0, SHOP_Y), Vector2(134, 78))


func bench_at(p: Vector2) -> int:
	for s: int in PrepBoard.BENCH_SLOTS:
		if bench_rect(s).has_point(p):
			return s
	return -1


func shop_at(p: Vector2) -> int:
	if prep == null:
		return -1
	for s: int in prep.shop_size():
		if shop_rect(s).has_point(p):
			return s
	return -1


func reset_fight_view() -> void:
	_pos.clear()
	_flashes.clear()
	_floaters.clear()


## Called by the screen after each sim tick with the new events.
func take_events(from_index: int) -> void:
	var ev: PackedInt32Array = sim.events
	var i: int = from_index
	while i + 4 < ev.size():
		var type: int = ev[i + 1]
		var a: int = ev[i + 2]
		var b: int = ev[i + 3]
		var v: int = ev[i + 4]
		match type:
			CombatSim.Ev.ATTACK:
				_flashes.append({"from": a, "to": b, "t": 0.15})
			CombatSim.Ev.DAMAGE:
				if v > 0:
					var u: CombatUnit = sim.units[a]
					_floaters.append({"pos": _unit_pos(u) + Vector2(0, -20), "text": str(v), "t": 0.6,
						"color": Color(1, 0.4, 0.3) if u.side == CombatUnit.Team.PLAYER else Color(1, 1, 0.8)})
			CombatSim.Ev.HEAL:
				_floaters.append({"pos": _unit_pos(sim.units[a]) + Vector2(0, -20), "text": "+%d" % b, "t": 0.6, "color": Color(0.4, 1, 0.4)})
			CombatSim.Ev.CAST:
				_floaters.append({"pos": _unit_pos(sim.units[a]) + Vector2(0, -34), "text": sim.units[a].data.ability.display_name, "t": 0.9, "color": Color(0.6, 0.8, 1)})
		i += 5


func _process(delta: float) -> void:
	if in_fight and sim != null:
		var k: float = 1.0 - exp(-delta * 14.0)
		for u: CombatUnit in sim.units:
			var goal: Vector2 = hex_center(u.hex)
			_pos[u.id] = goal if not _pos.has(u.id) else _pos[u.id].lerp(goal, k)
	for f: Dictionary in _flashes:
		f["t"] = float(f["t"]) - delta
	_flashes = _flashes.filter(func(f: Dictionary) -> bool: return float(f["t"]) > 0.0)
	for f: Dictionary in _floaters:
		f["t"] = float(f["t"]) - delta
		f["pos"] = (f["pos"] as Vector2) + Vector2(0, -30.0 * delta)
	_floaters = _floaters.filter(func(f: Dictionary) -> bool: return float(f["t"]) > 0.0)
	queue_redraw()


func _unit_pos(u: CombatUnit) -> Vector2:
	return _pos.get(u.id, hex_center(u.hex))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if state == null:
		return
	_draw_grid()
	if in_fight and sim != null:
		_draw_fight()
	else:
		_draw_prep()
	_draw_bench_and_shop()
	for f: Dictionary in _floaters:
		var col: Color = f["color"]
		col.a = clampf(float(f["t"]) * 2.0, 0.0, 1.0)
		draw_string(font, f["pos"], f["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 16, col)


func _hex_points(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k: int in 7:
		var a: float = deg_to_rad(60.0 * float(k) - 30.0)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


func _draw_grid() -> void:
	for i: int in Hex.COUNT:
		var mine: bool = Hex.is_player_side(i)
		var fill: Color = Color(0.17, 0.2, 0.17) if mine else Color(0.2, 0.15, 0.15)
		var pts: PackedVector2Array = _hex_points(hex_center(i), HEX_SIZE - 2.0)
		draw_colored_polygon(pts, fill)
		draw_polyline(pts, Color(0.35, 0.35, 0.35), 1.5)
	# The line between the two halves.
	var y: float = (hex_center(Hex.index(Vector2i(0, 3))).y + hex_center(Hex.index(Vector2i(0, 4))).y) * 0.5
	draw_line(Vector2(ORIGIN.x, y), Vector2(ORIGIN.x + HEX_SIZE * SQRT3 * 7.5, y), Color(0.5, 0.45, 0.3, 0.6), 2.0)


func _draw_token(c: Vector2, data: UnitData, star: int, ghost: bool, hp_share: float, enemy: bool, team_col: Color, partner: bool = false) -> void:
	var a: float = 0.4 if ghost else 1.0
	var body: Color = data.color
	body.a = a
	# Cost-colored ring so cost reads without art (GDD §9).
	var ring: Color = [Color(0.6, 0.6, 0.6), Color(0.3, 0.8, 0.3), Color(0.3, 0.6, 1), Color(0.7, 0.3, 0.9), Color(1, 0.8, 0.2)][clampi(data.cost, 1, 5) - 1]
	ring.a = a
	if enemy:
		draw_colored_polygon(_hex_points(c, 20.0), body)
		draw_polyline(_hex_points(c, 20.0), team_col, 2.5)
	else:
		draw_circle(c, 21.0, ring)
		draw_circle(c, 17.0, body)
	var txt: Color = Color(1, 1, 1, a)
	_label(c + Vector2(0, 6), data.short_name, label_px, txt)
	if partner:
		_label(c + Vector2(18, -12), "♥", label_px, Color(1, 0.45, 0.6, a))
	if enemy and data.threat > 1:
		_label(c + Vector2(18, -12), "!", label_px, Color(1, 0.8, 0.2, a))
	# Star pips
	for s: int in star:
		draw_circle(c + Vector2(-8.0 + 8.0 * float(s), -24.0), 3.5, Color(1, 0.85, 0.2, a))
	if hp_share >= 0.0:
		draw_rect(Rect2(c + Vector2(-20, 22), Vector2(40, 5)), Color(0.1, 0.1, 0.1))
		draw_rect(Rect2(c + Vector2(-20, 22), Vector2(40.0 * hp_share, 5)), Color(0.85, 0.25, 0.2) if enemy else Color(0.3, 0.85, 0.35))


func _draw_prep() -> void:
	# Next wave as ghosts.
	var et: EnemyTypeData = state.enemy_type
	for p: UnitPlacement in state.wave():
		_draw_token(hex_center(p.hex), p.data, p.star, true, -1.0, true, et.color if et != null else Color.RED)
	for h: int in state.board:
		var u: OwnedUnit = state.board[h]
		_draw_token(hex_center(h), u.data, u.star, prep.is_held_spot(NightState.Zone.BOARD, h), -1.0, false, Color.WHITE, u.is_partner)
	# Cursor
	if prep.zone == PrepBoard.Zone.BOARD:
		var cc: Vector2 = hex_center(prep.hex_cursor)
		draw_polyline(_hex_points(cc, HEX_SIZE - 1.0), Color(1, 0.95, 0.4), 4.0)
		hold_at = cc
		if prep.held != null:
			_draw_token(cc + Vector2(10, -10), prep.held.data, prep.held.star, false, -1.0, false, Color.WHITE, prep.held.is_partner)
	_draw_hold_ring()


func _draw_fight() -> void:
	for f: Dictionary in _flashes:
		var a: CombatUnit = sim.units[int(f["from"])]
		var b: CombatUnit = sim.units[int(f["to"])]
		var col: Color = Color(1, 0.9, 0.5, 0.8) if a.side == CombatUnit.Team.PLAYER else Color(1, 0.4, 0.3, 0.8)
		draw_line(_unit_pos(a), _unit_pos(b), col, 2.0 if a.is_ranged else 4.0)
	var et: EnemyTypeData = state.enemy_type
	for u: CombatUnit in sim.units:
		if not u.alive:
			continue
		var share: float = float(u.hp) / float(maxi(1, u.max_hp))
		var enemy: bool = u.side == CombatUnit.Team.ENEMY
		_draw_token(_unit_pos(u), u.data, u.star, false, share, enemy, et.color if et != null else Color.RED)
		if u.shield > 0 and u.shield_until >= sim.tick:
			draw_arc(_unit_pos(u), 24.0, 0.0, TAU, 24, Color(0.6, 0.8, 1, 0.8), 2.0)
		if u.stun_ticks > 0:
			_label(_unit_pos(u) + Vector2(0, -30), "zz", 16, Color(1, 1, 0.5))
		if not enemy and u.max_mana > 0:
			draw_rect(Rect2(_unit_pos(u) + Vector2(-20, 28), Vector2(40.0 * float(u.mana) / float(u.max_mana), 3)), Color(0.4, 0.6, 1))


func _draw_bench_and_shop() -> void:
	_label(Vector2(ORIGIN.x - 4, BENCH_Y - 8), "Bench", 16, Color(0.8, 0.8, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	var slots: int = PrepBoard.BENCH_SLOTS + (1 if state.bench[NightState.EXTRA_SLOT] != null else 0)
	for s: int in slots:
		var r: Rect2 = bench_rect(s)
		var extra: bool = s == NightState.EXTRA_SLOT
		draw_rect(r, Color(0.22, 0.15, 0.1) if extra else Color(0.15, 0.15, 0.18))
		draw_rect(r, Color(0.9, 0.6, 0.2) if extra else Color(0.35, 0.35, 0.4), false, 1.5)
		var b: OwnedUnit = state.bench[s]
		if b != null:
			_draw_token(r.get_center(), b.data, b.star, prep.is_held_spot(NightState.Zone.BENCH, s), -1.0, false, Color.WHITE, b.is_partner)
		if not in_fight and prep.zone == PrepBoard.Zone.BENCH and prep.bench_cursor == s:
			draw_rect(r.grow(2), Color(1, 0.95, 0.4), false, 4.0)
			hold_at = r.get_center()
			if prep.held != null:
				_draw_token(r.get_center() + Vector2(10, -10), prep.held.data, prep.held.star, false, -1.0, false, Color.WHITE, prep.held.is_partner)
	var head: String = "Shop · reroll %s" % ("free (%d left)" % state.free_rerolls if state.free_rerolls > 0 else "%dg" % state.cfg.reroll_price)
	if state.shop_locked:
		head += " · LOCKED"
	_label(Vector2(ORIGIN.x - 44, SHOP_Y - 8), head, 16, Color(1, 0.6, 0.4) if state.shop_locked else Color(0.8, 0.8, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	for s: int in prep.shop_size():
		var r: Rect2 = shop_rect(s)
		var u: UnitData = state.shop[s]
		draw_rect(r, Color(0.18, 0.16, 0.12))
		if u == null:
			draw_rect(r, Color(0.3, 0.28, 0.22), false, 1.5)
		else:
			var ring: Color = [Color(0.6, 0.6, 0.6), Color(0.3, 0.8, 0.3), Color(0.3, 0.6, 1), Color(0.7, 0.3, 0.9), Color(1, 0.8, 0.2)][clampi(u.cost, 1, 5) - 1]
			var glow: bool = good_pick_glow and state.is_good_pick(s)
			draw_rect(r, ring if not glow else Color(1, 0.95, 0.5), false, 3.0 if glow else 2.0)
			draw_circle(r.position + Vector2(22, 28), 17.0, ring)
			draw_circle(r.position + Vector2(22, 28), 14.0, u.color)
			_label(r.position + Vector2(22, 34), u.short_name, 16, Color.WHITE)
			_label(r.position + Vector2(44, 22), u.first_name(), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			_label(r.position + Vector2(44, 44), "%dg%s" % [u.cost, "  ♥" if u.is_romance() else ""], 16, Color(1, 0.85, 0.3) if state.gold >= u.cost else Color(0.7, 0.4, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
			_label(r.position + Vector2(6, 68), _trait_initials(u), 13, Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
			var own: int = state.owned_count(u.id, 1)
			if own > 0:
				_label(r.position + Vector2(100, 44), "%d/3" % own, 16, Color(0.6, 1, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
			if glow:
				_label(r.position + Vector2(118, 22), "★", 16, Color(1, 0.95, 0.5))
		if not in_fight and prep.zone == PrepBoard.Zone.SHOP and prep.shop_cursor == s:
			draw_rect(r.grow(2), Color(1, 0.95, 0.4), false, 4.0)
			hold_at = r.get_center()
	if not in_fight and prep.zone != PrepBoard.Zone.BOARD:
		_draw_hold_ring()


func _trait_initials(u: UnitData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for t: TraitData in u.traits():
		parts.append("Flame" if t.id == &"order_of_the_flame" else ("Guard" if t.id == &"royal_guard" else t.display_name))
	return "/".join(parts)


func _draw_hold_ring() -> void:
	if hold_progress > 0.0:
		draw_arc(hold_at, 30.0, -PI * 0.5, -PI * 0.5 + TAU * hold_progress, 32, Color(1, 1, 1, 0.9), 5.0)


func _label(at: Vector2, text: String, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w: float = 200.0
	var x: float = at.x - w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x
	draw_string(font, Vector2(x, at.y), text, align, w, size, col)
