## The castle by day (GDD §5), behind the day shop: courtyard, walls, the keep, and one spot per building.
## A building you don't own yet is a wooden frame on its plot; each level adds to it. Your partner waits
## in the courtyard. Stand-in shapes made in code until the art pass (M7 day-castle building art).
## Reads levels only; never changes the run.
class_name Castle3D
extends Node3D

## Plot per building id: where it stands in the courtyard.
const PLOTS: Dictionary[StringName, Vector3] = {
	&"treasury": Vector3(-5.2, 0.0, -1.6),
	&"barracks": Vector3(5.0, 0.0, -1.4),
	&"chapel": Vector3(-1.2, 0.0, -5.4),
	&"market": Vector3(2.6, 0.0, 2.6),
}
const CAM_LOOK: Vector3 = Vector3(0.0, 0.6, -1.0)
## The shop covers the left of the screen: shift the view so the castle sits on the right.
const CAM_SHIFT: float = -11.5

var camera: Camera3D
## Building levels to show (id -> level). Call refresh() after changing.
var levels: Dictionary[StringName, int] = {}
## The building the cursor is on (glow ring), or &"".
var focus: StringName = &""
var partner: UnitData

var _plots: Dictionary[StringName, Node3D] = {}
var _ring: MeshInstance3D
var _partner_model: UnitModel
var _time: float = 0.0
var _built: Dictionary[StringName, int] = {}
## Painted look: the hub painting behind the day shop, and the partner's painting in front of it.
const HUB: String = "res://art/field/hub.jpg"
## The shop panel covers the left; slide the painting right so the chapel, the market and the gate show.
const HUB_SHIFT: float = 210.0
var _hub_partner: TextureRect
var _painted: bool = false


func _ready() -> void:
	if UnitModel.painted:
		_painted = true
		_build_hub()
		return
	_build_world()
	for id: StringName in PLOTS:
		var n := Node3D.new()
		n.name = String(id)
		n.position = PLOTS[id]
		add_child(n)
		_plots[id] = n
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.0
	torus.outer_radius = 2.25
	_ring.mesh = torus
	_ring.material_override = _mat(Color(1.0, 0.85, 0.35), 0.4, 2.5)
	_ring.visible = false
	add_child(_ring)
	refresh()


func refresh() -> void:
	if _painted:
		_refresh_hub()
		return
	for id: StringName in _plots:
		var lv: int = levels.get(id, 0)
		if _built.get(id, -1) == lv:
			continue
		_built[id] = lv
		var root: Node3D = _plots[id]
		for c: Node in root.get_children():
			c.queue_free()
		_build_building(id, lv, root)
	if partner != null and (_partner_model == null or _partner_model.data != partner):
		if _partner_model != null:
			_partner_model.queue_free()
		_partner_model = UnitModel.new()
		add_child(_partner_model)
		_partner_model.setup(partner, 1, false, Color.WHITE, true)
		_partner_model.position = Vector3(0.6, 0.0, 3.4)
		_partner_model.face(Vector3(0.0, 0.0, 1.0), true)
	_ring.visible = focus != &"" and _plots.has(focus)
	if _ring.visible:
		_ring.position = _plots[focus].position + Vector3(0, 0.06, 0)


func _process(delta: float) -> void:
	_time += delta
	if _painted:
		if _hub_partner != null:
			_hub_partner.position.y = 400.0 + (0.0 if Settings.current().reduced_motion else sin(_time * 1.6) * 3.0)
		return
	# A slow sway of the camera so the castle feels alive.
	var a: float = sin(_time * 0.12) * 0.22
	var pos := Vector3(sin(a) * 33.0, 24.0, cos(a) * 33.0 + 2.0)
	camera.look_at_from_position(pos, CAM_LOOK, Vector3.UP)
	if _ring.visible:
		_ring.rotation.y = _time * 0.6
		(_ring.material_override as StandardMaterial3D).emission_energy_multiplier = 1.8 + sin(_time * 4.0) * 0.8


# ================================================================ painted hub

func _build_hub() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var back := ColorRect.new()
	back.color = UiTheme.INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(back)
	var plate := TextureRect.new()
	plate.name = "Hub"
	plate.texture = load(HUB)
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.position = Vector2(HUB_SHIFT, 0.0)
	plate.size = Vector2(1280.0, 800.0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(plate)
	_hub_partner = TextureRect.new()
	_hub_partner.name = "Partner"
	_hub_partner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_partner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_hub_partner.position = Vector2(800.0, 400.0)
	_hub_partner.size = Vector2(170.0, 270.0)
	_hub_partner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hub_partner)
	_refresh_hub()


func _refresh_hub() -> void:
	if _hub_partner == null:
		return
	_hub_partner.visible = partner != null
	if partner == null:
		return
	var own: String = UnitModel.PAINT_DIR % String(partner.id)
	_hub_partner.texture = load(own) if ResourceLoader.exists(own) else UnitModel.token_texture(partner, false)


# ================================================================ buildings

