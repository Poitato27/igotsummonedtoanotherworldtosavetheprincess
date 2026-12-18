## The bond line on the fight result banner: "+1 bond: Isolde, Kes", a glowing heart line for every
## heroine who just reached a new heart, and the short chat of any other unit who just reached a bond step
## (GDD section 8: other units have no Hang Out; their 2 chats play here, from unit_chats.json).
class_name BondLine
extends RefCounted

## How long a result with a unit's chat stays up before it goes on by itself.
const CHAT_SECONDS: float = 9.0


## True when one of these gains plays a unit's chat.
static func has_chat(gains: Dictionary) -> bool:
	for id: Variant in gains:
		if int((gains[id] as Dictionary).get("chat", 0)) > 0:
			return true
	return false


## `gains` is what Bond.fight_won returned (unit id -> {"gained", "hearts"}). Null when no heroine gained.
static func make(gains: Dictionary) -> Control:
	if gains.is_empty():
		return null
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var names: Array[String] = []
	var hearts: Array[String] = []
	var chats: Array[String] = []
	for id: Variant in gains:
		if not Bond.is_heroine(StringName(str(id))):
			var step: int = int((gains[id] as Dictionary).get("chat", 0))
			if step > 0:
				chats.append_array(_chat_lines(StringName(str(id)), step))
			continue
		var d: UnitData = Game.content.unit_by_id(id)
		var n: String = d.short_name if d != null else String(id)
		names.append(n)
		if int((gains[id] as Dictionary).get("hearts", 0)) > 0:
			hearts.append(n)
	if names.is_empty() and chats.is_empty():
		v.free()
		return null
	if names.is_empty():
		_add_chats(v, chats)
		return v
	var l := Period.label("+%d bond: %s" % [Bond.FIGHT_WIN, ", ".join(names)], Period.SMALL, Period.INK2, Period.BOLD_FONT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(460, 0)
	v.add_child(l)
	for n: String in hearts:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 4)
		var icon := HeartIcon.new()
		icon.heart_size = 20.0
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(icon)
		var hl := Period.label("%s has a new heart ready. Hang Out with her in the day to see it." % n, Period.SMALL, Color("b0304e"), Period.BOLD_FONT)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size = Vector2(420, 0)
		h.add_child(hl)
		v.add_child(h)
	_add_chats(v, chats)
	return v


static func _chat_lines(id: StringName, step: int) -> Array[String]:
	var out: Array[String] = []
	for l: Dictionary in StoryText.unit_chat(id, step):
		out.append(String(l["line"]))
	return out


static func _add_chats(v: VBoxContainer, chats: Array[String]) -> void:
	for t: String in chats:
		var cl := Period.label(t, Period.SMALL, Period.INK2)
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.custom_minimum_size = Vector2(460, 0)
		v.add_child(cl)
