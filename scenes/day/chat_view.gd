## Shows one bond chat (GDD §7): the unit's words (stage note in italics), 2 replies (both fine), her
## answer, and for a heart its scene (GDD §7): the scene text in pages, full screen with her talk puppet. Controller first: up/down pick a reply, A confirms or turns the page, B skips.
## Mouse: click a reply, click to go on. Emits `finished(chat_key)` when closed (also when skipped);
## `last_pick` is the reply picked (-1 if skipped before a reply).
## Used by the day screen (dawn chats, step chats after a Hang Out) and the Gallery.
class_name ChatView
extends Control

signal finished(chat_key: String)

## Full-screen talk scene (GDD §9a, fix list R2-TALK-50): a talk background over the whole screen, her
## talk puppet (or her painting until her layers exist) knee-up on the right 45%, the text box on the left
## (x 60-700) growing upward. Nothing of the day screen shows behind it.
var _chat: Dictionary = {}
var _pick: int = 0
var last_pick: int = -1
## 0 = choose a reply, 1 = her answer (and the scene line), 2.. = scene pages.
var _step: int = 0
var _pages: PackedStringArray = PackedStringArray()
var _layer: CanvasLayer
var _root: Control
var _back: TalkBackdrop
var _page: Control
var _art: TextureRect
var _puppet: HeroinePuppet
var _heart_line: String = ""
var _px: int = 16
var _name: Label
var _panel: PanelContainer
var _head: Label
var _body: RichTextLabel
var _opts: VBoxContainer
var _hint: Label

const PAGE := Vector2(1280, 800)
const TEXT_X: float = 60.0
const TEXT_W: float = 640.0
const FIG_X: float = 704.0       # her area: the right 45% of the page


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Own layer: the chat covers the whole window, not only the day screen's 1280 x 800 page.
	_layer = CanvasLayer.new()
	_layer.layer = 20
	_layer.visible = false
	add_child(_layer)
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.make(Settings.current())
	_layer.add_child(_root)
	_back = TalkBackdrop.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_back)
	_page = Control.new()
	_page.size = PAGE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.position = Vector2(FIG_X + 20.0, 20.0)
	_art.size = Vector2(PAGE.x - FIG_X - 40.0, PAGE.y - 20.0)
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_page.add_child(_art)
	_puppet = HeroinePuppet.new()
	_puppet.visible = false
	_page.add_child(_puppet)
	_panel = PanelContainer.new()
	_page.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_panel.add_child(col)
	_head = Label.new()
	_head.theme_type_variation = "Small"
	_head.add_theme_color_override("font_color", UiTheme.MUTED)
	col.add_child(_head)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.custom_minimum_size = Vector2(TEXT_W - 48.0, 0)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_color_override("default_color", UiTheme.PARCH)
	col.add_child(_body)
	_opts = VBoxContainer.new()
	_opts.add_theme_constant_override("separation", 8)
	col.add_child(_opts)
	_hint = Label.new()
	_hint.theme_type_variation = "Small"
	_hint.add_theme_color_override("font_color", UiTheme.MUTED)
	col.add_child(_hint)
	_name = Label.new()
	_name.theme_type_variation = "Heading"
	_name.add_theme_color_override("font_color", UiTheme.PARCH)
	_page.add_child(_name)
	visible = false


func _process(_delta: float) -> void:
	if not visible:
		return
	_place()


## Fills the window with the background and centres the 1280 x 800 page (16:10, 16:9, 4k).
func _place() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_root.position = Vector2.ZERO
	_root.size = vp
	_back.position = Vector2.ZERO
	_back.size = vp
	_page.position = Vector2(floorf(maxf(0.0, vp.x - PAGE.x) * 0.5), floorf(maxf(0.0, vp.y - PAGE.y) * 0.5))


func show_chat(chat_key: String, content: ContentSet, px: int = 16, mem: Dictionary = {}) -> bool:
	_chat = ChatBook.view(chat_key, content, mem)
	if _chat.is_empty():
		return false
	var adult: String = ""
	if ContentPack.adult_on(Settings.current()):
		adult = ContentPack.scene_text("scene_" + chat_key.trim_prefix("chat_"))
		if adult == "":
			adult = ContentPack.scene_text(chat_key)
	_pages = ChatBook.scene_pages(chat_key, mem, adult)
	var u: UnitData = _chat["unit"]
	_show_her(u)
	var house: Color = UiTheme.house(u.id) if u != null else UiTheme.BLUE
	var told: String = (str(_chat.get("note", "")) + " " + (_pages[0] if not _pages.is_empty() else "")).to_lower()
	_back.setup(TalkBackdrop.place_for(str(_chat.get("title", ""))), house, told.contains("night") or told.contains("torch"))
	_panel.add_theme_stylebox_override("panel", HeraldryStyle.sheet(Color(0.07, 0.06, 0.09, 0.94), false, 24.0, house))
	var name_box := HeraldryStyle.pennant(house.darkened(0.15), false, 12.0)
	_name.add_theme_stylebox_override("normal", name_box)
	_name.text = u.display_name if u != null else ""
	# Heart reached: her voiced heart line opens the heart chat (GDD §7; subtitles always on).
	_heart_line = ""
	var hk: String = str(_chat.get("title", ""))
	if u != null and hk.begins_with("Heart ") and Settings.current().shows_line("heart"):
		var v: Dictionary = PartnerLines.voiced(u.id, "heart_%s" % hk.trim_prefix("Heart "))
		if not v.is_empty():
			_heart_line = str(v["text"])
			Audio.voice(str(v["speaker"]), str(v["key"]))
	_px = px
	_pick = 0
	last_pick = -1
	_step = 0
	visible = true
	_layer.visible = true
	_place()
	_redraw()
	return true


