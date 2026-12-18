## One unit on the 3D board. Loads the real model from art/units3d/<id>/<id>.glb when it exists
## (contract: docs/pipelines/unit-models.md), otherwise builds a stand-in from simple shapes.
## Both answer to the same animation names: idle, walk, attack, cast, hit, die, victory, stunned.
## Presentation only: never reads or changes the sim.
class_name UnitModel
extends Node3D

const MODEL_DIR: String = "res://art/units3d/%s/%s.glb"
## Painted look (Jorn, 17 Dec: 3D models dropped): units are painted cut-outs standing on the field.
## art/units2d/<id>.png; a unit with no painting yet shows a heraldic shield token. Enemies use their own
## painting if one exists (bosses), else art/units2d/_enemy_<type>.png for tonight's enemy type, else the
## shared art/units2d/_enemy.png tinted by enemy type.
const PAINT_DIR: String = "res://art/units2d/%s.png"
const ENEMY_PAINT: String = "res://art/units2d/_enemy.png"
## Paintings cut off at the legs (old card crops). On the field they use the shield token until a
## full-body painting exists (needs PC art; fix list R2-ART-45). Talk scenes may still use them.
const NOT_FULL_BODY: Array[StringName] = [&"elven_ranger", &"pyromancer", &"royal_champion"]
const ENEMY_TYPE_PAINT: String = "res://art/units2d/_enemy_%s.png"
## Tonight's enemy type id (set by the board before it builds enemy models).
static var enemy_kind: StringName = &""
## Height of a painted unit on the board, in meters (1 hex = 1 m centre to corner).
const PAINT_HEIGHT: float = 2.7
static var painted: bool = true
static var _tokens: Dictionary[String, Texture2D] = {}
const ANIMS: PackedStringArray = ["idle", "walk", "attack", "cast", "hit", "die", "victory", "stunned"]
## Scale by star and rank (in game, not in the file).
const STAR_SCALE: Array[float] = [1.0, 1.0, 1.12, 1.25]
const ELITE_SCALE: float = 1.2
## Every unit is drawn this much bigger than its file, so units read well from the TFT camera.
const BOARD_SCALE: float = 1.3
## Bosses (threat 4) stand out: half again as big as a normal enemy.
const BOSS_SCALE: float = 1.5

var data: UnitData
var star: int = 1
var enemy: bool = false
var partner: bool = false
var tint: Color = Color.WHITE
var ghost: bool = false
const GHOST: Color = Color(0.5, 0.53, 0.62, 0.5)
## True while the board moves this model (plays walk).
var moving: bool = false
## Head height in meters (for bars and floaters), already scaled.
var top_height: float = 2.0
var real_model: bool = false
var dead: bool = false

var _rig: Node3D            # everything that animates; the base ring stays put
var _anim: AnimationPlayer  # real models only
var _body: Node3D
var _arm_r: Node3D
var _arm_l: Node3D
var _leg_r: Node3D
var _leg_l: Node3D
var _glow: MeshInstance3D
var _ring: MeshInstance3D
var _mats: Array[StandardMaterial3D] = []
var _t: float = 0.0
var _action: String = ""
var _action_t: float = 0.0
var _action_len: float = 0.0
var _flash: float = 0.0
var _victory: bool = false
var _stunned: bool = false
var _flashing: bool = false
var _saved_emit: Array[Array] = []
var _paper: Node3D          # painted mode: moves for lunge and bob
var _sprite: Sprite3D
var _label: Label3D
var _paint_top: float = PAINT_HEIGHT


## The player's picked outfit per unit (set from the profile by RunFlow and the Gallery). 1 = the Step 2
## outfit: a real `<id>_outfit2.glb` when the art is in, else the stand-in in its second colors.
static var outfits: Dictionary[StringName, int] = {}
const OUTFIT2_FILE: String = "res://art/units3d/%s/%s_outfit2.glb"


