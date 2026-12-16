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


## Tools can set this to pretend the phone has a camera hole / rounded corners.
static var test_insets := Vector2(-1, -1)


## How far the screen's camera hole, notch or rounded corners reach in from the
## top and bottom, in game units (the 720-wide frame). Text and buttons stay
## clear of these; backgrounds still fill the whole screen.
static func safe_insets(vp: Viewport) -> Vector2:
	if test_insets.x >= 0.0:
		return test_insets
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var wpos := DisplayServer.window_get_position()
	var k := vp.get_visible_rect().size.y / float(win.y)
	var top := clampf(float(safe.position.y - wpos.y) * k, 0.0, 140.0)
	var bottom := clampf(float(wpos.y + win.y - safe.end.y) * k, 0.0, 140.0)
	return Vector2(top, bottom)
