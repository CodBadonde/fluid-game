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
static func button(text: String, cb: Callable, style := "ink", size := Vector2(0, 104), font_size := 40, icon := "") -> Button:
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
	if icon != "":
		add_icon(b, icon, fg, font_size)
	return b


## Puts a drawn icon on a button: alone in the middle, or just left of its text.
static func add_icon(b: Button, icon: String, col: Color, font_size := 40, left := false) -> void:
	var ic := Control.new()
	ic.name = "Icon"
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	var isz := font_size * 0.95
	if b.text != "":
		# Make room for the icon so icon + word stay centred together.
		for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
			var sb := b.get_theme_stylebox(st)
			if sb:
				sb = sb.duplicate()
				sb.content_margin_left = (24 + isz + 16) if left else (10 + isz + 12)
				b.add_theme_stylebox_override(st, sb)
	ic.draw.connect(func():
		var c := ic.size * 0.5
		if left:
			c.x = 24 + isz * 0.5
		elif b.text != "":
			var tw := Pal.get_font().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			c.x = (ic.size.x + isz + 22) * 0.5 - tw * 0.5 - 12 - isz * 0.5
		var cc := col if not b.disabled else Color(col, 0.4)
		draw_icon(ic, icon, c, isz, cc, b.get_meta("off", false)))


## A settings row: icon, label, and an on/off switch on the right.
static func toggle_row(text: String, icon: String, getter: Callable, toggler: Callable) -> Button:
	var b := button(text, func(): pass, "light", Vector2(0, 96), 36)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_icon(b, icon, Pal.INK, 36, true)
	var sw := Control.new()
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(sw)
	var k := {"v": 1.0 if getter.call() else 0.0}
	sw.draw.connect(func():
		var r := Rect2(Vector2(sw.size.x - 22 - 92, sw.size.y * 0.5 - 25), Vector2(92, 50))
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(25)
		sb.anti_aliasing = true
		sb.bg_color = Pal.INK if k.v > 0.5 else Color(Pal.INK, 0.14)
		sw.draw_style_box(sb, r)
		var kx := lerpf(r.position.x + 25, r.end.x - 25, k.v)
		sw.draw_circle(Vector2(kx, r.get_center().y), 19, Pal.WHITE, true, -1.0, true)
		sw.draw_circle(Vector2(kx, r.get_center().y), 19, Pal.INK, false, 3.0, true)
		if k.v > 0.5:
			# A tick in the knob, so "on" isn't shown by colour alone.
			var c := Vector2(kx, r.get_center().y)
			sw.draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 6), c + Vector2(8, -6)]), Pal.INK, 4.0, true))
	b.pressed.connect(func():
		toggler.call()
		SaveData.save()
		var to := 1.0 if getter.call() else 0.0
		var tw := b.create_tween()
		tw.tween_method(func(v: float):
			k.v = v
			sw.queue_redraw(), k.v, to, 0.15))
	return b


