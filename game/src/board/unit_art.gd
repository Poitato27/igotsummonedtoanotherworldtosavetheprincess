## Unit frames for the board. Two kinds of folders in art/units/<id>/:
## - Painted sets with frames.json (see art/units/README.md): front_/back_<pose>.png, feet pixel,
##   figure height and an anim map (idle, attack in order, hurt).
## - Stand-ins (tools/build/stand_in_units.py): idle/strike/cast/hurt.png on a 320x320 canvas,
##   feet at STAND_IN_FOOT, figure STAND_IN_FIG_H tall.
## Enemies use their own set when it is in: the art id RunContent.body() gives each enemy body
## (raider, raider_archer, ambusher, brute_thrower, caster ...), else the body's own id (wild
## animals, bosses), else the raider.
class_name UnitArt
extends RefCounted

const STAND_IN_FOOT := Vector2(160, 296)
const STAND_IN_FIG_H: float = 200.0
const ENEMY_ID: StringName = &"raider"

static var _cache: Dictionary[StringName, UnitFrames] = {}


## One unit's frames.
class UnitFrames extends RefCounted:
	## facing (&"front" / &"back") -> pose -> Texture2D
	var tex: Dictionary = {}
	## facing -> pose -> feet pixel (Vector2)
	var foot: Dictionary = {}
	## facing -> pose -> normal map (Texture2D), painted sets only
	var nrm: Dictionary = {}
	## facing -> pose -> weapon / spell hand pixel (Vector2), painted sets only
	var hand: Dictionary = {}
	## What the unit holds, read from its attack pose names: &"bow", &"crossbow", &"staff",
	## &"melee", or &"" (stand-ins: go by role).
	var weapon: StringName = &""
	var fig_h: float = STAND_IN_FIG_H
	var idle: StringName = &"idle"
	var attack: Array[StringName] = [&"strike"]
	var cast: Array[StringName] = [&"cast"]
	var hurt: StringName = &"hurt"

	func has_facing(f: StringName) -> bool:
		return tex.has(f)

	func get_tex(facing: StringName, pose: StringName) -> Texture2D:
		var fs: Dictionary = tex.get(facing, tex.values()[0])
		return fs.get(pose, fs.get(idle))

	func get_foot(facing: StringName, pose: StringName) -> Vector2:
		var fs: Dictionary = foot.get(facing, foot.values()[0])
		return fs.get(pose, fs.get(idle, STAND_IN_FOOT))

	## The normal map of a frame, or null.
	func get_normal(facing: StringName, pose: StringName) -> Texture2D:
		if nrm.is_empty():
			return null
		var fs: Dictionary = nrm.get(facing, nrm.values()[0])
		return fs.get(pose, fs.get(idle))

	## The hand pixel of a frame, or (-1, -1) when the set has none.
	func get_hand(facing: StringName, pose: StringName) -> Vector2:
		if hand.is_empty():
			return Vector2(-1, -1)
		var fs: Dictionary = hand.get(facing, hand.values()[0])
		return fs.get(pose, fs.get(idle, Vector2(-1, -1)))


static func frames_for(data: UnitData, enemy: bool) -> UnitFrames:
	var id: StringName = art_id(data, enemy)
	if _cache.has(id):
		return _cache[id]
	var f: UnitFrames = _load_json(id)
	if f == null:
		f = _load_stand_in(id)
	if f == null:
		f = frames_for(null, true) if enemy or id == &"isolde" else _isolde()
	_cache[id] = f
	return f


static func _has_own_frames(id: StringName) -> bool:
	return id != &"" and FileAccess.file_exists("res://art/units/%s/frames.json" % id)


## The art folder a unit draws from. Your units: their own id. Enemies: their body's art id when
## that set is painted, else their own id when it is (wild animals, bosses), else the raider.
static func art_id(data: UnitData, enemy: bool) -> StringName:
	if data == null:
		return ENEMY_ID
	if not enemy and not data.is_enemy:
		return data.id
	if data.is_enemy:
		if _has_own_frames(data.art_id):
			return data.art_id
		if _has_own_frames(data.id):
			return data.id
	return ENEMY_ID


## The id a unit's attack look is keyed by: the body's art id when it has one (even before its set
## is painted), else its own id.
static func look_id(data: UnitData) -> StringName:
	if data == null:
		return &""
	return data.art_id if data.art_id != &"" else data.id