## Builds the model. tint colors enemies by enemy type.
func setup(unit: UnitData, stars: int, is_enemy: bool, enemy_tint: Color = Color.WHITE, is_partner: bool = false, is_ghost: bool = false) -> void:
	data = unit
	star = clampi(stars, 1, 3)
	enemy = is_enemy
	tint = enemy_tint
	partner = is_partner
	ghost = is_ghost
	_t = randf() * 10.0
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	if painted:
		_build_paper()
		_build_ring()
		var ps: float = STAR_SCALE[star] * (BOSS_SCALE if unit.threat >= 4 else (ELITE_SCALE if unit.threat > 1 else 1.0))
		_rig.scale = Vector3.ONE * ps
		top_height = _paint_top * ps
		set_ghost(is_ghost)
		play("idle")
		return
	var path: String = MODEL_DIR % [String(unit.id), String(unit.id)]
	if outfit() == 1 and ResourceLoader.exists(OUTFIT2_FILE % [String(unit.id), String(unit.id)]):
		path = OUTFIT2_FILE % [String(unit.id), String(unit.id)]
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path) as PackedScene
		if scene != null:
			var inst: Node = scene.instantiate()
			_rig.add_child(inst)
			_anim = _find_anim(inst)
			real_model = true
			_collect_materials(inst)
			top_height = 2.0
	if not real_model:
		_build_stand_in()
	_build_ring()
	var s: float = BOARD_SCALE * STAR_SCALE[star] * (BOSS_SCALE if unit.threat >= 4 else (ELITE_SCALE if unit.threat > 1 else 1.0))
	_rig.scale = Vector3.ONE * s
	top_height *= s
	set_ghost(is_ghost)
	play("idle")


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c: Node in n.get_children():
		var a: AnimationPlayer = _find_anim(c)
		if a != null:
			return a
	return null


func _collect_materials(n: Node) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		for i: int in mi.get_surface_override_material_count():
			var m: Material = mi.get_active_material(i)
			if m is StandardMaterial3D:
				var copy: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
				mi.set_surface_override_material(i, copy)
				_mats.append(copy)
	for c: Node in n.get_children():
		_collect_materials(c)


# ---------------------------------------------------------------- painted

func _build_paper() -> void:
	_paper = Node3D.new()
	_paper.name = "Paper"
	_rig.add_child(_paper)
	_sprite = Sprite3D.new()
	_sprite.name = "Paint"
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = false
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.centered = true
	var tex: Texture2D = null
	var own: String = PAINT_DIR % String(data.id)
	var kind_paint: String = ENEMY_TYPE_PAINT % String(enemy_kind)
	if ResourceLoader.exists(own) and not NOT_FULL_BODY.has(data.id):
		tex = load(own)
	elif enemy and enemy_kind != &"" and ResourceLoader.exists(kind_paint):
		tex = load(kind_paint)
	elif enemy and ResourceLoader.exists(ENEMY_PAINT):
		tex = load(ENEMY_PAINT)
		_sprite.modulate = Color(1, 1, 1).lerp(tint, 0.35)
	if tex == null:
		tex = token_texture(data, enemy)
	_sprite.texture = tex
	var is_token: bool = tex == _tokens.get(_token_key(data, enemy))
	var h: float = 1.15 if is_token else PAINT_HEIGHT
	_sprite.pixel_size = h / float(tex.get_height())
	_sprite.position = Vector3(0, h * 0.5 + (0.25 if is_token else 0.0), 0)
	_paint_top = h + (0.25 if is_token else 0.0)
	_paper.add_child(_sprite)
	if is_token:
		_label = Label3D.new()
		_label.text = data.short_name if data.short_name != "" else data.display_name.substr(0, 2)
		_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_label.font = UiTheme.font("bold")
		_label.font_size = 64
		_label.pixel_size = 0.0045
		_label.outline_size = 12
		_label.modulate = UiTheme.PARCH
		_label.outline_modulate = Color(0.09, 0.08, 0.1)
		_label.position = Vector3(0, h * 0.55 + 0.25, 0.02)
		_label.no_depth_test = false
		_paper.add_child(_label)


static func _token_key(d: UnitData, is_enemy: bool) -> String:
	return "%s:%s" % [String(d.id), "e" if is_enemy else "p"]


