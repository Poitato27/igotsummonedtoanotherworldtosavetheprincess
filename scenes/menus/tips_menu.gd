## The Tips page in the pause menu (GDD §5, §10): every one-line tip, so a tip you closed too fast
## can be read again. Buttons show with their controller names, as the player mapped them. Up/down picks a tip, its text shows below. B goes back.
class_name TipsMenu
extends MenuList


func _ready() -> void:
	title = "TIPS"
	footer = "▲ ▼ pick · {B} back"
	for r: Dictionary in WritingTable.rows("tips.csv"):
		var id: String = String(r.get("id", ""))
		if id == "":
			continue
		add_button(id.capitalize(), func() -> void: pass, KeyBindings.fill(String(r.get("text", "")), true))
	add_button("Back", func() -> void: visible = false; closed.emit())
	super._ready()
