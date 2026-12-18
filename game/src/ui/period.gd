## The period look: oak, parchment, iron, cloth and wax. Colors, fonts, material tiles, the shared
## Theme, and drawing helpers that fill any shape with a tiled material (so frames stay crisp at any size).
class_name Period
extends RefCounted

enum Mat { PARCH, WOOD, METAL, CLOTH_RED, CLOTH_BLUE, DARK }

## Ink on parchment. INK and INK2 are for words (INK2 is about 6:1 on the parchment). INK3 is only
## about 3:1, so it is for rules, dashes and other decoration, never for words.
const INK := Color("2a1c10")
const INK2 := Color("5a4630")
const INK3 := Color("8a7458")
const GOLD := Color("e8b54a")
const GOLD_DARK := Color("7a5410")
const OAK := Color("3a2416")
const OAK_DARK := Color("1a0f07")
const IRON := Color("2b2a2c")
const RED := Color("8e2a22")
const RED_TEXT := Color("9a2a20")
const BLUE := Color("2d4f9a")
const CREAM := Color("f6e7c2")
const CREAM2 := Color("e8d8b4")
const GREEN := Color("4f8a3a")
const HEAL := Color("5aa04a")

## Text sizes, in code units. The game is laid out at 1600x900 and scaled down to fit, so on the Steam
## Deck (1280x800) one unit is 0.8 px: 20 here is 16 px there. Use these instead of loose numbers.
## Nothing a player needs to read is below SMALL; CAPTION is only for short labels under a number
## (HEALTH, ATTACK) and footnotes.
const CAPTION := 18
const SMALL := 20
const BODY := 22
const LARGE := 24
const HEADING := 26
const TITLE := 30
## The "Text size" setting (Settings.text_scale()): 1.0 normal, more for large. Every label made with
## Period.label() / title_label() and the theme's default sizes go through size(); widgets that pass a
## size to draw_string should use Period.size(Period.BODY) and so on too.
static var text_scale: float = 1.0


## A size from the table above (or any font size), scaled by the Text size setting.
static func size(n: int) -> int:
	return roundi(n * text_scale)


## Sets the text scale and drops the cached theme so the next theme() call uses it. Screens built after
## this pick it up.
static func set_text_scale(x: float) -> void:
	if is_equal_approx(x, text_scale):
		return
	text_scale = x
	_theme = null

const TITLE_FONT: FontFile = preload("res://art/ui/fonts/IMFeENsc28P.ttf")
const BODY_FONT: FontFile = preload("res://art/ui/fonts/AlegreyaSans-Regular.ttf")
const BOLD_FONT: FontFile = preload("res://art/ui/fonts/AlegreyaSans-Bold.ttf")
const XBOLD_FONT: FontFile = preload("res://art/ui/fonts/AlegreyaSans-ExtraBold.ttf")
const ITALIC_FONT: FontFile = preload("res://art/ui/fonts/AlegreyaSans-Italic.ttf")

const TEX_PARCH: Texture2D = preload("res://art/ui/tex/parch.png")
const TEX_WOOD: Texture2D = preload("res://art/ui/tex/wood.png")
const TEX_METAL: Texture2D = preload("res://art/ui/tex/metal.png")
const TEX_CLOTH: Texture2D = preload("res://art/ui/tex/cloth.png")

static var _theme: Theme


static func mat_texture(m: Mat) -> Texture2D:
	match m:
		Mat.PARCH:
			return TEX_PARCH
		Mat.WOOD, Mat.DARK:
			return TEX_WOOD
		Mat.METAL:
			return TEX_METAL
	return TEX_CLOTH


## Top and bottom tint for a material (the texture is multiplied by a vertical gradient).
static func mat_colors(m: Mat) -> PackedColorArray:
	match m:
		Mat.PARCH:
			return PackedColorArray([Color("f1e4c2"), Color("d9c597")])
		Mat.WOOD:
			return PackedColorArray([Color("d9a77a"), Color("8a5a3a")])
		Mat.DARK:
			return PackedColorArray([Color("8a6a52"), Color("4a3426")])
		Mat.METAL:
			return PackedColorArray([Color("c8c8cc"), Color("6c6a70")])
		Mat.CLOTH_RED:
			return PackedColorArray([Color("c0453a"), Color("7a201a")])
		Mat.CLOTH_BLUE:
			return PackedColorArray([Color("3d62b0"), Color("1d3270")])
	return PackedColorArray([Color.WHITE, Color.WHITE])


