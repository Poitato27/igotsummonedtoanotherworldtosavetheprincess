## The game's look for every screen: fonts, colors, panels, buttons and icons, built in code so the
## UI scale and text size settings (GDD §10) can rebuild it at any time.
## Heraldry (docs/look/ui-style.md, picked by Jorn 17 Dec): banners, shields, pennants and wax seals in flat
## heraldic colors; square corners, hard sable shadows, no glass, no glow. Titles Grenze Gotisch, body
## Alegreya Sans, small tags Alegreya Sans SC (all OFL, in art/fonts/). Gold means money and focus only.
class_name UiTheme
extends RefCounted

const INK: Color = Color("17141b")          # sable
const PANEL: Color = Color(0.09, 0.08, 0.106, 0.97)
const PANEL_LIGHT: Color = Color("26222b")
const GOLD: Color = Color("e3b53c")         # money and focus only
const GOLD_DIM: Color = Color("4a4350")     # sable keyline on panels (name kept for old callers)
const PARCH: Color = Color("efe7d4")        # linen
const MUTED: Color = Color("b9b0a0")
const GOOD: Color = Color("6fc08a")         # heal / win text on sable (green field is GREEN)
const BAD: Color = Color("e0656b")          # danger text on sable (red field is RED)
const PINK: Color = Color("c9577a")         # rose: bonds and hearts only
const FOCUS: Color = Color("e3b53c")        # gold stitch
const RED: Color = Color("b5262f")
const BLUE: Color = Color("2c5aa8")
const GREEN: Color = Color("2d7a4c")
const PURPLE: Color = Color("6d3f8a")
## Shop tiers (card field color): grey, green, blue, purple, ermine (linen).
const COST: Array[Color] = [Color("a9aeb6"), Color("2d7a4c"), Color("2c5aa8"), Color("6d3f8a"), Color("efe7d4")]

const ICON_DIR: String = "res://art/ui/drawn/icons/"
const HERALDRY_DIR: String = "res://art/ui/heraldry/"

static var _fonts: Dictionary[String, Font] = {}
static var _icons: Dictionary[String, Texture2D] = {}


static func cost_color(cost: int) -> Color:
	return COST[clampi(cost, 1, 5) - 1]


static func font(kind: String = "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path: String = {"body": "res://art/fonts/AlegreyaSans-Medium.ttf", "bold": "res://art/fonts/AlegreyaSans-Bold.ttf",
		"number": "res://art/fonts/AlegreyaSans-ExtraBold.ttf", "tag": "res://art/fonts/AlegreyaSansSC-Bold.ttf",
		"title": "res://art/fonts/GrenzeGotisch.ttf"}.get(kind, "res://art/fonts/AlegreyaSans-Medium.ttf")
	var f: Font = load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font
	if kind == "title" and f is FontFile:
		var v := FontVariation.new()
		v.base_font = f
		v.variation_opentype = {"wght": 800}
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
	return trait_badge(trait_id, 1)


## Trait badge shield (art/ui/heraldry, built by tools/look/make_heraldry.py): tier 1-3 = 1-3 charges.
static func trait_badge(trait_id: StringName, tier: int) -> Texture2D:
	var key: String = "flame" if trait_id == &"order_of_the_flame" else String(trait_id)
	var path: String = HERALDRY_DIR + "trait_%s_%d.svg" % [key, clampi(tier, 1, 3)]
	if not _icons.has(path):
		_icons[path] = load(path) as Texture2D if ResourceLoader.exists(path) else icon("trait_" + String(trait_id))
	return _icons[path]


