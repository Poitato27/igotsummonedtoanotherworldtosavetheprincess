## The game's look for every screen: fonts, colors, panels, buttons and icons, built in code so the
## UI scale and text size settings (GDD §10) can rebuild it at any time.
## Headings use Cinzel, body text Alegreya Sans (both OFL, in art/fonts/).
class_name UiTheme
extends RefCounted

const INK: Color = Color(0.07, 0.055, 0.05)
const PANEL: Color = Color(0.11, 0.09, 0.08, 0.93)
const PANEL_LIGHT: Color = Color(0.19, 0.15, 0.12, 0.96)
const GOLD: Color = Color(0.95, 0.76, 0.31)
const GOLD_DIM: Color = Color(0.62, 0.47, 0.2)
const PARCH: Color = Color(0.95, 0.91, 0.8)
const MUTED: Color = Color(0.72, 0.68, 0.6)
const GOOD: Color = Color(0.5, 0.86, 0.48)
const BAD: Color = Color(1.0, 0.45, 0.38)
const PINK: Color = Color(1.0, 0.44, 0.6)
const FOCUS: Color = Color(1.0, 0.93, 0.45)
## Cost colors (GDD §9): grey, green, blue, purple, gold.
const COST: Array[Color] = [Color(0.62, 0.62, 0.62), Color(0.36, 0.78, 0.38), Color(0.3, 0.6, 1.0), Color(0.72, 0.36, 0.92), Color(1.0, 0.78, 0.22)]

const ICON_DIR: String = "res://art/ui/drawn/icons/"

static var _fonts: Dictionary[String, Font] = {}
static var _icons: Dictionary[String, Texture2D] = {}


static func cost_color(cost: int) -> Color:
	return COST[clampi(cost, 1, 5) - 1]


static func font(kind: String = "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path: String = {"body": "res://art/fonts/AlegreyaSans-Regular.ttf", "bold": "res://art/fonts/AlegreyaSans-Bold.ttf",
		"title": "res://art/fonts/Cinzel.ttf"}.get(kind, "res://art/fonts/AlegreyaSans-Regular.ttf")
	var f: Font = load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font
	if kind == "title" and f is FontFile:
		var v := FontVariation.new()
		v.base_font = f
		v.variation_opentype = {"wght": 700}
		f = v
	_fonts[kind] = f
	return f


## An icon from art/ui/drawn/icons (null when it is missing, so callers can skip it).
static func icon(name: String) -> Texture2D:
	if _icons.has(name):
		return _icons[name]
	var path: String = ICON_DIR + name + ".svg"
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_icons[name] = t
	return t


## The icon scaled to px (for buttons, which show icons at their own size).
static func icon_sized(name: String, px: int) -> Texture2D:
	var key: String = "%s@%d" % [name, px]
	if _icons.has(key):
		return _icons[key]
	var t: Texture2D = icon(name)
	var out: Texture2D = null
	if t != null:
		var img: Image = t.get_image()
		if img != null and not img.is_empty():
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.resize(px, px, Image.INTERPOLATE_LANCZOS)
			out = ImageTexture.create_from_image(img)
	_icons[key] = out
	return out


static func trait_icon(trait_id: StringName) -> Texture2D:
	return icon("trait_" + String(trait_id))


static func panel_box(fill: Color = PANEL, border: Color = GOLD_DIM, width: int = 2, radius: int = 8, pad: int = 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	b.shadow_color = Color(0, 0, 0, 0.45)
	b.shadow_size = 6
	b.shadow_offset = Vector2(0, 3)
	b.anti_aliasing = true
	return b


## The theme for HUD and menus at the given settings.
static func make(settings: Settings) -> Theme:
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = settings.text_px(16) if settings != null else 16
	var body: int = t.default_font_size
	# Labels
	t.set_color("font_color", "Label", PARCH)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 0)
	t.set_color("default_color", "RichTextLabel", PARCH)
	t.set_font("normal_font", "RichTextLabel", font("body"))
	t.set_font("bold_font", "RichTextLabel", font("bold"))
	t.set_font_size("normal_font_size", "RichTextLabel", body)
	t.set_font_size("bold_font_size", "RichTextLabel", body)
	# Panels
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())
	# Buttons
	var normal := panel_box(Color(0.24, 0.18, 0.12, 0.98), GOLD_DIM, 2, 6, 8)
	var hover := panel_box(Color(0.33, 0.25, 0.15, 1.0), GOLD, 2, 6, 8)
	var pressed := panel_box(Color(0.16, 0.12, 0.08, 1.0), GOLD, 2, 6, 8)
	var disabled := panel_box(Color(0.16, 0.14, 0.13, 0.9), Color(0.3, 0.28, 0.25), 2, 6, 8)
	var focus := panel_box(Color(0, 0, 0, 0), FOCUS, 3, 6, 8)
	focus.shadow_size = 0
	for kind: String in ["Button"]:
		t.set_stylebox("normal", kind, normal)
		t.set_stylebox("hover", kind, hover)
		t.set_stylebox("pressed", kind, pressed)
		t.set_stylebox("disabled", kind, disabled)
		t.set_stylebox("focus", kind, focus)
		t.set_color("font_color", kind, PARCH)
		t.set_color("font_hover_color", kind, FOCUS)
		t.set_color("font_pressed_color", kind, GOLD)
		t.set_color("font_disabled_color", kind, Color(0.5, 0.47, 0.42))
		t.set_font("font", kind, font("bold"))
		t.set_font_size("font_size", kind, body)
		t.set_constant("h_separation", kind, 6)
	# Heading label variation
	t.add_type("Heading")
	t.set_type_variation("Heading", "Label")
	t.set_font("font", "Heading", font("title"))
	t.set_font_size("font_size", "Heading", roundi(float(body) * 1.5))
	t.set_color("font_color", "Heading", GOLD)
	t.set_color("font_outline_color", "Heading", INK)
	t.set_constant("outline_size", "Heading", 6)
	# Small muted label
	t.add_type("Small")
	t.set_type_variation("Small", "Label")
	t.set_font_size("font_size", "Small", maxi(13, roundi(float(body) * 0.85)))
	t.set_color("font_color", "Small", MUTED)
	# Progress bars (castle health)
	var bar_bg := panel_box(Color(0.08, 0.06, 0.05, 0.95), GOLD_DIM, 2, 5, 0)
	bar_bg.shadow_size = 0
	var bar_fill := panel_box(Color(0.78, 0.22, 0.2), Color(0, 0, 0, 0), 0, 4, 0)
	bar_fill.shadow_size = 0
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_color("font_color", "ProgressBar", PARCH)
	t.set_font("font", "ProgressBar", font("bold"))
	return t


## A label with a font kind, size and color in one call.
static func label(text: String, size: int, color: Color = PARCH, kind: String = "body") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A small icon rect of the given size (an empty spacer when the icon is missing).
static func icon_rect(name: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