## Her talk puppet when her layers exist (art/puppets/<id>/), else a knee-up crop of her painting.
func _show_her(u: UnitData) -> void:
	_puppet.visible = false
	_art.visible = false
	if u == null:
		return
	if HeroinePuppet.has_puppet(u.id):
		if _puppet.folder != HeroinePuppet.DIR + String(u.id):
			_puppet.load_folder(HeroinePuppet.DIR + String(u.id))
		_puppet.reduced_motion = Settings.current().reduced_motion
		# Knee-up: fit her canvas to the page height, face well over 130 px (GDD §9a), on the right 45%.
		var k: float = (PAGE.y + 60.0) / maxf(_puppet.canvas_size.y, 1.0)
		_puppet.scale = Vector2(k, k)
		_puppet.position = Vector2(FIG_X + (PAGE.x - FIG_X - _puppet.canvas_size.x * k) * 0.5, 14.0)
		_puppet.visible = true
		return
	var path: String = "res://art/units2d/%s.png" % u.id
	if not ResourceLoader.exists(path):
		return
	var full: Texture2D = load(path)
	var crop := AtlasTexture.new()
	crop.atlas = full
	crop.region = Rect2(0, 0, full.get_width(), floorf(full.get_height() * 0.62))   # crown to knee
	_art.texture = crop
	_art.visible = true


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(InputActions.CANCEL):
		_close()
	elif _step == 0 and (event.is_action_pressed(InputActions.CURSOR_UP) or event.is_action_pressed(InputActions.CURSOR_DOWN)):
		_pick = 1 - _pick
		_redraw()
	elif event.is_action_pressed(InputActions.CONFIRM):
		_next()
	elif _step >= 1 and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_next()
	else:
		return
	get_viewport().set_input_as_handled()


func _next() -> void:
	if _step == 0:
		last_pick = _pick
	if _step < 1 + _pages.size():
		_step += 1
		_redraw()
	else:
		_close()


func _close() -> void:
	visible = false
	_layer.visible = false
	_puppet.talk_fake = false
	finished.emit(str(_chat.get("key", "")))


func _redraw() -> void:
	for n: Node in _opts.get_children():
		_opts.remove_child(n)
		n.queue_free()
	var u: UnitData = _chat["unit"]
	_head.text = str(_chat["title"])
	if _step >= 2:
		_draw_page(_step - 2)
		_fit()
		_fit.call_deferred()
		return
	var lines := PackedStringArray()
	if _heart_line != "" and _step == 0 and not str(_chat["text"]).contains(_heart_line):
		lines.append("[center]“%s”[/center]" % _heart_line)
	if str(_chat["note"]) != "":
		lines.append("[i][color=#c9b8a8]%s[/color][/i]" % _chat["note"])
	lines.append(str(_chat["text"]))
	if _step == 0:
		_body.text = "\n\n".join(lines)
		for k: int in 2:
			var b := Button.new()
			b.text = ("▶ " if k == _pick else "   ") + str(_chat["replies"][k])
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(TEXT_W - 48.0, 42)
			b.add_theme_font_size_override("font_size", _px)
			if k == _pick:
				UiTheme.mark_focus(b)
			b.pressed.connect(func() -> void: _pick = k; _next())
			_opts.add_child(b)
		_hint.text = KeyBindings.fill("▲ ▼ pick a reply (both are fine)  ·  {A} choose  ·  {B} skip", KeyBindings.pad_in_use)
	else:
		lines.append("[b]You:[/b] %s" % _chat["replies"][_pick])
		lines.append("%s: %s" % [u.first_name() if u != null else "", _chat["answers"][_pick]])
		var scene: String = str(_chat["scene"])
		if _pages.is_empty() and scene != "":
			lines.append("[i][color=#c9b8a8]%s[/color][/i]" % scene)
		_body.text = "\n\n".join(lines)
		_hint.text = KeyBindings.fill("{A} / click: to the scene  ·  {B} skip" if not _pages.is_empty() else "{A} / click: go on  ·  It stays in the Gallery", KeyBindings.pad_in_use)
	_fit()
	_fit.call_deferred()


## One page of her heart scene: stage notes in italics, the rest as plain text.
func _draw_page(i: int) -> void:
	for n: Node in _opts.get_children():
		_opts.remove_child(n)
		n.queue_free()
	var out := PackedStringArray()
	for para: String in _pages[i].split("\n\n", false):
		if para.begins_with("[") and para.ends_with("]"):
			out.append("[i][color=#c9b8a8]%s[/color][/i]" % para.substr(1, para.length() - 2))
		else:
			out.append(para.replace("[", "[lb]"))
	_body.text = "\n\n".join(out)
	var last: bool = i == _pages.size() - 1
	_hint.text = KeyBindings.fill("Page %d of %d  ·  {A} / click: %s  ·  {B} skip" % [i + 1, _pages.size(), "close" if last else "next page"], KeyBindings.pad_in_use)


## The text box sits on the left (x 60-700), bottom at y 760, growing upward; her name pennant on top.
func _fit() -> void:
	_panel.size = Vector2.ZERO
	_panel.reset_size()
	var sz: Vector2 = _panel.get_combined_minimum_size()
	sz.x = maxf(sz.x, TEXT_W)
	_panel.size = sz
	_panel.position = Vector2(TEXT_X, maxf(70.0, 760.0 - sz.y))
	_name.reset_size()
	_name.position = Vector2(TEXT_X - 6.0, _panel.position.y - _name.get_combined_minimum_size().y - 6.0)