## A heroine's coat of arms (art/ui/heraldry/arms_<unit id>.svg), or null for other units.
static func arms(unit_id: StringName) -> Texture2D:
	var path: String = HERALDRY_DIR + "arms_%s.svg" % String(unit_id)
	if not _icons.has(path):
		_icons[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _icons[path]


## A heroine's house color (her arms' field, GDD §9a): her banner, her light in talk scenes.
const HOUSE: Dictionary = {
	&"knight_commander": Color("2c5aa8"), &"court_mage": Color("7b2d4f"), &"merc_captain": Color("c4682b"),
	&"royal_physician": Color("3e78a8"), &"flame_spellblade": Color("6d3f8a"), &"gate_warden": Color("1f2e5a"),
	&"wildfire_scout": Color("2d7a4c"), &"winter_duchess": Color("3e78a8"),
}


static func house(unit_id: StringName) -> Color:
	return HOUSE.get(unit_id, Color("5e6470"))


## Heraldry panel: square corners and a hard sable shadow (radius is ignored: no rounded boxes).
static func panel_box(fill: Color = PANEL, border: Color = GOLD_DIM, width: int = 2, radius: int = 0, pad: int = 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(0)
	b.set_content_margin_all(pad)
	b.shadow_color = Color(0.03, 0.02, 0.04, 0.85)
	b.shadow_size = 1
	b.shadow_offset = Vector2(4, 4)
	b.anti_aliasing = false
	return b


## The HUD is laid out on a 1280 x 800 page. On wider screens (16:9) the page sits in the middle, so the
## castle shield, ribbon and tray are centred instead of pinned left (fix list R2-HUD-35).
static func center_ui(ui: Control) -> void:
	if ui == null or not ui.is_inside_tree():
		return
	var vp: Vector2 = ui.get_viewport().get_visible_rect().size
	ui.position = Vector2(floorf(maxf(0.0, vp.x - 1280.0) * 0.5), floorf(maxf(0.0, vp.y - 800.0) * 0.5))


## The one focus look (GDD §9a): the 3 px gold stitch line around the thing, never a gold fill or gold text.
static func focus_box(fill: Color = PARCH, pad: int = 8) -> StyleBox:
	return HeraldryStyle.sheet(fill, true, float(pad))


## Marks a pennant button as the focused choice: linen with the gold stitch, sable text.
static func mark_focus(b: Button) -> void:
	var f: StyleBox = HeraldryStyle.pennant(PARCH, true)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, f)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, INK)


## A linen sheet (text panels, pennant buttons): linen field with a sable keyline.
static func linen_box(pad: int = 10) -> StyleBoxFlat:
	return panel_box(PARCH, INK, 2, 0, pad)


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
	# Pennants: linen with sable text and a notched right end; focus = 3 px gold stitch (HeraldryStyle).
	var normal: StyleBox = HeraldryStyle.pennant(PARCH)
	var hover: StyleBox = HeraldryStyle.pennant(PARCH, true)
	var pressed: StyleBox = HeraldryStyle.pennant(Color("d8cdb4"), true)
	var disabled: StyleBox = HeraldryStyle.pennant(Color("8c8578"))
	var focus := StyleBoxEmpty.new()
	for kind: String in ["Button"]:
		t.set_stylebox("normal", kind, normal)
		t.set_stylebox("hover", kind, hover)
		t.set_stylebox("pressed", kind, pressed)
		t.set_stylebox("disabled", kind, disabled)
		t.set_stylebox("focus", kind, focus)
		t.set_color("font_color", kind, INK)
		t.set_color("font_hover_color", kind, INK)
		t.set_color("font_pressed_color", kind, INK)
		t.set_color("font_focus_color", kind, INK)
		t.set_color("font_disabled_color", kind, Color("3a353f"))
		t.set_color("icon_normal_color", kind, INK)
		t.set_color("icon_hover_color", kind, INK)
		t.set_color("icon_pressed_color", kind, INK)
		t.set_color("icon_focus_color", kind, INK)
		t.set_font("font", kind, font("bold"))
		t.set_font_size("font_size", kind, body)
		t.set_constant("h_separation", kind, 6)
	# Heading label variation
	t.add_type("Heading")
	t.set_type_variation("Heading", "Label")
	t.set_font("font", "Heading", font("title"))
	t.set_font_size("font_size", "Heading", roundi(float(body) * 1.75))
	t.set_color("font_color", "Heading", PARCH)
	t.set_color("font_outline_color", "Heading", INK)
	t.set_constant("outline_size", "Heading", 6)
	# Small muted label
	t.add_type("Small")
	t.set_type_variation("Small", "Label")
	t.set_font_size("font_size", "Small", maxi(16, roundi(float(body) * 0.9)))
	t.set_color("font_color", "Small", MUTED)
	# Progress bars (castle health)
	var bar_bg := panel_box(Color(0.08, 0.06, 0.05, 0.95), GOLD_DIM, 2, 5, 0)
	bar_bg.shadow_size = 0
	var bar_fill := panel_box(RED, Color(0, 0, 0, 0), 0, 0, 0)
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
