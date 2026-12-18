## The 3D fight board, like TFT: a hex board (your half near the camera), the bench in front of it, unit
## models, the cursor, and fight playback with attacks, spells, hits and deaths.
## Reads NightState, PrepBoard and CombatSim; never changes them. One hex = 1 m from centre to corner.
class_name Board3D
extends Node3D

const R: float = 1.0
const SQRT3: float = 1.7320508
const BENCH_GAP: float = 1.48
const TILE_Y: float = 0.0
## TFT-like camera: high behind your side, looking down at the board and bench.
const CAM_POS: Vector3 = Vector3(0.0, 20.0, 19.5)
const CAM_LOOK: Vector3 = Vector3(0.0, 0.0, 2.4)
const CAM_FOV: float = 37.0

var state: NightState
var prep: PrepBoard
var sim: CombatSim
var in_fight: bool = false
var _bench_slots: Node3D = null
const BENCH_SCALE: float = 0.55
var camera: Camera3D
## Floating numbers and names, read by the overlay: {pos: Vector3, text, t, color, big}
var floaters: Array[Dictionary] = []

var _models: Dictionary[String, UnitModel] = {}
var _fight_models: Dictionary[int, UnitModel] = {}
var _targets: Dictionary[int, int] = {}
var _dead_left: Dictionary[int, float] = {}
var _shots: Array[Dictionary] = []   # {node, from, to, t, len, arc}
var _bursts: Array[Dictionary] = []  # {node, t, len}
var _cursor_hex: MeshInstance3D
var _cursor_bench: MeshInstance3D
var _units_root: Node3D
var _fx_root: Node3D
var _torches: Array[OmniLight3D] = []
var _time: float = 0.0
var _victory_done: bool = false


func _ready() -> void:
	_build_world()
	_build_board()
	_build_cursor()
	_units_root = Node3D.new()
	_units_root.name = "Units"
	add_child(_units_root)
	_fx_root = Node3D.new()
	_fx_root.name = "Fx"
	add_child(_fx_root)


# ================================================================ layout

static func hex_pos(i: int) -> Vector3:
	var c: Vector2i = Hex.cell(i)
	var x: float = SQRT3 * R * (float(c.x) + (0.5 if (c.y & 1) == 1 else 0.0)) - SQRT3 * R * 3.25
	var z: float = 1.5 * R * (float(c.y) - 3.5)
	return Vector3(x, TILE_Y, z)


static func bench_pos(slot: int) -> Vector3:
	return Vector3((float(slot) - 4.0) * BENCH_GAP, TILE_Y, 1.5 * R * 3.5 + (1.35 if UnitModel.painted else 2.15))


## What is under a screen point: {zone: "board"/"bench"/"", index}.
func pick(screen: Vector2) -> Dictionary:
	if camera == null:
		return {"zone": "", "index": -1}
	var from: Vector3 = camera.project_ray_origin(screen)
	var dir: Vector3 = camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return {"zone": "", "index": -1}
	var t: float = (TILE_Y + 0.1 - from.y) / dir.y
	if t < 0.0:
		return {"zone": "", "index": -1}
	var p: Vector3 = from + dir * t
	var best: int = -1
	var best_d: float = 0.95 * 0.95
	for i: int in Hex.COUNT:
		var d: float = Vector2(hex_pos(i).x - p.x, hex_pos(i).z - p.z).length_squared()
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		return {"zone": "board", "index": best}
	for s: int in NightState.EXTRA_SLOT + 1:
		var b: Vector3 = bench_pos(s)
		if absf(b.x - p.x) < BENCH_GAP * 0.5 and absf(b.z - p.z) < 0.8:
			return {"zone": "bench", "index": s}
	return {"zone": "", "index": -1}


## Screen position of a world point (for the 2D overlay).
func to_screen(p: Vector3) -> Vector2:
	return camera.unproject_position(p) if camera != null else Vector2.ZERO


func is_on_screen(p: Vector3) -> bool:
	return camera != null and not camera.is_position_behind(p)


# ================================================================ world

func _mat(c: Color, rough: float = 0.9, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.12
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mi)
	return mi


