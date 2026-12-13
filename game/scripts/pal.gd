class_name Pal
## The locked "Clean pour" palette. Every colour in the game comes from here.
## Each world swaps only BG and BG2; water, line and gold never change.

const BG := Color("f3efe6")
const BG2 := Color("e9e2d3")
const BG3 := Color("e4dccb")
const INK := Color("1f2d3d")
const WATER := Color("1f8bff")
const WATER_RIM := Color("9fdcff")
const WATER_DEEP := Color("156ad6")
const LINE := Color("ff6a3d")
const GOLD := Color("f5b400")
const WHITE := Color("ffffff")

# Derived tints (same hues, never new colours).
const GLASS := Color(1, 1, 1, 0.6)
const SHADOW := Color(0.122, 0.176, 0.239, 0.16)
const INK_SOFT := Color(0.122, 0.176, 0.239, 0.55)
const INK_FAINT := Color(0.122, 0.176, 0.239, 0.12)

static var font: FontVariation


static func get_font(weight := 600) -> Font:
	if font == null:
		var base: FontFile = load("res://fonts/Fredoka.ttf")
		font = FontVariation.new()
		font.base_font = base
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font
