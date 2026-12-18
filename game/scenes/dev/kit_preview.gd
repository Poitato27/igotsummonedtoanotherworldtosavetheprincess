## Dev: every kit piece on one screen, for screenshots.
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Period.cover(load("res://art/ui/plates/home.jpg"), 0.3))
	var p := PeriodPanel.new()
	p.title = "Greywall"
	p.position = Vector2(60, 80)
	p.size = Vector2(420, 360)
	add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	for t: String in ["Continue", "New run", "Settings", "Quit"]:
		var b := PaperItem.new()
		b.text = t
		v.add_child(b)
	var a := PeriodPanel.new()
	a.shape = PeriodPanel.Shape.ARCH
	a.title = "Start a run"
	a.position = Vector2(540, 80)
	a.size = Vector2(560, 380)
	add_child(a)
	var h := HBoxContainer.new()
	a.add_child(h)
	var ib := IronButton.new()
	ib.text = "Reroll"
	ib.price = 2
	h.add_child(ib)
	var ib2 := IronButton.new()
	ib2.text = "Back"
	h.add_child(ib2)
	var seal := WaxSeal.new()
	seal.text = "Start\nnight"
	h.add_child(seal)
	var seal2 := WaxSeal.new()
	seal2.text = "Turn to\nthe castle"
	seal2.blue = true
	h.add_child(seal2)
	var coin := Coin.new()
	coin.value = "23"
	coin.position = Vector2(60, 760)
	add_child(coin)
	var content: ContentSet = load("res://data/content.tres")
	var x: float = 200
	for t: TraitData in content.traits:
		var b := TraitBadge.make(t)
		b.position = Vector2(x, 780)
		add_child(b)
		x += 50
	var sheet := UnitSheet.new()
	sheet.config = content.config
	sheet.position = Vector2(1240, 90)
	sheet.size = Vector2(330, 700)
	add_child(sheet)
	sheet.show_unit(content.unit_by_id(&"maren"))
	var r := Ribbon.new()
	r.text = "Fight 2 of 5"
	r.position = Vector2(600, 560)
	r.size = Vector2(400, 60)
	add_child(r)
	ib.grab_focus()

