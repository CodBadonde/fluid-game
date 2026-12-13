class_name UI
## Shared look for buttons and labels: big, rounded, Clean pour colours.


static func label(text: String, size := 32, color := Pal.INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Pal.get_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(bg: Color, radius := 26, border := 0, border_col := Pal.INK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	s.anti_aliasing = true
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = border_col
	return s


## style: "ink" (dark, main actions), "light" (outlined), "gold" (reward).
static func button(text: String, cb: Callable, style := "ink", size := Vector2(0, 104), font_size := 40) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Pal.get_font())
	b.add_theme_font_size_override("font_size", font_size)
	var bg := Pal.INK
	var fg := Pal.WHITE
	var border := 0
	match style:
		"light":
			bg = Pal.WHITE
			fg = Pal.INK
			border = 5
		"gold":
			bg = Pal.GOLD
			fg = Pal.INK
	var normal := _box(bg, 28, border)
	var pressed := _box(bg.darkened(0.12), 28, border)
	var disabled := _box(Color(bg, 0.35), 28, border, Color(Pal.INK, 0.25))
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.5))
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06))
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.pressed.connect(func():
		Sfx.play("tap")
		cb.call())
	return b


## A flat rounded panel (card) as a Panel control.
static func panel(bg := Pal.WHITE, radius := 34, border := 5) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _box(bg, radius, border))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


## Draws a 5-point star (filled or outlined) on any CanvasItem.
static func draw_star(ci: CanvasItem, c: Vector2, r: float, filled: bool, col := Pal.GOLD, outline := Pal.INK) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.48
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	if filled:
		ci.draw_colored_polygon(pts, col)
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, maxf(3.0, r * 0.12), true)
	else:
		ci.draw_colored_polygon(pts, Color(outline, 0.1))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(outline, 0.35), maxf(3.0, r * 0.1), true)


static func draw_capsule(ci: CanvasItem, a: Vector2, b: Vector2, r: float, col: Color) -> void:
	if a.distance_squared_to(b) > 0.01:
		ci.draw_line(a, b, col, r * 2.0, true)
	ci.draw_circle(a, r, col, true, -1.0, true)
	ci.draw_circle(b, r, col, true, -1.0, true)


## Rounded polyline with round joints and caps.
static func draw_round_polyline(ci: CanvasItem, pts: PackedVector2Array, r: float, col: Color) -> void:
	if pts.size() == 0:
		return
	if pts.size() > 1:
		ci.draw_polyline(pts, col, r * 2.0, true)
	for p in pts:
		ci.draw_circle(p, r, col, true, -1.0, true)