## A heraldic shield in the unit's first trait color (enemies: red), with a sable edge. Cached.
static func token_texture(d: UnitData, is_enemy: bool) -> Texture2D:
	var key: String = _token_key(d, is_enemy)
	if _tokens.has(key):
		return _tokens[key]
	var w: int = 120
	var h: int = 150
	var fill: Color = Color(0.71, 0.15, 0.18)
	if not is_enemy:
		var ts: Array[TraitData] = d.traits()
		fill = ts[0].color if not ts.is_empty() else UiTheme.cost_color(d.cost)
	var edge := Color(0.09, 0.08, 0.1)
	var linen := Color(0.94, 0.9, 0.83)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in h:
		for x: int in w:
			var d0: float = _shield_dist(float(x) + 0.5, float(y) + 0.5, float(w), float(h))
			if d0 < 0.0:
				continue
			var c: Color = edge if d0 < 7.0 else (linen if d0 < 11.0 else fill)
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	_tokens[key] = t
	return t


## Distance inside a heater shield outline (negative = outside), in pixels.
static func _shield_dist(x: float, y: float, w: float, h: float) -> float:
	var top: float = y
	var side: float = minf(x, w - x)
	if y < h * 0.55:
		return minf(top, side)
	# The lower part curves in to a point at the bottom centre.
	var t: float = (y - h * 0.55) / (h * 0.45)
	var half: float = (w * 0.5) * sqrt(maxf(0.0, 1.0 - t * t))
	var dx: float = half - absf(x - w * 0.5)
	return minf(dx, h - y + 1.0) if dx > 0.0 else -1.0


func _pose_paper(a: float) -> void:
	var bob: float = sin(_t * 2.2) * 0.02
	var lunge: float = 0.0
	var lift: float = 0.0
	var shake: float = 0.0
	if moving and not dead:
		bob = absf(sin(_t * 11.0)) * 0.08
	if _victory and not dead:
		lift = absf(sin(_t * 5.0)) * 0.22
	match _action:
		"attack":
			lunge = sin(a * PI) * (0.18 if data.is_ranged() else 0.42)
		"cast":
			lift = sin(a * PI) * 0.3
		"die":
			var f: float = minf(1.0, a * 1.6)
			_sprite.modulate.a = 1.0 - f
			lift = -f * 0.4
	if _stunned and not dead:
		shake = sin(_t * 40.0) * 0.04
	_paper.position = Vector3(shake, bob + lift, lunge)
	if _label != null:
		_label.modulate.a = _sprite.modulate.a
	if _flash > 0.0:
		_sprite.modulate = Color(2.2, 2.2, 2.2, _sprite.modulate.a)
	elif not dead:
		var base: Color = Color(1, 1, 1).lerp(tint, 0.35) if enemy and _sprite.texture == load(ENEMY_PAINT) else Color.WHITE
		# Next-wave ghosts (GDD §4): dim grey-blue and see-through, so prep never looks like the fight.
		_sprite.modulate = GHOST if ghost else Color(base.r, base.g, base.b, 1.0)


# ---------------------------------------------------------------- stand-in

