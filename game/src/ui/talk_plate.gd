## A heroine's talk plate (art/units/<id>/plate.png, art/units/README.md "Talk plates"): the waist-up
## picture used on the day screen, in Hang Out, in heart scenes and on the Start a run card, plus the same
## picture with another face (plate_smile.png, ...). Also where her round portrait is cut from it, and the
## simple rule that picks a face for a line of a scene.
class_name TalkPlate
extends RefCounted

## The faces a plate comes in besides the plain one.
const FACES: Array[StringName] = [&"smile", &"laugh", &"shy", &"sad", &"angry", &"surprised"]
## Where her face is on the plate (848 x 1232): the square a round portrait shows. A heroine missing here
## gets the middle of the top part of the picture.
const FACE_CROPS := {
	&"isolde": Rect2(230, 90, 420, 420),
	&"maren": Rect2(217, 130, 420, 420),
	&"greta": Rect2(215, 110, 420, 420),
	&"elodie": Rect2(222, 110, 420, 420),
	&"sera": Rect2(325, 160, 420, 420),
	&"wren": Rect2(305, 220, 420, 420),
	&"kes": Rect2(232, 205, 420, 420),
	&"astrid": Rect2(197, 190, 420, 420),
}

## Words in a line that show how she feels, first match wins (checked in this order). Kept short and
## plain on purpose: a line that matches none keeps her plain face.
const FACE_WORDS := [
	[&"laugh", ["laugh", "giggle"]],
	[&"shy", ["blush", "flushes", "goes red", "turns red", "looks away"]],
	[&"angry", ["snaps", "glares", "scowls", "furious"]],
	[&"sad", ["in tears", "tears in", "crying", "cries", "sadly", "voice breaks"]],
	[&"surprised", ["surprised", "startled", "gasps", "blinks"]],
	[&"smile", ["smile", "grin"]],
]


static func path(id: StringName, face: StringName = &"") -> String:
	if face == &"":
		return "res://art/units/%s/plate.png" % id
	return "res://art/units/%s/plate_%s.png" % [id, face]


## True when she has a plain plate.
static func has_plate(id: StringName) -> bool:
	return ResourceLoader.exists(path(id))


## Her plate with this face; the plain plate when that face is missing; null when she has no plate.
static func texture(id: StringName, face: StringName = &"") -> Texture2D:
	if face != &"" and ResourceLoader.exists(path(id, face)):
		return load(path(id, face))
	if has_plate(id):
		return load(path(id))
	return null


## The square of the plate that holds her face (for round portraits).
static func face_crop(id: StringName, tex_size: Vector2) -> Rect2:
	if FACE_CROPS.has(id):
		return FACE_CROPS[id]
	var side: float = tex_size.x * 0.5
	return Rect2((tex_size.x - side) * 0.5, tex_size.y * 0.08, side, side)


## The face for a line of a scene: the beat's own "face" when the writer gave one, else a few plain words
## in the line ("laughs", "blushes", "sighs"...), else &"" (her plain face).
static func face_for_line(line: String, given: String = "") -> StringName:
	if given != "" and FACES.has(StringName(given)):
		return StringName(given)
	var low: String = line.to_lower()
	for pair: Array in FACE_WORDS:
		for w: String in pair[1]:
			if low.contains(w):
				return pair[0]
	return &""


## The advisor's face on the wall at dawn, from the dawn's mood (day.gd dawn_mood()).
static func face_for_dawn(mood: String) -> StringName:
	match mood:
		"clean":
			return &"smile"
		"heavy_loss":
			return &"sad"
		"breached":
			return &"surprised"
	return &""
