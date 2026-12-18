## Small coin + number, for prices in lists and on cards.
class_name PriceTag
extends HBoxContainer


static func make(price: int, font_size: int = Period.SMALL, on_dark: bool = false) -> PriceTag:
	var p := PriceTag.new()
	p.add_theme_constant_override("separation", 4)
	var c := Coin.new()
	c.radius = font_size * 0.5
	c.value = ""
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(c)
	var l := Period.label(str(price), font_size, Period.GOLD if on_dark else Period.GOLD_DARK, Period.XBOLD_FONT)
	if on_dark:
		Period.shadowed(l)
	p.add_child(l)
	return p
