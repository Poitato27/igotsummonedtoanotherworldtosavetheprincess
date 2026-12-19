## "Who gets it?" (GDD section 5, "Gear"): in the right panel, with the board in view, after you beat a
## carrier elite (or the next prep after a buy-back). The piece, its rule and where it came from; pick a
## unit on the board or the bench (the ones it suits have a gold ring), or put it in the chest. With the
## chest full, the second choice is "Melt it down: +3 gold". The night screen does the rest.
class_name GearWho
extends PeriodPanel

signal to_chest
signal melt

var gear: GearData
var night_taken: int = 0
var chest_full: bool = false
## Your advisor's first-time line ("" = none).
var advisor_line: String = ""

var _body: VBoxContainer
var _preview: Label
var _second: IronButton


func _init() -> void:
	shape = Shape.CARD
	pad = Vector4(22, 22, 22, 20)
	custom_minimum_size = Vector2(320, 520)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	super._ready()
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)
	build()


## (Re)builds the panel for the current piece.
func build() -> void:
	if _body == null:
		return
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var rib := Ribbon.new()
	rib.text = "Who gets it?"
	rib.font_size = 28
	rib.width = 270.0
	rib.custom_minimum_size = Vector2(0, 60)
	_body.add_child(rib)
	if gear == null:
		return
	var badge := GearBadge.make(gear, 40.0)
	badge.lit = true
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(badge)
	var nm := Period.title_label(gear.display_name, Period.LARGE, Period.INK)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(nm)
	_body.add_child(_wrap(Period.label(gear.text, Period.SMALL, Period.INK)))
	_body.add_child(_wrap(Period.label(CastleGear.origin_line(gear, night_taken), Period.SMALL, Period.INK2, Period.ITALIC_FONT)))
	_body.add_child(HSeparator.new())
	_body.add_child(_wrap(Period.label("Pick one of your units on the board or the bench. Each unit wears one piece. The gold rings show who it suits best.", Period.SMALL, Period.INK, Period.BOLD_FONT)))
	_preview = _wrap(Period.label("", Period.SMALL, Period.GOLD_DARK, Period.XBOLD_FONT))
	_preview.name = "Preview"
	_body.add_child(_preview)
	if advisor_line != "":
		_body.add_child(_wrap(Period.label(advisor_line, Period.SMALL, Period.BLUE, Period.ITALIC_FONT)))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(gap)
	_second = IronButton.new()
	_second.name = "Second"
	_second.text = ("Melt it down: +%d gold" % CastleGear.MELT_GOLD) if chest_full else "Put it in the chest"
	_second.custom_minimum_size = Vector2(250, 50)
	_second.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_second.pressed.connect(func() -> void:
		if chest_full:
			melt.emit()
		else:
			to_chest.emit())
	_body.add_child(_second)
	if chest_full:
		_body.add_child(_wrap(Period.label("Your chest is full.", Period.CAPTION, Period.INK2, Period.ITALIC_FONT)))


## The line about the unit under the cursor: what changes if she takes it ("" clears it).
func show_preview(text: String) -> void:
	if _preview != null:
		_preview.text = text


func second_button() -> IronButton:
	return _second


static func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 270
	return l