## Simple flat icons drawn in code, all in the same rounded line style.
## off = draw a slash through it (muted).
static func draw_icon(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color, off := false) -> void:
	var w := maxf(3.0, s * 0.12)
	var h := s * 0.5
	match name:
		"pause":
			_rr(ci, Rect2(c + Vector2(-h * 0.62, -h * 0.75), Vector2(h * 0.42, h * 1.5)), col)
			_rr(ci, Rect2(c + Vector2(h * 0.2, -h * 0.75), Vector2(h * 0.42, h * 1.5)), col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.55, -h * 0.75), c + Vector2(h * 0.8, 0), c + Vector2(-h * 0.55, h * 0.75)]), col)
		"retry":
			ci.draw_arc(c, h * 0.7, -PI * 0.35, PI * 1.45, 24, col, w, true)
			var tip := c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * h * 0.7
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-h * 0.45, -h * 0.2), tip + Vector2(h * 0.25, -h * 0.45), tip + Vector2(h * 0.1, h * 0.35)]), col)
		"undo":
			ci.draw_arc(c + Vector2(h * 0.1, h * 0.15), h * 0.6, PI * 1.05, PI * 2.4, 20, col, w, true)
			var t2 := c + Vector2(h * 0.1, h * 0.15) + Vector2(cos(PI * 1.05), sin(PI * 1.05)) * h * 0.6
			ci.draw_colored_polygon(PackedVector2Array([t2 + Vector2(-h * 0.4, -h * 0.05), t2 + Vector2(h * 0.3, -h * 0.3), t2 + Vector2(h * 0.15, h * 0.45)]), col)
		"clear":
			_rr(ci, Rect2(c + Vector2(-h * 0.55, -h * 0.4), Vector2(h * 1.1, h * 1.2)), col, 4)
			ci.draw_line(c + Vector2(-h * 0.8, -h * 0.6), c + Vector2(h * 0.8, -h * 0.6), col, w, true)
			ci.draw_line(c + Vector2(-h * 0.25, -h * 0.82), c + Vector2(h * 0.25, -h * 0.82), col, w, true)
		"next":
			ci.draw_line(c + Vector2(-h * 0.75, 0), c + Vector2(h * 0.3, 0), col, w * 1.3, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(h * 0.05, -h * 0.6), c + Vector2(h * 0.85, 0), c + Vector2(h * 0.05, h * 0.6)]), col)
		"back":
			ci.draw_line(c + Vector2(h * 0.75, 0), c + Vector2(-h * 0.3, 0), col, w * 1.3, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.05, -h * 0.6), c + Vector2(-h * 0.85, 0), c + Vector2(-h * 0.05, h * 0.6)]), col)
		"levels":
			for i in 4:
				var o := Vector2(-h * 0.75 if i % 2 == 0 else h * 0.1, -h * 0.75 if i < 2 else h * 0.1)
				_rr(ci, Rect2(c + o, Vector2(h * 0.65, h * 0.65)), col, 3)
		"settings":
			for i in 8:
				var a := i * TAU / 8
				ci.draw_line(c + Vector2(cos(a), sin(a)) * h * 0.5, c + Vector2(cos(a), sin(a)) * h * 0.85, col, w * 1.5, true)
			ci.draw_circle(c, h * 0.6, col, true, -1.0, true)
			ci.draw_circle(c, h * 0.25, Pal.WHITE, true, -1.0, true)
		"music":
			ci.draw_line(c + Vector2(-h * 0.2, h * 0.45), c + Vector2(-h * 0.2, -h * 0.7), col, w, true)
			ci.draw_line(c + Vector2(h * 0.6, h * 0.3), c + Vector2(h * 0.6, -h * 0.85), col, w, true)
			ci.draw_line(c + Vector2(-h * 0.2, -h * 0.7), c + Vector2(h * 0.6, -h * 0.85), col, w * 1.6, true)
			ci.draw_circle(c + Vector2(-h * 0.42, h * 0.5), h * 0.27, col, true, -1.0, true)
			ci.draw_circle(c + Vector2(h * 0.38, h * 0.35), h * 0.27, col, true, -1.0, true)
		"sound":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.8, -h * 0.25), c + Vector2(-h * 0.45, -h * 0.25), c + Vector2(0, -h * 0.65), c + Vector2(0, h * 0.65), c + Vector2(-h * 0.45, h * 0.25), c + Vector2(-h * 0.8, h * 0.25)]), col)
			ci.draw_arc(c + Vector2(h * 0.05, 0), h * 0.4, -PI * 0.3, PI * 0.3, 10, col, w, true)
			ci.draw_arc(c + Vector2(h * 0.05, 0), h * 0.75, -PI * 0.3, PI * 0.3, 12, col, w, true)
		"vibrate":
			_rr(ci, Rect2(c + Vector2(-h * 0.35, -h * 0.75), Vector2(h * 0.7, h * 1.5)), col, 5)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.2, -h * 0.55), Vector2(h * 0.4, h * 1.0)), Pal.WHITE)
			for sd in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(sd * h * 0.6, -h * 0.35), c + Vector2(sd * h * 0.6, h * 0.35), col, w, true)
				ci.draw_line(c + Vector2(sd * h * 0.85, -h * 0.2), c + Vector2(sd * h * 0.85, h * 0.2), col, w, true)
		"motion":
			for k in 3:
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(c + Vector2(-h * 0.8 + i * h * 0.2, -h * 0.45 + k * h * 0.45 + sin(i * 0.9) * h * 0.12))
				ci.draw_polyline(pts, col, w * 0.9, true)
		"stats":
			for i in 3:
				var bh := h * (0.6 + i * 0.45)
				_rr(ci, Rect2(c + Vector2(-h * 0.8 + i * h * 0.58, h * 0.75 - bh), Vector2(h * 0.42, bh)), col, 3)
		"picture":
			_rr(ci, Rect2(c + Vector2(-h * 0.85, -h * 0.65), Vector2(h * 1.7, h * 1.3)), col, 5)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.65, h * 0.45), c + Vector2(-h * 0.15, -h * 0.15), c + Vector2(h * 0.2, h * 0.2), c + Vector2(h * 0.4, 0), c + Vector2(h * 0.65, h * 0.45)]), Pal.WHITE)
			ci.draw_circle(c + Vector2(h * 0.4, -h * 0.3), h * 0.13, Pal.WHITE, true, -1.0, true)
		"style":
			# A bell for sound style.
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.6, h * 0.45), c + Vector2(-h * 0.45, -h * 0.25), c + Vector2(-h * 0.2, -h * 0.65), c + Vector2(h * 0.2, -h * 0.65), c + Vector2(h * 0.45, -h * 0.25), c + Vector2(h * 0.6, h * 0.45)]), col)
			ci.draw_line(c + Vector2(-h * 0.8, h * 0.5), c + Vector2(h * 0.8, h * 0.5), col, w * 1.2, true)
			ci.draw_circle(c + Vector2(0, h * 0.72), h * 0.17, col, true, -1.0, true)
		"lock":
			ci.draw_arc(c + Vector2(0, -h * 0.2), h * 0.4, PI, TAU, 12, col, w * 1.2, true)
			_rr(ci, Rect2(c + Vector2(-h * 0.6, -h * 0.2), Vector2(h * 1.2, h * 0.95)), col, 5)
		"star":
			draw_star(ci, c, h * 0.9, true)
	if off:
		ci.draw_line(c + Vector2(-h * 0.85, -h * 0.85), c + Vector2(h * 0.85, h * 0.85), Pal.WHITE, w * 2.6, true)
		ci.draw_line(c + Vector2(-h * 0.85, -h * 0.85), c + Vector2(h * 0.85, h * 0.85), col, w, true)


static func _rr(ci: CanvasItem, r: Rect2, col: Color, rad := 4) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(rad)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)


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
