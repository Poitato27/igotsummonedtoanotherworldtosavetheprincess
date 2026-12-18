## Stand-in unit frames (art/units/<id>/<pose>.png, made by tools/build/stand_in_units.py).
## Every frame is a 320x320 canvas with the feet at FOOT. Enemies all use the raider for now.
class_name UnitArt
extends RefCounted

const FOOT := Vector2(160, 296)
const POSES: Array[StringName] = [&"idle", &"strike", &"cast", &"hurt"]
const ENEMY_ID: StringName = &"raider"

static var _cache: Dictionary[StringName, Dictionary] = {}


## Frames for a unit: {pose: Texture2D}. Falls back to idle, then to Isolde.
static func frames_for(data: UnitData, enemy: bool) -> Dictionary:
	var id: StringName = ENEMY_ID
	if not enemy and data != null and not data.is_enemy:
		id = data.id
	if _cache.has(id):
		return _cache[id]
	var out: Dictionary = {}
	for pose: StringName in POSES:
		var path: String = "res://art/units/%s/%s.png" % [id, pose]
		if ResourceLoader.exists(path):
			out[pose] = load(path)
	if out.is_empty():
		out = frames_for(null, true) if enemy else _isolde()
	for pose: StringName in POSES:
		if not out.has(pose):
			out[pose] = out[&"idle"]
	_cache[id] = out
	return out


static func _isolde() -> Dictionary:
	var d := UnitData.new()
	d.id = &"isolde"
	return frames_for(d, false)


## Ring color: the unit's first trait on your side, red for enemies.
static func ring_color(data: UnitData, enemy: bool) -> Color:
	if enemy or data == null or data.traits.is_empty():
		return Color(0.86, 0.16, 0.13)
	return data.traits[0].color
