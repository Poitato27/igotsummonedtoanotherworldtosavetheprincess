## The fight result on the night screen (GDD section 5, "Fight result"): a slim oak-and-parchment band
## over the shop shelf, so the board with the units still standing stays in view. Win or loss, the gold,
## the castle damage, the why line, the bond line, "See how it went" and the Next button.
##
## With auto_seconds > 0 it goes on by itself (a win after 2 s, a loss after 3.5 s), unless the mouse is
## over it or the player moves focus off the Next button; then it waits for a press.
class_name FightResultBand
extends Control

signal next_pressed
signal tally_pressed

## Over the shelf: right of the gold, reroll and lock, to the right edge (under the unit sheet / tally).
const LEFT: float = 342.0
const RIGHT: float = 18.0
const HEIGHT: float = 150.0


## Set these before adding it to the tree.
var title: String = "Victory"
var won: bool = true
var sub: String = ""
var why: String = ""
var gold: int = 0
var castle_damage: int = 0
var bond: Dictionary = {}
var next_text: String = "Next\nfight"
## Seconds until it goes on by itself; 0 = wait for a press.
var auto_seconds: float = 0.0

var next_button: WaxSeal
var tally_button: IronButton
var panel: PeriodPanel
var _left: float = 0.0
var _held: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = LEFT
	offset_right = -RIGHT
	offset_top = -HEIGHT - 6.0
	offset_bottom = -6.0
	_left = auto_seconds
	panel = PeriodPanel.new()
	panel.radius = 26.0
	panel.pad = Vector4(24, 8, 24, 8)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_bottom = -10.0   # room for the countdown line under it
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	panel.add_child(row)
	# Left: the title ribbon, then the lines.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(left)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 30)
	left.add_child(head)
	var rib := Ribbon.new()
	rib.text = title
	rib.font_size = Period.HEADING
	rib.blue = won
	rib.name = "Title"
	head.add_child(rib)
	var s := Period.label(sub, Period.SMALL, Period.INK2, Period.BOLD_FONT)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.name = "Sub"
	head.add_child(s)
	# The lines sit in from the left, clear of the ribbon's tails.
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 46)
	left.add_child(inset)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	inset.add_child(lines)
	if why != "":
		var w := Period.label(why, Period.BODY, Period.INK, Period.ITALIC_FONT)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.custom_minimum_size = Vector2(420, 0)
		w.name = "Why"
		lines.add_child(w)
	var bond_line: Control = BondLine.make(bond)
	if bond_line != null:
		bond_line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for n: Node in bond_line.find_children("*", "Label", true, false):
			(n as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		for n: Node in bond_line.find_children("*", "HBoxContainer", true, false):
			(n as HBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
		lines.add_child(bond_line)
	# Middle: gold and castle damage.
	var discs := HBoxContainer.new()
	discs.add_theme_constant_override("separation", 14)
	discs.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(discs)
	var g := VBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	var coin := Coin.new()
	coin.radius = 28.0
	coin.value = "+%d" % gold
	g.add_child(coin)
	var gl := Period.label("gold", Period.CAPTION, Period.INK, Period.XBOLD_FONT)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.add_child(gl)
	discs.add_child(g)
	if castle_damage > 0:
		var cd := RoundChip.new()
		cd.glyph = "−%d" % castle_damage
		cd.caption = "castle"
		cd.dark_caption = true
		cd.radius = 28.0
		cd.chip_color = Period.RED
		cd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cd.tooltip_text = "The castle lost %d health." % castle_damage
		discs.add_child(cd)
	# Right: the buttons.
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(buttons)
	tally_button = IronButton.new()
	tally_button.text = "See how it went"
	tally_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tally_button.pressed.connect(func() -> void: tally_pressed.emit())
	buttons.add_child(tally_button)
	next_button = WaxSeal.new()
	next_button.radius = 46.0
	next_button.font_size = 21
	next_button.text = next_text
	next_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_button.pressed.connect(func() -> void: next_pressed.emit())
	buttons.add_child(next_button)
	_fit_height.call_deferred()


## Grows upward when the lines need more room (a new heart line), never down off the screen.
func _fit_height() -> void:
	var h: float = maxf(HEIGHT, panel.get_combined_minimum_size().y + 10.0)
	offset_top = -h - 6.0


## Seconds left before it goes on by itself (0 when it waits for a press).
func time_left() -> float:
	return 0.0 if _held else maxf(0.0, _left)


## Stops the countdown: it waits for a press from now on.
func hold() -> void:
	_held = true
	queue_redraw()


func is_waiting() -> bool:
	return auto_seconds <= 0.0 or _held


func _process(delta: float) -> void:
	if is_waiting() or not is_visible_in_tree():
		return
	var f: Control = get_viewport().gui_get_focus_owner()
	if panel.get_global_rect().has_point(get_global_mouse_position()) or (f != null and f != next_button):
		hold()
		return
	_left -= delta
	queue_redraw()
	if _left <= 0.0:
		_held = true
		next_pressed.emit()


func _draw() -> void:
	if is_waiting() or auto_seconds <= 0.0:
		return
	# A thin gold line along the bottom edge that runs out before it goes on.
	var t: float = clampf(_left / auto_seconds, 0.0, 1.0)
	var y: float = size.y - 4.0
	var x0: float = 40.0
	var x1: float = size.x - 40.0
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(0, 0, 0, 0.35), 4.0)
	draw_line(Vector2(x0, y), Vector2(x0 + (x1 - x0) * t, y), Period.GOLD, 3.0)