## The painted field plate behind the board (GDD §9: one painted plate per fight place; night 2+ uses
## the moonlit one). Stretched to cover the screen.
const PLATE_CLEAR: String = "res://art/field/plate_clear.jpg"
const PLATE_MOON: String = "res://art/field/plate_moon.jpg"
## Painted look: the camera sits higher and looks down more, so the board lies on the plate's meadow.
## Fitted so row 0 sits at y 200, your back row at y 555 and the bench on the plate's wall (y 625).
const PAINT_CAM_POS: Vector3 = Vector3(0.0, 14.0, 22.0)
const PAINT_CAM_LOOK: Vector3 = Vector3(0.0, 0.0, 1.5)
const PAINT_CAM_FOV: float = 28.0
var _plate: TextureRect


func _build_painted_world() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = PAINT_CAM_FOV
	camera.position = PAINT_CAM_POS
	add_child(camera)
	camera.look_at_from_position(camera.position, PAINT_CAM_LOOK, Vector3.UP)
	camera.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_plate = TextureRect.new()
	_plate.texture = load(PLATE_CLEAR)
	_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_plate)


## Each night uses the clear plate with a colder night grade; the red-moon plate is only for Blood Moon
## (GDD §9a; red means danger, so it never shows by accident, fix list R2-ART-46).
func set_night(night: int, effect_id: StringName = &"") -> void:
	if _plate != null:
		var blood: bool = effect_id == &"blood_moon"
		_plate.texture = load(PLATE_MOON if blood else PLATE_CLEAR)
		_plate.modulate = Color.WHITE if blood or night <= 1 else Color(0.8, 0.84, 0.97)