## The Theme every screen uses: Alegreya Sans body text in ink, no default boxes (the kit draws its own).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = BODY_FONT
	t.default_font_size = size(18)
	t.set_color("font_color", "Label", INK)
	var empty := StyleBoxEmpty.new()
	for cls: String in ["Button", "CheckButton", "BaseButton"]:
		for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			t.set_stylebox(st, cls, empty)
	t.set_stylebox("panel", "PanelContainer", empty)
	t.set_stylebox("panel", "Panel", empty)
	t.set_stylebox("panel", "PopupPanel", empty)
	# Plain Buttons and CheckButtons (rarely used) still read as period text.
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", RED_TEXT)
	t.set_color("font_focus_color", "Button", RED_TEXT)
	t.set_color("font_pressed_color", "Button", RED)
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", RED_TEXT)
	t.set_color("font_focus_color", "CheckButton", RED_TEXT)
	t.set_font("normal_font", "RichTextLabel", BODY_FONT)
	t.set_font("bold_font", "RichTextLabel", XBOLD_FONT)
	t.set_font("italics_font", "RichTextLabel", ITALIC_FONT)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font_size("normal_font_size", "RichTextLabel", size(18))
	t.set_font_size("bold_font_size", "RichTextLabel", size(18))
	t.set_font_size("italics_font_size", "RichTextLabel", size(18))
	var sep := StyleBoxLine.new()
	sep.color = Color(INK3, 0.45)
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 6)
	var tip := StyleBoxFlat.new()
	tip.bg_color = Color("efe0bd")
	tip.border_color = OAK
	tip.set_border_width_all(2)
	tip.set_corner_radius_all(6)
	tip.set_content_margin_all(8)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	_theme = t
	return t


# ---------------------------------------------------------------- labels

static func label(text: String, font_size: int = 18, color: Color = INK, font: Font = BODY_FONT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size(font_size))
	l.add_theme_color_override("font_color", color)
	return l


static func title_label(text: String, font_size: int = 30, color: Color = INK) -> Label:
	return label(text, font_size, color, TITLE_FONT)


## Light text with a hard dark drop shadow, for text on wood, cloth or paintings.
static func shadowed(l: Label, shadow: Color = Color(0, 0, 0, 0.85), offset: int = 2) -> Label:
	l.add_theme_color_override("font_shadow_color", shadow)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", offset)
	return l


# ---------------------------------------------------------------- shapes

## A rectangle with elliptical corners. Each corner radius is a Vector2 (x, y).
static func rounded_poly(r: Rect2, tl: Vector2, tr: Vector2, br: Vector2, bl: Vector2, seg: int = 10) -> PackedVector2Array:
	var lim := Vector2(r.size.x * 0.5, r.size.y * 0.5)
	tl = tl.min(lim)
	tr = tr.min(lim)
	br = br.min(lim)
	bl = bl.min(lim)
	var pts := PackedVector2Array()
	_corner(pts, Vector2(r.position.x + tl.x, r.position.y + tl.y), tl, PI, 1.5 * PI, seg)
	_corner(pts, Vector2(r.end.x - tr.x, r.position.y + tr.y), tr, 1.5 * PI, 2.0 * PI, seg)
	_corner(pts, Vector2(r.end.x - br.x, r.end.y - br.y), br, 0.0, 0.5 * PI, seg)
	_corner(pts, Vector2(r.position.x + bl.x, r.end.y - bl.y), bl, 0.5 * PI, PI, seg)
	# drop points that sit on top of each other (corners meeting), or triangulation fails
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		if out.is_empty() or out[out.size() - 1].distance_squared_to(p) > 0.25:
			out.append(p)
	if out.size() > 1 and out[0].distance_squared_to(out[out.size() - 1]) <= 0.25:
		out.remove_at(out.size() - 1)
	return out


static func _corner(pts: PackedVector2Array, c: Vector2, rad: Vector2, a0: float, a1: float, seg: int) -> void:
	if rad.x <= 0.5 or rad.y <= 0.5:
		pts.append(c)
		return
	for i: int in seg + 1:
		var a: float = lerpf(a0, a1, float(i) / seg)
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))


static func round_rect(r: Rect2, radius: float) -> PackedVector2Array:
	var v := Vector2(radius, radius)
	return rounded_poly(r, v, v, v, v)


static func circle_poly(c: Vector2, radius: float, seg: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in seg:
		var a: float = TAU * i / seg
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	return pts


## Shield-shaped trait badge outline (flat top, pointed bottom).
static func shield_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + r.size.y * 0.58),
		Vector2(r.get_center().x, r.end.y), Vector2(r.position.x, r.position.y + r.size.y * 0.58)])


# ---------------------------------------------------------------- painting

## Fills a convex shape with a tiled material, darker toward the bottom. The CanvasItem needs
## texture_repeat enabled (PeriodPanel and the kit controls do that).
static func fill(ci: CanvasItem, pts: PackedVector2Array, m: Mat, tile: float = 1.0, tint: Color = Color.WHITE) -> void:
	if pts.size() < 3:
		return
	var tex: Texture2D = mat_texture(m)
	var cols: PackedColorArray = mat_colors(m)
	var top: float = INF
	var bot: float = -INF
	for p: Vector2 in pts:
		top = minf(top, p.y)
		bot = maxf(bot, p.y)
	var h: float = maxf(1.0, bot - top)
	var vc := PackedColorArray()
	var uv := PackedVector2Array()
	var ts: Vector2 = tex.get_size() * tile
	for p: Vector2 in pts:
		vc.append(cols[0].lerp(cols[1], (p.y - top) / h) * tint)
		uv.append(p / ts)
	ci.draw_polygon(pts, vc, uv, tex)