func _build_building(id: StringName, lv: int, root: Node3D) -> void:
	var stone: StandardMaterial3D = _mat(Color(0.62, 0.58, 0.52))
	var dark: StandardMaterial3D = _mat(Color(0.42, 0.38, 0.34))
	var wood: StandardMaterial3D = _mat(Color(0.45, 0.3, 0.18))
	# Every plot has a paved base.
	var base := CylinderMesh.new()
	base.top_radius = 1.9
	base.bottom_radius = 2.0
	base.height = 0.12
	base.radial_segments = 8
	_mesh(base, _mat(Color(0.5, 0.46, 0.4)), Vector3(0, 0.06, 0), root)
	if lv <= 0:
		_frame(root, wood)
		return
	match id:
		&"treasury":
			_mesh(_box(2.4, 1.8, 2.0), stone, Vector3(0, 1.0, 0), root)
			_roof(root, Vector3(0, 1.9, 0), 2.7, 2.3, _mat(Color(0.86, 0.66, 0.22), 0.35, 0.0, 0.6))
			_mesh(_box(0.7, 1.0, 0.1), wood, Vector3(0, 0.6, 1.02), root)
			if lv >= 2:
				for k: int in 3:
					var chest: MeshInstance3D = _mesh(_box(0.5, 0.35, 0.35), _mat(Color(0.55, 0.36, 0.16)), Vector3(-0.9 + k * 0.9, 0.3, 1.45), root)
					chest.rotation.y = 0.2 * (k - 1)
				_mesh(_sphere(0.22), _mat(Color(1.0, 0.82, 0.3), 0.3, 0.0, 0.8), Vector3(0, 0.6, 1.45), root)
		&"barracks":
			_mesh(_box(3.0, 1.4, 1.8), stone, Vector3(0, 0.8, -0.3), root)
			_roof(root, Vector3(0, 1.5, -0.3), 3.3, 2.1, _mat(Color(0.55, 0.2, 0.17)))
			for k: int in 3:
				_mesh(_box(0.1, 1.2, 0.1), wood, Vector3(-0.8 + k * 0.8, 0.6, 1.1), root)
			_banner(root, Vector3(1.6, 0, 0.9), Color(0.7, 0.15, 0.15))
			if lv >= 2:
				_mesh(_box(1.4, 2.6, 1.4), dark, Vector3(-1.2, 1.4, -0.6), root)
				_battlements(root, Vector3(-1.2, 2.8, -0.6), 1.4)
				_banner(root, Vector3(-1.6, 0, 0.9), Color(0.7, 0.15, 0.15))
		&"chapel":
			_mesh(_box(2.0, 2.0, 2.6), _mat(Color(0.86, 0.83, 0.76)), Vector3(0, 1.1, 0), root)
			_roof(root, Vector3(0, 2.1, 0), 2.3, 2.9, _mat(Color(0.3, 0.36, 0.52)))
			_mesh(_box(0.8, 2.0, 0.8), _mat(Color(0.86, 0.83, 0.76)), Vector3(0, 3.0, 1.0), root)
			var spire := CylinderMesh.new()
			spire.top_radius = 0.0
			spire.bottom_radius = 0.6
			spire.height = 1.4
			spire.radial_segments = 4
			_mesh(spire, _mat(Color(0.3, 0.36, 0.52)), Vector3(0, 4.7, 1.0), root).rotation.y = PI / 4.0
			_mesh(_box(0.5, 0.7, 0.05), _mat(Color(0.5, 0.75, 1.0), 0.2, 0.0, 1.2), Vector3(0, 1.4, 1.32), root)
		&"market":
			for k: int in 3:
				var p := Vector3(-1.1 + k * 1.1, 0, 0.2 * (k - 1))
				_mesh(_box(0.9, 0.6, 0.6), wood, p + Vector3(0, 0.3, 0), root)
				var cloth := _mesh(_box(1.0, 0.06, 0.8), _mat([Color(0.8, 0.3, 0.25), Color(0.3, 0.55, 0.8), Color(0.85, 0.7, 0.25)][k]), p + Vector3(0, 1.3, 0), root)
				cloth.rotation.x = 0.25
				for sx: float in [-0.42, 0.42]:
					_mesh(_box(0.06, 1.3, 0.06), wood, p + Vector3(sx, 0.65, -0.3), root)


## A building plot not built yet: a wooden frame.
func _frame(root: Node3D, wood: StandardMaterial3D) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.8, 0.8]:
			_mesh(_box(0.12, 1.6, 0.12), wood, Vector3(x, 0.8, z), root)
	for z: float in [-0.8, 0.8]:
		_mesh(_box(2.1, 0.1, 0.1), wood, Vector3(0, 1.6, z), root)
	for x: float in [-1.0, 1.0]:
		_mesh(_box(0.1, 0.1, 1.7), wood, Vector3(x, 1.6, 0), root)
	_mesh(_box(0.6, 0.3, 0.4), _mat(Color(0.6, 0.57, 0.52)), Vector3(0.4, 0.15, 0.3), root)


