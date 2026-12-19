## The gear chest in night prep (GDD section 5, "Gear"): a small oak chest with iron bands, hung on the
## wall at the bench's left end, with 3 slots for spare pieces. A click or the pad's A on a piece picks
## it up (the next unit you pick puts it on); a mouse drag carries it onto a unit, or onto the shop to
## melt it down. GearChest only says what happened; the night screen does the rest.
class_name GearChest
extends Control

## A piece was clicked or confirmed: chest slot i.
signal token_chosen(i: int)
## A piece was dragged and let go at a screen point.
signal token_dropped(i: int, at: Vector2)
## The empty chest was clicked (a held piece goes back into it).
signal chest_pressed

const R: float = 19.0
const STEP: float = 50.0
const PAD: Vector2 = Vector2(14, 34)

## The chest's pieces: CastleGear.owned() entries with "chest" >= 0.
var items: Array[Dictionary] = []
## The slot whose piece is held (lit), or -1.
var chosen: int = -1:
	set(v):
		chosen = v
		for t: _Token in _tokens:
			t.queue_redraw()
var _tokens: Array[_Token] = []
var _caption: Label


func _init() -> void:
	custom_minimum_size = Vector2(PAD.x * 2.0 + STEP * CastleGear.CHEST_SLOTS, PAD.y + STEP + 12.0)
	size = custom_minimum_size


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_caption = Period.label("Gear chest", Period.CAPTION, Period.CREAM, Period.BOLD_FONT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position = Vector2(0, 4)
	_caption.size = Vector2(custom_minimum_size.x, 24)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	for i: int in CastleGear.CHEST_SLOTS:
		var t := _Token.new()
		t.chest = self
		t.index = i
		t.position = Vector2(PAD.x + i * STEP, PAD.y)
		t.size = Vector2(STEP, STEP)
		add_child(t)
		_tokens.append(t)
	for i: int in _tokens.size():
		var t: _Token = _tokens[i]
		t.focus_neighbor_left = t.get_path_to(_tokens[maxi(0, i - 1)])
		t.focus_neighbor_right = t.get_path_to(_tokens[mini(_tokens.size() - 1, i + 1)])


## items: the chest's entries of CastleGear.owned(run).
func set_items(p_items: Array[Dictionary]) -> void:
	items = p_items
	for i: int in _tokens.size():
		var t: _Token = _tokens[i]
		t.gear = items[i]["gear"] if i < items.size() else null
		t.focus_mode = Control.FOCUS_ALL if t.gear != null else Control.FOCUS_NONE
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if t.gear != null else Control.CURSOR_ARROW
		t.queue_redraw()
	queue_redraw()


func token(i: int) -> Control:
	return _tokens[i] if i >= 0 and i < _tokens.size() else null


## The first slot with a piece (the pad's stop), or null.
func first_token() -> Control:
	for t: _Token in _tokens:
		if t.gear != null:
			return t
	return null


func has_token(c: Control) -> bool:
	return c is _Token and _tokens.has(c)


func index_of(c: Control) -> int:
	return _tokens.find(c) if c is _Token else -1


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		chest_pressed.emit()
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var body := Rect2(Vector2(0, 22), Vector2(size.x, size.y - 22))
	var lid := Period.rounded_poly(Rect2(Vector2(4, 0), Vector2(size.x - 8, 30)), Vector2(16, 14), Vector2(16, 14), Vector2.ZERO, Vector2.ZERO, 8)
	var box := Period.round_rect(body, 8.0)
	Period.shadow(self, Period.round_rect(r, 10.0), Vector2(0, 8), 12.0, 0.6)
	Period.fill(self, box, Period.Mat.WOOD, 1.0, Color(0.6, 0.44, 0.32))
	Period.inner_shade(self, box, Color(0, 0, 0, 0.8), 14.0)
	Period.fill(self, lid, Period.Mat.WOOD, 1.0, Color(0.7, 0.52, 0.38))
	Period.outline(self, lid, Period.OAK_DARK, 2.5)
	Period.outline(self, box, Period.OAK_DARK, 2.5)
	# iron bands and corner plates
	for x: float in [10.0, size.x - 16.0]:
		draw_rect(Rect2(x, 2, 6, size.y - 4), Color(Period.IRON, 0.95))
		draw_rect(Rect2(x, 2, 6, size.y - 4), Color(0, 0, 0, 0.5), false, 1.0)
	draw_rect(Rect2(size.x * 0.5 - 9, 18, 18, 14), Period.GOLD_DARK)
	draw_rect(Rect2(size.x * 0.5 - 9, 18, 18, 14), Color(0, 0, 0, 0.6), false, 1.5)
	# the slots: dark wells the pieces sit in
	for i: int in CastleGear.CHEST_SLOTS:
		var c := Vector2(PAD.x + i * STEP + STEP * 0.5, PAD.y + STEP * 0.5)
		draw_circle(c, R + 3.0, Color(0, 0, 0, 0.55))
		draw_circle(c, R + 1.0, Color("2a1a0e"))


## One slot: click or confirm chooses its piece, a mouse drag carries it.
class _Token extends PeriodButton:
	const DRAG_START: float = 8.0
	var chest: GearChest
	var index: int = 0
	var gear: GearData
	var _down_at: Vector2 = Vector2.ZERO
	var _down: bool = false
	var _float: GearBadge

	func _ready() -> void:
		pressed.connect(func() -> void:
			if _float == null:
				if gear != null:
					chest.token_chosen.emit(index)
				else:
					chest.chest_pressed.emit())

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
					chest.token_dropped.emit(index, at)
					set_pressed_no_signal(false)
			return
		var mm := e as InputEventMouseMotion
		if mm != null and _down and gear != null:
			if _float == null and mm.global_position.distance_to(_down_at) > DRAG_START and not disabled:
				_float = GearBadge.make(gear, GearChest.R * 1.2)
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
		GearBadge.paint(self, gear, c, GearChest.R, _float != null, lit() or chest.chosen == index)
		if has_focus():
			draw_arc(c, GearChest.R + 6.0, 0.0, TAU, 32, Period.GOLD, 3.0, true)