static func outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	if pts.is_empty():
		return
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, col, width, true)


## Soft drop shadow under a shape.
static func shadow(ci: CanvasItem, pts: PackedVector2Array, offset: Vector2 = Vector2(0, 8), spread: float = 14.0, alpha: float = 0.55) -> void:
	var steps: int = 6
	for i: int in steps:
		var d: float = spread * float(steps - i) / steps
		var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(pts, d, Geometry2D.JOIN_ROUND)
		for g: PackedVector2Array in grown:
			var moved := PackedVector2Array()
			for p: Vector2 in g:
				moved.append(p + offset)
			ci.draw_colored_polygon(moved, Color(0, 0, 0, alpha / steps))


## Burnt-edge shading inside a shape (like an inset box-shadow).
static func inner_shade(ci: CanvasItem, pts: PackedVector2Array, col: Color, depth: float = 22.0) -> void:
	var steps: int = 10
	for i: int in steps:
		var d: float = depth * float(i) / steps
		var ins: Array[PackedVector2Array] = Geometry2D.offset_polygon(pts, -d - 2.0, Geometry2D.JOIN_ROUND)
		for g: PackedVector2Array in ins:
			outline(ci, g, Color(col, col.a * (1.0 - float(i) / steps) * 0.32), depth / steps + 1.5)


static func grow(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var g: Array[PackedVector2Array] = Geometry2D.offset_polygon(pts, d, Geometry2D.JOIN_ROUND)
	return g[0] if not g.is_empty() else pts


## Dashed line (stitching on ribbons, dotted rules in ledgers).
static func dashed(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, dash: float = 6.0, gap: float = 4.0, width: float = 1.5) -> void:
	var len: float = a.distance_to(b)
	var dir: Vector2 = (b - a) / maxf(len, 0.001)
	var t: float = 0.0
	while t < len:
		ci.draw_line(a + dir * t, a + dir * minf(t + dash, len), col, width, true)
		t += dash + gap


## Draws text centered on a point (used by the round seals, coins and badges).
static func text_centered(ci: CanvasItem, font: Font, font_size: int, text: String, center: Vector2, col: Color, shadow_col: Color = Color(0, 0, 0, 0)) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var asc: float = font.get_ascent(font_size)
	var desc: float = font.get_descent(font_size)
	var pos := Vector2(center.x - w * 0.5, center.y + (asc - desc) * 0.5)
	if shadow_col.a > 0.0:
		ci.draw_string(font, pos + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow_col)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


## A painted plate (background painting) that covers the whole screen, cropped like CSS cover.
static func cover(tex: Texture2D, dim: float = 0.0) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr)
	if dim > 0.0:
		var shade := ColorRect.new()
		shade.color = Color(0.05, 0.03, 0.02, dim)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(shade)
	return root


## Base stats a unit shows on its sheet (before trait bonuses), same math as the fight sim.
static func unit_stats(cfg: FightConfig, d: UnitData, star: int) -> Dictionary:
	var c: int = clampi(d.cost, 1, 5) - 1
	var s: int = clampi(star, 1, 3) - 1
	var health: int = cfg.base_health[c]
	var atk: int = cfg.base_attack[c]
	var rng: int = cfg.melee_range
	match d.role:
		UnitData.Role.KNIGHT:
			health = FixedMath.apply_pm(health, cfg.knight_health_pm)
			atk = FixedMath.apply_pm(atk, cfg.knight_attack_pm)
		UnitData.Role.ARCHER, UnitData.Role.MAGE:
			health = FixedMath.apply_pm(health, cfg.ranged_health_pm)
			rng = cfg.ranged_range
		UnitData.Role.CLERIC:
			health = FixedMath.apply_pm(health, cfg.cleric_health_pm)
			rng = cfg.cleric_range
		UnitData.Role.ROGUE:
			health = FixedMath.apply_pm(health, cfg.rogue_health_pm)
			atk = FixedMath.apply_pm(atk, cfg.rogue_attack_pm)
	health = FixedMath.apply_pm(health, cfg.star_health_pm[s])
	atk = FixedMath.apply_pm(atk, cfg.star_attack_pm[s])
	return {"health": health, "attack": atk, "range": rng}


## The word for where a unit stands and what she does. These never share a name with a trait
## (Knight, Archer, Mage and Cleric are traits), so one word always means one thing.
static func role_name(r: UnitData.Role) -> String:
	return ["Fighter", "Front", "Shooter", "Caster", "Sneak", "Healer"][r]