func _roof(root: Node3D, pos: Vector3, w: float, d: float, mat: Material) -> void:
	var prism := PrismMesh.new()
	prism.size = Vector3(w, 1.0, d)
	_mesh(prism, mat, pos + Vector3(0, 0.5, 0), root)


func _banner(root: Node3D, pos: Vector3, c: Color) -> void:
	_mesh(_box(0.06, 2.4, 0.06), _mat(Color(0.3, 0.22, 0.14)), pos + Vector3(0, 1.2, 0), root)
	_mesh(_box(0.6, 0.8, 0.03), _mat(c), pos + Vector3(0.33, 1.9, 0), root)


func _battlements(root: Node3D, pos: Vector3, w: float) -> void:
	var m: StandardMaterial3D = _mat(Color(0.42, 0.38, 0.34))
	for k: int in 3:
		_mesh(_box(0.3, 0.35, 0.3), m, pos + Vector3(-w * 0.35 + k * w * 0.35, 0.17, w * 0.4), root)


# ================================================================ world

func _build_world() -> void:
	camera = Camera3D.new()
	camera.fov = 40.0
	camera.h_offset = CAM_SHIFT
	camera.v_offset = -1.5
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 24.0, 35.0), CAM_LOOK, Vector3.UP)
	camera.current = true
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.52, 0.82)
	sky_mat.sky_horizon_color = Color(0.86, 0.78, 0.66)
	sky_mat.ground_horizon_color = Color(0.6, 0.56, 0.48)
	sky_mat.ground_bottom_color = Color(0.2, 0.2, 0.16)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.7, 0.66)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.72, 0.74)
	env.fog_density = 0.0025
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	add_child(sun)

	var grass := PlaneMesh.new()
	grass.size = Vector2(120, 120)
	_mesh(grass, _mat(Color(0.33, 0.45, 0.22)), Vector3(0, -0.05, 0), self, false)
	var yard := CylinderMesh.new()
	yard.top_radius = 9.2
	yard.bottom_radius = 9.4
	yard.height = 0.1
	yard.radial_segments = 8
	_mesh(yard, _mat(Color(0.56, 0.5, 0.42)), Vector3(0, 0.0, -0.5), self, false)
	# Curtain wall: 8 sides with towers, the gate toward the camera.
	var wall: StandardMaterial3D = _mat(Color(0.6, 0.56, 0.5))
	var tower: StandardMaterial3D = _mat(Color(0.55, 0.51, 0.46))
	for k: int in 8:
		var a0: float = TAU * float(k) / 8.0 + PI / 8.0
		var a1: float = a0 + TAU / 8.0
		var p0 := Vector3(sin(a0), 0, cos(a0)) * 10.0 + Vector3(0, 0, -0.5)
		var p1 := Vector3(sin(a1), 0, cos(a1)) * 10.0 + Vector3(0, 0, -0.5)
		var mid: Vector3 = (p0 + p1) * 0.5
		var is_gate: bool = k == 7   # the wall piece facing the camera
		var height: float = 1.4 if is_gate else 2.6
		var seg := _mesh(_box(p0.distance_to(p1), height, 0.8), wall, mid + Vector3(0, height * 0.5, 0), self)
		seg.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
		var t := CylinderMesh.new()
		t.top_radius = 1.0
		t.bottom_radius = 1.15
		t.height = 4.0
		t.radial_segments = 10
		_mesh(t, tower, p0 + Vector3(0, 2.0, 0), self)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = 1.3
		cap.height = 1.6
		cap.radial_segments = 10
		_mesh(cap, _mat(Color(0.4, 0.22, 0.2)), p0 + Vector3(0, 4.8, 0), self)
	# The keep at the back.
	_mesh(_box(4.6, 6.0, 3.6), _mat(Color(0.58, 0.54, 0.49)), Vector3(3.4, 3.0, -7.0), self)
	_battlements(self, Vector3(3.4, 6.0, -7.0), 4.6)
	_banner(self, Vector3(3.4, 6.0, -7.0), Color(0.15, 0.25, 0.6))
	# A well in the middle of the courtyard.
	var well := CylinderMesh.new()
	well.top_radius = 0.7
	well.bottom_radius = 0.75
	well.height = 0.7
	_mesh(well, _mat(Color(0.5, 0.47, 0.43)), Vector3(-1.6, 0.35, 1.8), self)
	# Trees outside the walls.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var leaf: StandardMaterial3D = _mat(Color(0.2, 0.36, 0.17))
	for k: int in 60:
		var a: float = rng.randf_range(0.0, TAU)
		var d: float = rng.randf_range(13.0, 34.0)
		var pos := Vector3(cos(a) * d, 0, sin(a) * d - 4.0)
		if pos.z > 6.0 and absf(pos.x) < 10.0:
			continue
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(0.9, 1.7)
		cone.height = rng.randf_range(2.6, 5.0)
		cone.radial_segments = 8
		_mesh(cone, leaf, pos + Vector3(0, cone.height * 0.5, 0), self)


# ================================================================ helpers

func _mat(c: Color, rough: float = 0.9, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s