func _mat(c: Color, rough: float = 0.75, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.5
	m.metallic_specular = 0.25
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mats.append(m)
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


func _cyl(top: float, bottom: float, h: float, seg: int = 12) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	return m


func _pivot(pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	_body.add_child(p)
	return p


## A simple figure facing +Z: legs, torso, head, arms on pivots, and a prop for its role.
## This model's outfit (enemies always 0).
func outfit() -> int:
	return 0 if enemy else outfits.get(data.id, 0)


func _build_stand_in() -> void:
	var main: Color = data.color
	if outfit() == 1:
		# Stand-in second outfit: the same unit in other colors (hue turned, a bit brighter).
		main = Color.from_hsv(fposmod(main.h + 0.33, 1.0), maxf(0.35, main.s), minf(1.0, main.v + 0.1))
	if enemy:
		main = main.lerp(tint, 0.55).darkened(0.15)
	var cloth: StandardMaterial3D = _mat(main)
	var dark: StandardMaterial3D = _mat(main.darkened(0.45))
	var skin: StandardMaterial3D = _mat(Color(0.93, 0.78, 0.66) if not enemy else Color(0.55, 0.62, 0.5))
	var steel: StandardMaterial3D = _mat(Color(0.75, 0.78, 0.82), 0.35, 0.7)
	var wood: StandardMaterial3D = _mat(Color(0.45, 0.29, 0.15))
	var big: bool = data.threat > 1
	var w: float = 1.25 if big else 1.0
	_body = Node3D.new()
	_body.name = "Body"
	_rig.add_child(_body)
	# Legs on hip pivots
	_leg_l = _pivot(Vector3(-0.12 * w, 0.72, 0))
	_leg_r = _pivot(Vector3(0.12 * w, 0.72, 0))
	for leg: Node3D in [_leg_l, _leg_r]:
		_part(leg, _capsule(0.09 * w, 0.72), dark, Vector3(0, -0.36, 0))
		_part(leg, _box(0.16 * w, 0.1, 0.26), dark, Vector3(0, -0.68, 0.05))
	# Torso
	var robe: bool = data.role == UnitData.Role.MAGE or data.role == UnitData.Role.CLERIC
	if robe:
		_part(_body, _cyl(0.2 * w, 0.36 * w, 0.85), cloth, Vector3(0, 0.62, 0))
	_part(_body, _capsule(0.24 * w, 0.72), cloth, Vector3(0, 1.08, 0))
	_part(_body, _box(0.5 * w, 0.08, 0.3), dark, Vector3(0, 0.8, 0))   # belt
	# Head
	_part(_body, _sphere(0.17), skin, Vector3(0, 1.58, 0.02))
	_head_gear(cloth, dark, steel)
	# Arms on shoulder pivots (rotate x to swing forward)
	_arm_l = _pivot(Vector3(-0.31 * w, 1.33, 0))
	_arm_r = _pivot(Vector3(0.31 * w, 1.33, 0))
	for arm: Node3D in [_arm_l, _arm_r]:
		_part(arm, _capsule(0.075 * w, 0.62), cloth, Vector3(0, -0.28, 0))
		_part(arm, _sphere(0.07 * w), skin, Vector3(0, -0.6, 0))
	_props(steel, wood, cloth)
	top_height = 2.0 * (1.15 if big else 1.0)


func _has_trait(id: StringName) -> bool:
	for t: TraitData in data.traits():
		if t.id == id:
			return true
	return false


func _head_gear(cloth: StandardMaterial3D, dark: StandardMaterial3D, steel: StandardMaterial3D) -> void:
	if enemy:
		# Horned helmet
		_part(_body, _cyl(0.15, 0.19, 0.16), steel, Vector3(0, 1.68, 0))
		_part(_body, _cyl(0.0, 0.05, 0.22, 8), _mat(Color(0.9, 0.85, 0.7)), Vector3(-0.17, 1.78, 0), Vector3(0, 0, 0.7))
		_part(_body, _cyl(0.0, 0.05, 0.22, 8), _mat(Color(0.9, 0.85, 0.7)), Vector3(0.17, 1.78, 0), Vector3(0, 0, -0.7))
		_part(_body, _sphere(0.035), _mat(Color(1, 0.3, 0.2), 0.5, 0.0, 2.0), Vector3(-0.06, 1.6, 0.16))
		_part(_body, _sphere(0.035), _mat(Color(1, 0.3, 0.2), 0.5, 0.0, 2.0), Vector3(0.06, 1.6, 0.16))
	elif data.role == UnitData.Role.KNIGHT:
		_part(_body, _cyl(0.17, 0.19, 0.2), steel, Vector3(0, 1.66, 0))
		_part(_body, _box(0.04, 0.18, 0.3), _mat(Color(0.8, 0.2, 0.2)), Vector3(0, 1.84, -0.02))
		if data.is_romance():
			_part(_body, _sphere(0.12), _mat(Color(0.85, 0.65, 0.3)), Vector3(0, 1.5, -0.14))   # hair tail
	elif data.role == UnitData.Role.MAGE:
		_part(_body, _cyl(0.0, 0.22, 0.42, 10), cloth, Vector3(0, 1.86, 0), Vector3(-0.15, 0, 0))
		_part(_body, _cyl(0.3, 0.3, 0.03, 16), cloth, Vector3(0, 1.68, 0))
	elif data.role == UnitData.Role.ROGUE or data.role == UnitData.Role.ARCHER:
		_part(_body, _sphere(0.2), dark, Vector3(0, 1.62, -0.04))   # hood
	else:
		_part(_body, _sphere(0.175), dark, Vector3(0, 1.64, -0.03))  # hair
	if not enemy and data.role != UnitData.Role.KNIGHT and _has_trait(&"royal_guard"):
		_part(_body, _cyl(0.19, 0.19, 0.05, 16), _mat(Color(0.95, 0.75, 0.25), 0.35, 0.7), Vector3(0, 1.72, 0))


func _props(steel: StandardMaterial3D, wood: StandardMaterial3D, cloth: StandardMaterial3D) -> void:
	match data.role:
		UnitData.Role.ARCHER:
			var bow := Node3D.new()
			bow.position = Vector3(0, -0.6, 0.06)
			_arm_l.add_child(bow)
			var torus := TorusMesh.new()
			torus.inner_radius = 0.42
			torus.outer_radius = 0.46
			torus.rings = 16
			torus.ring_segments = 6
			_part(bow, torus, wood, Vector3(0, 0, -0.25), Vector3(0, 0, PI * 0.5)).scale = Vector3(1, 1, 0.55)
			_part(_body, _cyl(0.07, 0.07, 0.5), _mat(Color(0.5, 0.33, 0.2)), Vector3(0.12, 1.2, -0.24), Vector3(0.3, 0, 0))  # quiver
		UnitData.Role.MAGE, UnitData.Role.CLERIC:
			var staff := Node3D.new()
			staff.position = Vector3(0, -0.6, 0.0)
			_arm_r.add_child(staff)
			_part(staff, _cyl(0.025, 0.03, 1.5), wood, Vector3(0, 0.2, 0))
			var c: Color = Color(0.7, 0.5, 1.0) if data.role == UnitData.Role.MAGE else Color(1.0, 0.88, 0.45)
			_glow = _part(staff, _sphere(0.09), _mat(c, 0.3, 0.0, 2.5), Vector3(0, 0.98, 0))
		UnitData.Role.ROGUE:
			for arm: Node3D in [_arm_l, _arm_r]:
				_part(arm, _box(0.04, 0.05, 0.38), steel, Vector3(0, -0.62, 0.18))
		_:
			# Sword in the right hand; a shield for Knights and Royal Guard.
			var sword := Node3D.new()
			sword.position = Vector3(0, -0.62, 0.0)
			_arm_r.add_child(sword)
			_part(sword, _box(0.06, 0.06, 0.18), _mat(Color(0.6, 0.45, 0.15), 0.4, 0.6), Vector3(0, 0, 0))
			_part(sword, _box(0.05, 0.03, 0.85 if data.threat <= 1 else 1.05), steel, Vector3(0, 0, 0.5))
			if data.role == UnitData.Role.KNIGHT or enemy:
				var sh := _part(_arm_l, _cyl(0.3, 0.3, 0.06, 16), cloth if not enemy else steel, Vector3(-0.06, -0.4, 0.12), Vector3(0, 0, PI * 0.5))
				sh.rotation = Vector3(0, PI * 0.5, PI * 0.5)
				_part(_arm_l, _sphere(0.07), steel, Vector3(-0.1, -0.4, 0.12))


func _build_ring() -> void:
	if painted:
		_build_flat_ring()
		return
	var ring := CylinderMesh.new()
	ring.top_radius = 0.56
	ring.bottom_radius = 0.6
	ring.height = 0.04
	ring.radial_segments = 32
	var c: Color = UiTheme.cost_color(data.cost)
	if enemy:
		c = Color(0.85, 0.2, 0.18) if data.threat <= 1 else Color(1.0, 0.75, 0.2)
	elif partner:
		c = UiTheme.PINK
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.6
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.85
	_ring = MeshInstance3D.new()
	_ring.mesh = ring
	_ring.material_override = m
	_ring.position = Vector3(0, 0.03, 0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## Painted look: a flat ring at the feet (GDD §9a). Yours (partner too): the cost color (1 grey, 2 green,
## 3 blue, 4 purple, 5 orange, same as the shop card) with a linen edge, so you see a unit's cost on the board.
## Enemies: a red ring with spikes and a sable edge. No cost color is red, and the spikes tell the sides apart
## without color too (fix list R2-ART-44).
func _build_flat_ring() -> void:
	var main: Color = Color(0.71, 0.15, 0.18) if enemy else UiTheme.cost_color(data.cost)
	var edge: Color = Color(0.09, 0.08, 0.1) if enemy else UiTheme.PARCH
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 36
	for k: int in n:
		var a0: float = TAU * float(k) / float(n)
		var a1: float = TAU * float(k + 1) / float(n)
		var d0 := Vector3(cos(a0), 0, sin(a0) * 0.8)
		var d1 := Vector3(cos(a1), 0, sin(a1) * 0.8)
		# Band: inner 0.48, main to 0.6, edge to 0.65 (enemy: every other point spikes out to 0.76).
		var out0: float = (0.76 if k % 2 == 0 else 0.62) if enemy else 0.65
		var out1: float = (0.76 if (k + 1) % 2 == 0 else 0.62) if enemy else 0.65
		var bands: Array = [[0.48, 0.6, main], [0.6, 0.0, edge]]
		for band: Array in bands:
			var r_in: float = band[0]
			var c: Color = band[2]
			var ro0: float = band[1] if float(band[1]) > 0.0 else out0
			var ro1: float = band[1] if float(band[1]) > 0.0 else out1
			st.set_color(Color(c.r, c.g, c.b, 0.9))
			for v: Vector3 in [d0 * ro0, d1 * ro1, d1 * r_in, d0 * ro0, d1 * r_in, d0 * r_in]:
				st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	_ring = MeshInstance3D.new()
	_ring.mesh = st.commit()
	_ring.material_override = m
	_ring.position = Vector3(0, 0.02, 0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


# ---------------------------------------------------------------- look

func set_ghost(on: bool) -> void:
	ghost = on
	if _sprite != null:
		_sprite.modulate = GHOST if on else Color.WHITE
	for m: StandardMaterial3D in _mats:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if on else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.albedo_color.a = 0.38 if on else 1.0
	if _ring != null:
		_ring.visible = true


## Turns the model to look along dir (on the ground plane). Models face +Z.
func face(dir: Vector3, instant: bool = false) -> void:
	if Vector2(dir.x, dir.z).length_squared() < 0.0001:
		return
	var goal: float = atan2(dir.x, dir.z)
	if instant:
		_rig.rotation.y = goal
	else:
		_rig.rotation.y = lerp_angle(_rig.rotation.y, goal, 0.35)


func facing() -> float:
	return _rig.rotation.y


## Plays an animation. One-shot animations (attack, cast, hit, die) last `length` seconds.
func play(anim: String, length: float = 0.0) -> void:
	match anim:
		"idle", "walk":
			pass
		"victory":
			_victory = true
		"stunned":
			_stunned = true
		"hit":
			_flash = 0.18
		_:
			_action = anim
			_action_t = 0.0
			_action_len = length if length > 0.0 else {"attack": 0.8, "cast": 1.0, "die": 1.2}.get(anim, 0.6)
			if anim == "die":
				dead = true
	if _anim != null:
		var name: String = anim
		if anim == "stunned" and not _anim.has_animation(name):
			name = "idle"
		if _anim.has_animation(name):
			var len: float = _anim.get_animation(name).length
			_anim.play(name, 0.12)
			if anim in ["attack", "cast", "die"] and length > 0.0 and len > 0.0:
				_anim.speed_scale = len / length
			else:
				_anim.speed_scale = 1.0


func set_stunned(on: bool) -> void:
	_stunned = on


func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash -= delta
	var a: float = 0.0  # 0..1 progress of the one-shot action
	if _action != "":
		_action_t += delta
		a = clampf(_action_t / maxf(0.01, _action_len), 0.0, 1.0)
		if a >= 1.0 and _action != "die":
			_action = ""
	if _anim != null and real_model:
		if _action == "" and not dead and _anim.current_animation in ["attack", "cast", "hit", ""]:
			var base: String = "walk" if moving else ("victory" if _victory and _anim.has_animation("victory") else "idle")
			if _anim.has_animation(base):
				_anim.play(base, 0.15)
				_anim.speed_scale = 1.0
		_procedural_extra(a)
		_apply_flash()
		return
	if _paper != null:
		_pose_paper(a)
		return
	if _body == null:
		return
	_pose_stand_in(a)


## Real models without a needed animation still get the lunge, fall and flash.
func _procedural_extra(a: float) -> void:
	if _anim.has_animation(_action):
		return
	match _action:
		"attack":
			_rig.position.z = sin(a * PI) * 0.25
		"die":
			_rig.rotation.x = -minf(1.0, a * 1.6) * PI * 0.5
			_rig.position.y = -maxf(0.0, a - 0.6) * 1.2


func _pose_stand_in(a: float) -> void:
	var bob: float = sin(_t * 2.2) * 0.015
	var swing: float = 0.0
	var arm_r: float = sin(_t * 1.7) * 0.05
	var arm_l: float = -sin(_t * 1.7) * 0.05
	var lean: float = 0.0
	var lunge: float = 0.0
	var lift: float = 0.0
	if moving and not dead:
		swing = sin(_t * 11.0) * 0.55
		bob = absf(sin(_t * 11.0)) * 0.05
		arm_r = -swing * 0.6
		arm_l = swing * 0.6
		lean = 0.12
	if _victory and not dead:
		lift = absf(sin(_t * 5.0)) * 0.18
		arm_r = -2.6
		arm_l = -0.4 + sin(_t * 5.0) * 0.2
	match _action:
		"attack":
			if data.is_ranged() and data.role == UnitData.Role.ARCHER:
				arm_l = -1.55
				arm_r = -1.55 + sin(a * PI) * 0.5
			elif data.is_ranged():
				arm_r = -0.3 - sin(a * PI) * 1.5
				lift = sin(a * PI) * 0.05
			else:
				# Wind up to 40%, strike at 50%, recover.
				arm_r = lerpf(-2.4, 0.5, smoothstep(0.3, 0.5, a)) if a > 0.15 else lerpf(0.0, -2.4, a / 0.15)
				lunge = sin(clampf((a - 0.25) / 0.5, 0.0, 1.0) * PI) * 0.3
				lean = lunge * 0.6
		"cast":
			arm_r = -2.8 * sin(a * PI)
			arm_l = -2.8 * sin(a * PI)
			lift = sin(a * PI) * 0.25
		"die":
			var f: float = minf(1.0, a * 1.8)
			_rig.rotation.x = -f * PI * 0.5
			_rig.position.y = -maxf(0.0, a - 0.65) * 1.0
			arm_r = -1.0 * f
			arm_l = -1.0 * f
	if _stunned and not dead:
		lean = -0.15 + sin(_t * 6.0) * 0.08
	_body.position = Vector3(0, bob + lift, lunge)
	if _action != "die":
		_body.rotation.x = lean
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_r.rotation.x = arm_r
	_arm_l.rotation.x = arm_l
	if _glow != null and not _flashing:
		var g: float = 2.5 + (6.0 * sin(a * PI) if _action == "cast" else 0.0)
		(_glow.material_override as StandardMaterial3D).emission_energy_multiplier = g
	_apply_flash()


## White flash when hit; puts each material's own glow back after.
func _apply_flash() -> void:
	var fl: bool = _flash > 0.0
	if fl == _flashing:
		return
	_flashing = fl
	for i: int in _mats.size():
		var m: StandardMaterial3D = _mats[i]
		if fl:
			_saved_emit.append([m.emission_enabled, m.emission, m.emission_energy_multiplier])
			m.emission_enabled = true
			m.emission = Color(1, 1, 1)
			m.emission_energy_multiplier = 0.9
		elif i < _saved_emit.size():
			m.emission_enabled = _saved_emit[i][0]
			m.emission = _saved_emit[i][1]
			m.emission_energy_multiplier = _saved_emit[i][2]
	if not fl:
		_saved_emit.clear()