func _build_world() -> void:
	if UnitModel.painted:
		_build_painted_world()
		return
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = CAM_FOV
	camera.position = CAM_POS
	add_child(camera)
	camera.look_at_from_position(camera.position, CAM_LOOK, Vector3.UP)
	camera.current = true

	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.07, 0.16)
	sky_mat.sky_horizon_color = Color(0.22, 0.2, 0.3)
	sky_mat.ground_bottom_color = Color(0.04, 0.04, 0.05)
	sky_mat.ground_horizon_color = Color(0.2, 0.18, 0.24)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.38, 0.52)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.16, 0.24)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.78, 0.82, 1.0)
	moon.light_energy = 1.1
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	moon.rotation_degrees = Vector3(-58.0, -28.0, 0.0)
	add_child(moon)

	# Ground, the stone platform and a low wall around it.
	var ground := PlaneMesh.new()
	ground.size = Vector2(90, 90)
	_mesh(ground, _mat(Color(0.14, 0.17, 0.11)), Vector3(0, -0.42, 0), null, false)
	var slab := BoxMesh.new()
	slab.size = Vector3(14.6, 0.4, 13.4)
	_mesh(slab, _mat(Color(0.26, 0.24, 0.22)), Vector3(0, -0.22, 0.0))
	var bench_slab := BoxMesh.new()
	bench_slab.size = Vector3(14.6, 0.3, 2.0)
	_mesh(bench_slab, _mat(Color(0.3, 0.22, 0.15)), Vector3(0, -0.2, bench_pos(0).z))
	var wall_mat: StandardMaterial3D = _mat(Color(0.32, 0.3, 0.3))
	for side: float in [-1.0, 1.0]:
		var w := BoxMesh.new()
		w.size = Vector3(0.6, 0.8, 16.0)
		_mesh(w, wall_mat, Vector3(side * 7.8, 0.0, 0.6))
	var back := BoxMesh.new()
	back.size = Vector3(16.2, 2.2, 0.8)
	_mesh(back, wall_mat, Vector3(0, 0.7, -7.2))
	for k: int in 9:
		var merlon := BoxMesh.new()
		merlon.size = Vector3(0.9, 0.7, 0.8)
		_mesh(merlon, wall_mat, Vector3(-7.2 + float(k) * 1.8, 2.15, -7.2))
	# Torches on the corners: warm light against the moon.
	for p: Vector3 in [Vector3(-7.8, 0.0, -6.4), Vector3(7.8, 0.0, -6.4), Vector3(-7.8, 0.0, 6.4), Vector3(7.8, 0.0, 6.4)]:
		var post := CylinderMesh.new()
		post.top_radius = 0.08
		post.bottom_radius = 0.12
		post.height = 2.0
		_mesh(post, _mat(Color(0.3, 0.2, 0.12)), p + Vector3(0, 1.0, 0))
		var flame := SphereMesh.new()
		flame.radius = 0.2
		flame.height = 0.5
		_mesh(flame, _mat(Color(1.0, 0.6, 0.2), 0.5, 4.0), p + Vector3(0, 2.15, 0), null, false)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.3)
		light.light_energy = 1.6
		light.omni_range = 9.0
		light.position = p + Vector3(0, 2.4, 0)
		add_child(light)
		_torches.append(light)
	# Hills and trees far away, so the edges are not empty.
	var tree_mat: StandardMaterial3D = _mat(Color(0.08, 0.13, 0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in 40:
		var a: float = rng.randf_range(0.0, TAU)
		var d: float = rng.randf_range(13.0, 26.0)
		var pos := Vector3(cos(a) * d, -0.4, sin(a) * d * 0.8 - 6.0)
		if pos.z > -9.0 and absf(pos.x) < 14.0:
			continue
		if pos.z > 4.0:
			continue
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(0.8, 1.6)
		cone.height = rng.randf_range(2.5, 5.0)
		cone.radial_segments = 8
		_mesh(cone, tree_mat, pos + Vector3(0, cone.height * 0.5, 0))


## Painted look: thin linen hex outlines on the meadow (yours) and faint red ones (theirs); the bench is
## a row of outlined slots on the wall.
func _build_painted_board() -> void:
	var hexp := PackedVector2Array()
	for k: int in 6:
		var a: float = deg_to_rad(60.0 * float(k) - 30.0)
		hexp.append(Vector2(cos(a), sin(a)) * R * 0.97)
	var ring: ArrayMesh = _ring_mesh(hexp, 0.05)
	var mine := StandardMaterial3D.new()
	mine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mine.cull_mode = BaseMaterial3D.CULL_DISABLED
	mine.albedo_color = Color(0.94, 0.9, 0.83, 0.32)
	var theirs: StandardMaterial3D = mine.duplicate()
	theirs.albedo_color = Color(0.9, 0.35, 0.3, 0.22)
	for i: int in Hex.COUNT:
		_mesh(ring, mine if Hex.is_player_side(i) else theirs, hex_pos(i) + Vector3(0, 0.01, 0), null, false)
	var sq := PackedVector2Array([Vector2(0.62, 0.62), Vector2(-0.62, 0.62), Vector2(-0.62, -0.62), Vector2(0.62, -0.62)])
	var slot: ArrayMesh = _ring_mesh(sq, 0.07)
	# Bench slots sit on the stone wall: clear in prep (R2-PREP-20), hidden while a fight plays (R1-FIGHT-1).
	var faint: StandardMaterial3D = mine.duplicate()
	faint.albedo_color = Color(0.94, 0.9, 0.83, 0.5)
	_bench_slots = Node3D.new()
	add_child(_bench_slots)
	for s: int in NightState.EXTRA_SLOT:
		_mesh(slot, faint, bench_pos(s) + Vector3(0, 0.01, 0), _bench_slots, false)


func _build_board() -> void:
	if UnitModel.painted:
		_build_painted_board()
		return
	var tile := CylinderMesh.new()
	tile.top_radius = R * 0.93
	tile.bottom_radius = R * 0.97
	tile.height = 0.16
	tile.radial_segments = 6
	tile.rings = 1
	var mats: Array[StandardMaterial3D] = [
		_mat(Color(0.36, 0.33, 0.28)), _mat(Color(0.31, 0.29, 0.25)),   # yours
		_mat(Color(0.3, 0.21, 0.2)), _mat(Color(0.26, 0.18, 0.17)),     # theirs
	]
	for i: int in Hex.COUNT:
		var c: Vector2i = Hex.cell(i)
		var k: int = (0 if Hex.is_player_side(i) else 2) + ((c.x + c.y) & 1)
		var mi: MeshInstance3D = _mesh(tile, mats[k], hex_pos(i) + Vector3(0, -0.08, 0), null, false)
		mi.rotation.y = PI / 6.0
	var slot := BoxMesh.new()
	slot.size = Vector3(1.3, 0.1, 1.3)
	var slot_mat: StandardMaterial3D = _mat(Color(0.42, 0.31, 0.2))
	for s: int in NightState.EXTRA_SLOT:
		_mesh(slot, slot_mat, bench_pos(s) + Vector3(0, -0.05, 0), null, false)
	# The line between the two halves.
	var line := BoxMesh.new()
	line.size = Vector3(13.6, 0.02, 0.06)
	_mesh(line, _mat(Color(0.95, 0.75, 0.35), 0.5, 1.2), Vector3(0, 0.01, 0.0), null, false)


func _ring_mesh(points: PackedVector2Array, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = points.size()
	for k: int in n:
		var a: Vector2 = points[k]
		var b: Vector2 = points[(k + 1) % n]
		var ai: Vector2 = a * (1.0 - width / a.length())
		var bi: Vector2 = b * (1.0 - width / b.length())
		for v: Vector2 in [a, b, bi, a, bi, ai]:
			st.add_vertex(Vector3(v.x, 0, v.y))
	return st.commit()


func _build_cursor() -> void:
	var m: StandardMaterial3D = _mat(Color(1.0, 0.92, 0.4), 0.5, 2.2)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hexp := PackedVector2Array()
	for k: int in 6:
		var a: float = deg_to_rad(60.0 * float(k) - 30.0)
		hexp.append(Vector2(cos(a), sin(a)) * R * 0.95)
	_cursor_hex = _mesh(_ring_mesh(hexp, 0.12), m, Vector3.ZERO, null, false)
	var sq := PackedVector2Array([Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(-0.7, -0.7), Vector2(0.7, -0.7)])
	_cursor_bench = _mesh(_ring_mesh(sq, 0.12), m, Vector3.ZERO, null, false)
	_cursor_hex.visible = false
	_cursor_bench.visible = false


# ================================================================ prep

func _ensure(key: String, data: UnitData, star: int, enemy: bool, partner: bool, ghost: bool, tint: Color) -> UnitModel:
	var m: UnitModel = _models.get(key)
	if m != null and (m.data != data or m.star != star or m.ghost != ghost):
		m.queue_free()
		m = null
	if m == null:
		m = UnitModel.new()
		_units_root.add_child(m)
		m.setup(data, star, enemy, tint, partner, ghost)
		m.face(Vector3(0, 0, 1) if enemy else Vector3(0, 0, -1), true)
		m.set_meta("fresh", true)
		_models[key] = m
	return m


## Called right before every enemy model is built, so it also tells UnitModel tonight's enemy type
## (for the per-type painting art/units2d/_enemy_<type>.png).
func _enemy_tint() -> Color:
	UnitModel.enemy_kind = state.enemy_type.id if state != null and state.enemy_type != null else &""
	return state.enemy_type.color if state != null and state.enemy_type != null else Color(0.8, 0.2, 0.2)


## Matches the models to the board, bench, held unit and next wave. Called every frame in prep.
func sync_prep(delta: float) -> void:
	if state == null:
		return
	var want: Dictionary[String, bool] = {}
	var k: float = 1.0 - exp(-delta * 16.0)
	var cursor_pos: Vector3 = _cursor_world()
	for h: int in state.board:
		var u: OwnedUnit = state.board[h]
		_place(want, "o%d" % u.uid, u, hex_pos(h), cursor_pos, k)
	for s: int in state.bench.size():
		var b: OwnedUnit = state.bench[s]
		if b != null:
			_place(want, "o%d" % b.uid, b, bench_pos(s), cursor_pos, k)
	var wave: Array[UnitPlacement] = state.wave() if not state.is_over() else ([] as Array[UnitPlacement])
	for i: int in wave.size():
		var p: UnitPlacement = wave[i]
		var key: String = "w%d" % i
		var m: UnitModel = _ensure(key, p.data, p.star, true, false, true, _enemy_tint())
		m.position = hex_pos(p.hex)
		want[key] = true
	for key: String in _models.keys():
		if not want.has(key):
			_models[key].queue_free()
			_models.erase(key)
	_update_cursor()


func _place(want: Dictionary[String, bool], key: String, u: OwnedUnit, spot: Vector3, cursor_pos: Vector3, k: float) -> void:
	var m: UnitModel = _ensure(key, u.data, u.star, false, u.is_partner, false, Color.WHITE)
	var held: bool = prep != null and prep.held == u
	var goal: Vector3 = spot
	if held:
		goal = cursor_pos + Vector3(0, 0.7, 0.25)
	# Bench units are drawn smaller than field units (GDD §4: 55%), so the two never look the same.
	var on_bench: bool = not held and UnitModel.painted and is_equal_approx(spot.z, bench_pos(0).z)
	var sc: Vector3 = Vector3.ONE * (BENCH_SCALE if on_bench else 1.0)
	if m.has_meta("fresh"):
		m.remove_meta("fresh")
		m.position = goal
		m.scale = sc
	else:
		m.position = m.position.lerp(goal, k)
		m.scale = m.scale.lerp(sc, k)
	m.moving = false
	m.face(Vector3(0, 0, -1))
	want[key] = true


func _cursor_world() -> Vector3:
	if prep == null:
		return Vector3.ZERO
	match prep.zone:
		PrepBoard.Zone.BOARD:
			return hex_pos(prep.hex_cursor)
		PrepBoard.Zone.BENCH:
			return bench_pos(prep.bench_cursor)
	return bench_pos(4) + Vector3(0, 0, 1.2)


func _update_cursor() -> void:
	var show: bool = not in_fight and prep != null
	_cursor_hex.visible = show and prep.zone == PrepBoard.Zone.BOARD
	_cursor_bench.visible = show and prep.zone == PrepBoard.Zone.BENCH
	if _cursor_hex.visible:
		_cursor_hex.position = hex_pos(prep.hex_cursor) + Vector3(0, 0.02, 0)
	if _cursor_bench.visible:
		_cursor_bench.position = bench_pos(prep.bench_cursor) + Vector3(0, 0.02, 0)


## Screen point of the cursor (for the hold ring).
func cursor_screen() -> Vector2:
	return to_screen(_cursor_world() + Vector3(0, 1.0, 0))


## Unit models in prep with what the overlay draws above them.
func prep_tags() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null:
		return out
	for key: String in _models:
		var m: UnitModel = _models[key]
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			continue
		out.append({"pos": m.position + Vector3(0, m.top_height, 0), "star": m.star, "enemy": m.enemy,
			"id": m.data.id, "partner": m.partner, "elite": m.data.threat > 1, "hp": -1.0, "mana": -1.0, "ghost": m.ghost, "shield": false, "stun": false})
	return out


# ================================================================ fight

func clear_units() -> void:
	for key: String in _models:
		_models[key].queue_free()
	_models.clear()
	for id: int in _fight_models:
		_fight_models[id].queue_free()
	_fight_models.clear()
	_targets.clear()
	_dead_left.clear()
	for s: Dictionary in _shots:
		(s["node"] as Node3D).queue_free()
	_shots.clear()
	for b: Dictionary in _bursts:
		(b["node"] as Node3D).queue_free()
	_bursts.clear()
	floaters.clear()


func start_fight(s: CombatSim) -> void:
	clear_units()
	sim = s
	in_fight = true
	if _bench_slots != null:
		_bench_slots.visible = false
	_victory_done = false
	_update_cursor()
	for u: CombatUnit in sim.units:
		var m := UnitModel.new()
		_units_root.add_child(m)
		var enemy: bool = u.side == CombatUnit.Team.ENEMY
		m.setup(u.data, u.star, enemy, _enemy_tint(), _is_partner_unit(u), false)
		m.position = hex_pos(u.hex)
		m.face(Vector3(0, 0, 1) if enemy else Vector3(0, 0, -1), true)
		_fight_models[u.id] = m
	# The bench stays visible during the fight, like TFT.
	for sl: int in state.bench.size() if state != null else 0:
		var b: OwnedUnit = state.bench[sl]
		if b != null:
			var bm: UnitModel = _ensure("o%d" % b.uid, b.data, b.star, false, b.is_partner, false, Color.WHITE)
			bm.position = bench_pos(sl)
			bm.scale = Vector3.ONE * (BENCH_SCALE if UnitModel.painted else 1.0)
			bm.remove_meta("fresh")


func _is_partner_unit(u: CombatUnit) -> bool:
	return state != null and state.partner != null and u.side == CombatUnit.Team.PLAYER and u.data == state.partner


## Bond marks after a won fight (GDD §7): "+1" with a banner for normal units, "♥ +2" for romance options.
func add_bond_marks(gains: Dictionary) -> void:
	if sim == null:
		return
	var done: Dictionary[StringName, bool] = {}
	for u: CombatUnit in sim.units:
		if u.side != CombatUnit.Team.PLAYER or done.has(u.data.id) or not gains.has(u.data.id) or not _fight_models.has(u.id):
			continue
		done[u.data.id] = true
		var heart: bool = u.data.is_romance() and u.data.romance_no < 6
		floaters.append({"pos": _fight_models[u.id].position + Vector3(0, _fight_models[u.id].top_height + 0.7, 0),
			"text": ("♥ +%d" if heart else "⚑ +%d") % int(gains[u.data.id]), "t": 2.2,
			"color": UiTheme.PINK if heart else UiTheme.GOLD, "big": true})


func end_fight() -> void:
	in_fight = false
	if _bench_slots != null:
		_bench_slots.visible = true
	sim = null
	clear_units()


func _attack_seconds(u: CombatUnit, speed: int) -> float:
	var per_s: float = float(maxi(1, u.attack_speed)) / 1000.0
	return clampf(0.8 / maxf(1.0, per_s * 0.8 * 1.25), 0.25, 0.8) / float(maxi(1, speed))


## New sim events since `from_index` (the screen calls this after each sim tick).
func take_events(from_index: int, speed: int) -> void:
	var ev: PackedInt32Array = sim.events
	var i: int = from_index
	while i + 4 < ev.size():
		var type: int = ev[i + 1]
		var a: int = ev[i + 2]
		var b: int = ev[i + 3]
		var v: int = ev[i + 4]
		match type:
			CombatSim.Ev.ATTACK:
				var src: CombatUnit = sim.units[a]
				var len: float = _attack_seconds(src, speed)
				_targets[a] = b
				_fight_models[a].play("attack", len)
				if src.is_ranged:
					_shoot(a, b, len * 0.5, src.data.role)
			CombatSim.Ev.DAMAGE:
				if b > 0:
					var u: CombatUnit = sim.units[a]
					_fight_models[a].play("hit")
					floaters.append({"pos": _fight_models[a].position + Vector3(randf_range(-0.3, 0.3), _fight_models[a].top_height, 0),
						"text": str(b), "t": 0.8, "color": UiTheme.BAD if u.side == CombatUnit.Team.PLAYER else UiTheme.PARCH, "big": b >= 150})
			CombatSim.Ev.HEAL:
				if b > 0:
					floaters.append({"pos": _fight_models[a].position + Vector3(0, _fight_models[a].top_height, 0),
						"text": "+%d" % b, "t": 0.8, "color": UiTheme.GOOD, "big": false})
			CombatSim.Ev.CAST:
				var c: CombatUnit = sim.units[a]
				_fight_models[a].play("cast", 0.9 / float(maxi(1, speed)))
				if b >= 0 and b < sim.units.size():
					_targets[a] = b
					_burst(_fight_models[b].position, c.side == CombatUnit.Team.PLAYER)
				floaters.append({"pos": _fight_models[a].position + Vector3(0, _fight_models[a].top_height + 0.4, 0),
					"text": c.data.ability.display_name if c.data.ability != null else "", "t": 1.1, "color": Color(0.65, 0.8, 1.0), "big": true})
			CombatSim.Ev.SHIELD:
				_burst(_fight_models[a].position, true, Color(0.6, 0.8, 1.0))
			CombatSim.Ev.DEATH:
				_fight_models[a].play("die", 1.2)
				_dead_left[a] = 1.8
		i += 5


func _shoot(from_id: int, to_id: int, delay: float, role: UnitData.Role) -> void:
	var node := MeshInstance3D.new()
	if role == UnitData.Role.ARCHER:
		var arrow := BoxMesh.new()
		arrow.size = Vector3(0.05, 0.05, 0.7)
		node.mesh = arrow
		node.material_override = _mat(Color(0.95, 0.85, 0.6), 0.5, 0.6)
	else:
		var bolt := SphereMesh.new()
		bolt.radius = 0.16
		bolt.height = 0.32
		node.mesh = bolt
		var c: Color = Color(1.0, 0.85, 0.4) if role == UnitData.Role.CLERIC else Color(0.7, 0.5, 1.0)
		node.material_override = _mat(c, 0.3, 4.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	_fx_root.add_child(node)
	_shots.append({"node": node, "from": from_id, "to": to_id, "t": -delay, "len": 0.28})


func _burst(at: Vector3, friendly: bool, col: Color = Color(-1, 0, 0)) -> void:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	var c: Color = col if col.r >= 0.0 else (Color(0.7, 0.55, 1.0) if friendly else UiTheme.PARCH)
	var m: StandardMaterial3D = _mat(c, 0.3, 3.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node: MeshInstance3D = _mesh(s, m, at + Vector3(0, 0.9, 0), _fx_root, false)
	_bursts.append({"node": node, "t": 0.0, "len": 0.45})


func fight_tags() -> Array[Dictionary]:
	var out: Array[Dictionary] = prep_tags()
	if sim == null:
		return out
	for u: CombatUnit in sim.units:
		if not u.alive or not _fight_models.has(u.id):
			continue
		var m: UnitModel = _fight_models[u.id]
		out.append({"pos": m.position + Vector3(0, m.top_height, 0), "star": u.star, "enemy": u.side == CombatUnit.Team.ENEMY,
			"id": u.data.id, "partner": m.partner, "elite": u.data.threat > 1, "hp": float(u.hp) / float(maxi(1, u.max_hp)),
			"mana": float(u.mana) / float(u.max_mana) if u.max_mana > 0 and u.side == CombatUnit.Team.PLAYER else -1.0,
			"ghost": false, "shield": u.shield > 0 and u.shield_until >= sim.tick, "stun": u.stun_ticks > 0})
	return out


func _process(delta: float) -> void:
	_time += delta
	for k: int in _torches.size():
		_torches[k].light_energy = 1.5 + sin(_time * 9.0 + float(k) * 1.7) * 0.12 + sin(_time * 23.0 + float(k)) * 0.06
	if in_fight and sim != null:
		_process_fight(delta)
	elif not in_fight:
		sync_prep(delta)
	for f: Dictionary in floaters:
		f["t"] = float(f["t"]) - delta
		f["pos"] = (f["pos"] as Vector3) + Vector3(0, 1.1 * delta, 0)
	floaters = floaters.filter(func(f: Dictionary) -> bool: return float(f["t"]) > 0.0)


func _process_fight(delta: float) -> void:
	var k: float = 1.0 - exp(-delta * 10.0)
	for u: CombatUnit in sim.units:
		var m: UnitModel = _fight_models.get(u.id)
		if m == null:
			continue
		if not u.alive:
			m.moving = false
			if _dead_left.has(u.id):
				_dead_left[u.id] = _dead_left[u.id] - delta
				if _dead_left[u.id] <= 0.0:
					m.visible = false
			continue
		var goal: Vector3 = hex_pos(u.hex)
		var step: Vector3 = goal - m.position
		m.moving = step.length() > 0.12
		m.position = m.position.lerp(goal, k)
		m.set_stunned(u.stun_ticks > 0)
		if m.moving:
			m.face(step)
		elif _targets.has(u.id) and _fight_models.has(_targets[u.id]):
			m.face(_fight_models[_targets[u.id]].position - m.position)
	if sim.is_over() and not _victory_done:
		_victory_done = true
		for u: CombatUnit in sim.units:
			if u.alive and _fight_models.has(u.id):
				_fight_models[u.id].play("victory")
	for s: Dictionary in _shots:
		s["t"] = float(s["t"]) + delta
		var node: MeshInstance3D = s["node"]
		var t: float = float(s["t"]) / float(s["len"])
		if t < 0.0:
			continue
		var a: UnitModel = _fight_models.get(int(s["from"]))
		var b: UnitModel = _fight_models.get(int(s["to"]))
		if a == null or b == null or t >= 1.0:
			node.visible = false
			continue
		node.visible = true
		var p0: Vector3 = a.position + Vector3(0, 1.3, 0)
		var p1: Vector3 = b.position + Vector3(0, 1.0, 0)
		var p: Vector3 = p0.lerp(p1, t) + Vector3(0, sin(t * PI) * 0.8, 0)
		var nxt: Vector3 = p0.lerp(p1, minf(1.0, t + 0.05)) + Vector3(0, sin(minf(1.0, t + 0.05) * PI) * 0.8, 0)
		node.position = p
		if nxt.distance_to(p) > 0.001:
			node.look_at(nxt, Vector3.UP)
	for s: Dictionary in _shots.filter(func(x: Dictionary) -> bool: return float(x["t"]) >= float(x["len"])):
		(s["node"] as Node3D).queue_free()
	_shots = _shots.filter(func(x: Dictionary) -> bool: return float(x["t"]) < float(x["len"]))
	for b: Dictionary in _bursts:
		b["t"] = float(b["t"]) + delta
		var f: float = float(b["t"]) / float(b["len"])
		var node: MeshInstance3D = b["node"]
		node.scale = Vector3.ONE * (0.4 + f * 1.4)
		(node.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - f, 0.0, 1.0) * 0.7
	for b: Dictionary in _bursts.filter(func(x: Dictionary) -> bool: return float(x["t"]) >= float(x["len"])):
		(b["node"] as Node3D).queue_free()
	_bursts = _bursts.filter(func(x: Dictionary) -> bool: return float(x["t"]) < float(x["len"]))
