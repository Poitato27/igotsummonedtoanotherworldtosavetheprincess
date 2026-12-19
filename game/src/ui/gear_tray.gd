## The gear tray in night prep (GDD section 5, "Castle gear"): a small oak board with every piece of castle
## gear you own. Pieces no one wears are bright; a piece a unit wears is pale, with the unit's name in
## its tooltip. Drag a token onto a unit to put it on (or onto another unit to move it); drop a worn piece
## back on the tray to take it off. A click or the pad's confirm chooses a token, and the next unit you
## pick gets it (GearTray only says what was chosen; the night screen does the rest).
class_name GearTray
extends Control

## A token was clicked or confirmed: entry i of the list from set_items().
signal token_chosen(i: int)
## A token was dragged and let go at a screen point.
signal token_dropped(i: int, at: Vector2)

const R: float = 17.0
const STEP: float = 40.0
const PER_ROW: int = 5
const HEAD: float = 26.0

var items: Array[Dictionary] = []
## The entry chosen for a pick (lit), or -1.
var chosen: int = -1:
	set(v):
		chosen = v
		for t: _Token in _tokens:
			t.queue_redraw()
var _tokens: Array[_Token] = []
var _caption: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_caption = Period.shadowed(Period.label("Castle gear", Period.CAPTION, Period.CREAM, Period.BOLD_FONT))
	_caption.position = Vector2(12, 2)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)


## items: CastleGear.owned(run).
func set_items(p_items: Array[Dictionary]) -> void:
	items = p_items
	while _tokens.size() > items.size():
		var t: _Token = _tokens.pop_back()
		remove_child(t)
		t.queue_free()
	while _tokens.size() < items.size():
		var t := _Token.new()
		t.tray = self
		t.index = _tokens.size()
		add_child(t)
		_tokens.append(t)
	for i: int in items.size():
		var t: _Token = _tokens[i]
		var e: Dictionary = items[i]
		t.gear = e["gear"]
		t.worn = e["unit"] != null
		var who: String = ""
		if t.worn:
			who = " %s wears it." % (e["unit"] as OwnedUnit).data.short_name
		t.tooltip_text = "%s: %s%s" % [t.gear.display_name, t.gear.text, who]
		t.position = Vector2(8 + (i % PER_ROW) * STEP, HEAD + int(i / PER_ROW) * STEP)
		t.size = Vector2(STEP, STEP)
		t.queue_redraw()
	# Controller: left and right go through the pieces in order, up and down between the two rows.
	for i: int in _tokens.size():
		var t: _Token = _tokens[i]
		t.focus_neighbor_left = t.get_path_to(_tokens[maxi(0, i - 1)])
		t.focus_neighbor_right = t.get_path_to(_tokens[mini(_tokens.size() - 1, i + 1)])
		if i + PER_ROW < _tokens.size():
			t.focus_neighbor_bottom = t.get_path_to(_tokens[i + PER_ROW])
		if i >= PER_ROW:
			t.focus_neighbor_top = t.get_path_to(_tokens[i - PER_ROW])
	var rows: int = maxi(1, ceili(items.size() / float(PER_ROW)))
	custom_minimum_size = Vector2(16 + PER_ROW * STEP, HEAD + rows * STEP + 6)
	visible = not items.is_empty()
	queue_redraw()


func token(i: int) -> Control:
	return _tokens[i] if i >= 0 and i < _tokens.size() else null


func first_token() -> Control:
	return token(0)


## A token in the top row (up from there goes on to the board).
func is_top_row(c: Control) -> bool:
	var i: int = _tokens.find(c)
	return i >= 0 and i < PER_ROW


func _draw() -> void:
	var pts := Period.round_rect(Rect2(Vector2.ZERO, size), 14.0)
	Period.shadow(self, pts, Vector2(0, 6), 10.0, 0.6)
	Period.fill(self, pts, Period.Mat.WOOD, 1.0, Color(0.62, 0.48, 0.38))
	Period.inner_shade(self, pts, Color(0, 0, 0, 0.85), 12.0)
	Period.outline(self, pts, Period.OAK_DARK, 2.5)


## One gear token: click or confirm chooses it, a mouse drag carries it.
class _Token extends PeriodButton:
	const DRAG_START: float = 8.0
	var tray: GearTray
	var index: int = 0
	var gear: GearData
	var worn: bool = false
	var _down_at: Vector2 = Vector2.ZERO
	var _down: bool = false
	var _float: GearBadge

	func _ready() -> void:
		pressed.connect(func() -> void:
			if _float == null:
				tray.token_chosen.emit(index))

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_down = true
				_down_at = mb.global_position
			else:
				_down = false
				if _float != null:
					var at: Vector2 = _float.global_position + _float.size * 0.5
					_float.queue_free()
					_float = null
					accept_event()
					tray.token_dropped.emit(index, at)
					set_pressed_no_signal(false)
			return
		var mm := e as InputEventMouseMotion
		if mm != null and _down:
			if _float == null and mm.global_position.distance_to(_down_at) > DRAG_START and not disabled:
				_float = GearBadge.make(gear, GearTray.R * 1.2)
				_float.lit = true
				_float.top_level = true
				_float.z_index = 200
				_float.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(_float)
			if _float != null:
				_float.size = _float.get_combined_minimum_size()
				_float.global_position = mm.global_position - _float.size * 0.5

	func _draw() -> void:
		if gear == null:
			return
		var c: Vector2 = size * 0.5
		GearBadge.paint(self, gear, c, GearTray.R, worn and _float == null, lit() or tray.chosen == index)
		if worn:
			# a small blue pin: this piece is on a unit
			draw_circle(c + Vector2(GearTray.R * 0.75, -GearTray.R * 0.75), 5.0, Period.OAK_DARK)
			draw_circle(c + Vector2(GearTray.R * 0.75, -GearTray.R * 0.75), 3.6, Period.BLUE.lightened(0.2))