static func _isolde() -> UnitFrames:
	var d := UnitData.new()
	d.id = &"isolde"
	return frames_for(d, false)


static func _load_json(id: StringName) -> UnitFrames:
	var dir: String = "res://art/units/%s/" % id
	if not FileAccess.file_exists(dir + "frames.json"):
		return null
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "frames.json"))
	if typeof(j) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = j
	var f := UnitFrames.new()
	f.fig_h = float(d.get("fig_h", STAND_IN_FIG_H))
	var facings: Dictionary = d.get("facings", {})
	for facing: String in facings:
		var poses: Dictionary = facings[facing]
		var tex_d: Dictionary = {}
		var foot_d: Dictionary = {}
		var nrm_d: Dictionary = {}
		var hand_d: Dictionary = {}
		for pose: String in poses:
			var p: Dictionary = poses[pose]
			var path: String = dir + String(p.get("img", ""))
			if not ResourceLoader.exists(path):
				continue
			tex_d[StringName(pose)] = load(path)
			var ft: Array = p.get("foot", [256, 431])
			foot_d[StringName(pose)] = Vector2(float(ft[0]), float(ft[1]))
			var npath: String = dir + String(p.get("normal", ""))
			if p.has("normal") and ResourceLoader.exists(npath):
				nrm_d[StringName(pose)] = load(npath)
			if p.get("hand") is Array and (p["hand"] as Array).size() == 2:
				var hd: Array = p["hand"]
				hand_d[StringName(pose)] = Vector2(float(hd[0]), float(hd[1]))
		if not tex_d.is_empty():
			f.tex[StringName(facing)] = tex_d
			f.foot[StringName(facing)] = foot_d
			if not nrm_d.is_empty():
				f.nrm[StringName(facing)] = nrm_d
			if not hand_d.is_empty():
				f.hand[StringName(facing)] = hand_d
	if f.tex.is_empty():
		return null
	var anim: Dictionary = d.get("anim", {})
	f.idle = StringName(str(anim.get("idle", "idle")))
	f.hurt = StringName(str(anim.get("hurt", "hurt")))
	var atk: Variant = anim.get("attack", ["strike"])
	f.attack.clear()
	if atk is Array:
		for a: Variant in atk:
			f.attack.append(StringName(str(a)))
	else:
		f.attack.append(StringName(str(atk)))
	f.weapon = weapon_from_poses(f.attack)
	var cst: Variant = anim.get("cast", atk)
	f.cast.clear()
	if cst is Array:
		for a: Variant in cst:
			f.cast.append(StringName(str(a)))
	else:
		f.cast.append(StringName(str(cst)))
	return f


## What a unit holds, from its attack pose names (art/units/README.md: sword windup/swing/strike,
## spell charge/mid/release, bow raise/draw/release, crossbow raise/aim/shoot).
static func weapon_from_poses(poses: Array[StringName]) -> StringName:
	if poses.has(&"shoot") or poses.has(&"aim"):
		return &"crossbow"
	if poses.has(&"draw"):
		return &"bow"
	if poses.has(&"charge"):
		return &"staff"
	if poses.has(&"swing"):
		return &"melee"
	return &""


static func _load_stand_in(id: StringName) -> UnitFrames:
	var dir: String = "res://art/units/%s/" % id
	if not ResourceLoader.exists(dir + "idle.png"):
		return null
	var f := UnitFrames.new()
	var tex_d: Dictionary = {}
	var foot_d: Dictionary = {}
	for pose: StringName in [&"idle", &"strike", &"cast", &"hurt"]:
		var path: String = dir + String(pose) + ".png"
		if ResourceLoader.exists(path):
			tex_d[pose] = load(path)
			foot_d[pose] = STAND_IN_FOOT
	f.tex[&"back"] = tex_d
	f.foot[&"back"] = foot_d
	return f


## The one team color for all your units (GDD section 9: blue for yours, red for enemies).
const TEAM_RING := Color(0.27, 0.58, 1.0)
const ENEMY_RING := Color(0.86, 0.16, 0.13)


## Ring color: one team blue for every unit on your side (never red, whatever her traits), red for enemies.
static func ring_color(_data: UnitData, enemy: bool) -> Color:
	return ENEMY_RING if enemy else TEAM_RING
