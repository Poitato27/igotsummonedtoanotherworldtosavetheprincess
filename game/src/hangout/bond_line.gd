## The bond line on the fight result banner: "+1 bond: Isolde, Kes, Tobin", and a glowing heart line
## for every heroine who just reached a new heart. Only heroines are named: other units' bond leads
## to nothing you can see, so it isn't shown (a Hang Out is only offered with the heroines).
class_name BondLine
extends RefCounted


## `gains` is what Bond.fight_won returned (unit id -> {"gained", "hearts"}). Null when no heroine gained.
static func make(gains: Dictionary) -> Control:
	if gains.is_empty():
		return null
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var names: Array[String] = []
	var hearts: Array[String] = []
	for id: Variant in gains:
		if not Bond.is_heroine(StringName(str(id))):
			continue
		var d: UnitData = Game.content.unit_by_id(id)
		var n: String = d.short_name if d != null else String(id)
		names.append(n)
		if int((gains[id] as Dictionary).get("hearts", 0)) > 0:
			hearts.append(n)
	if names.is_empty():
		v.free()
		return null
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
	return v
