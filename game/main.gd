extends Node2D
## Fluid physics feasibility test.
## Water sits in a tank, the gate opens after a countdown, and you draw lines
## with your finger to steer it into the goal tank. Shows FPS / particle count.

const W := 720.0
const H := 1440.0
const PLAY_H := 1320.0 # sim floor; the button bar sits below this
const WALL_R := 7.0
const LINE_R := 5.0
const PEG_R := 9.0
const INK_MAX := 2200.0
const MIN_SEG := 14.0
const COUNTS := [500, 1000, 1500, 2000, 2500, 3000, 4000]
const COUNTDOWN := 5.0

const COL_WALL := Color("2b3448")
const COL_LINE := Color("ff6b5b")
const COL_GOAL := Color("2ec4b6")
const COL_TEXT := Color("2b3448")

var count_idx := 3
var sim: Node2D
var water_vp: SubViewport
var overlay: Node2D

var walls: Array[PackedVector2Array] = [] # each = [a, b]
var pegs: PackedVector2Array = []
var gate := PackedVector2Array([Vector2(300, 560), Vector2(420, 560)])
var gate_open := false
var countdown := COUNTDOWN

var lines: Array[PackedVector2Array] = []
var drawing := false
var ink_used := 0.0

var tank_spawn := Rect2(150, 30, 420, 410)
# Level rule: the goal must hold ALL the water. This one holds ~4,000
# particles with room to spare, and the count area reaches the floor.
const GOAL_TOP := 990.0
var goal_rect := Rect2(222, GOAL_TOP, 476, PLAY_H - GOAL_TOP)

var stats_label: Label
var count_label: Label
var big_label: Label
var ink_bar: ProgressBar
var stats_timer := 0.0
var fps_min := 999.0


func _ready() -> void:
	_build_level()
	_build_water()
	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	_build_ui()
	_reset()


func _build_level() -> void:
	var w := func(a: Vector2, b: Vector2): walls.append(PackedVector2Array([a, b]))
	# Start tank (gate in the middle of its floor)
	# Level rule: start tanks have a funnel floor so every drop drains out.
	w.call(Vector2(140, -60), Vector2(140, 440))
	w.call(Vector2(580, -60), Vector2(580, 440))
	w.call(Vector2(140, 440), Vector2(300, 560))
	w.call(Vector2(580, 440), Vector2(420, 560))
	# Ramp under the gate that sends water the wrong way (left)
	w.call(Vector2(470, 690), Vector2(170, 790))
	# Shelf in the middle
	w.call(Vector2(240, 900), Vector2(380, 900))
	# Goal tank, bottom right
	w.call(Vector2(220, GOAL_TOP), Vector2(220, PLAY_H))
	w.call(Vector2(700, GOAL_TOP), Vector2(700, PLAY_H))
	# A few pegs to splash off
	for p in [Vector2(560, 790), Vector2(620, 845), Vector2(500, 845), Vector2(560, 900), Vector2(70, 900), Vector2(130, 950)]:
		pegs.append(p)


func _build_water() -> void:
	# Particles are drawn as soft blobs into a half-resolution offscreen image,
	# then a shader thresholds that image into smooth water.
	water_vp = SubViewport.new()
	water_vp.size = Vector2i(int(W / 2), int(H / 2))
	water_vp.transparent_bg = true
	water_vp.disable_3d = true
	water_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(water_vp)
	water_vp.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(0.5, 0.5))

	if not ClassDB.class_exists("FluidSim"):
		push_error("FluidSim extension failed to load")
		return
	sim = ClassDB.instantiate("FluidSim")
	sim.world_size = Vector2(W, PLAY_H)
	sim.radius = 19.0 # particle interaction radius (px)
	sim.particle_draw_radius = 15.0
	# One physics step per frame at most: if a phone can't keep up, the water
	# moves in slight slow motion instead of the frame rate spiralling down.
	sim.max_substeps = 1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sim.material = mat
	water_vp.add_child(sim)

	var view := Sprite2D.new()
	view.centered = false
	view.texture = water_vp.get_texture()
	view.scale = Vector2(2, 2)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sm := ShaderMaterial.new()
	sm.shader = load("res://water.gdshader")
	view.material = sm
	add_child(view)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	stats_label = Label.new()
	stats_label.position = Vector2(14, 8)
	stats_label.add_theme_font_size_override("font_size", 24)
	stats_label.add_theme_color_override("font_color", COL_TEXT)
	stats_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(1, 1, 1, 0.8)
	panel.set_corner_radius_all(10)
	panel.set_content_margin_all(8)
	stats_label.add_theme_stylebox_override("normal", panel)
	ui.add_child(stats_label)

	big_label = Label.new()
	big_label.position = Vector2(140, 230)
	big_label.size = Vector2(440, 120)
	big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_label.add_theme_font_size_override("font_size", 96)
	big_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	big_label.add_theme_color_override("font_outline_color", COL_WALL)
	big_label.add_theme_constant_override("outline_size", 12)
	big_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(big_label)

	ink_bar = ProgressBar.new()
	ink_bar.position = Vector2(20, PLAY_H + 6)
	ink_bar.size = Vector2(680, 12)
	ink_bar.show_percentage = false
	ink_bar.max_value = INK_MAX
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(COL_WALL, 0.15)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = COL_LINE
	fg.set_corner_radius_all(6)
	ink_bar.add_theme_stylebox_override("background", bg)
	ink_bar.add_theme_stylebox_override("fill", fg)
	ink_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(ink_bar)

	var bar := HBoxContainer.new()
	bar.position = Vector2(12, PLAY_H + 26)
	bar.size = Vector2(696, 92)
	bar.add_theme_constant_override("separation", 10)
	ui.add_child(bar)

	bar.add_child(_button("−", 80, func(): _change_count(-1)))
	count_label = Label.new()
	count_label.custom_minimum_size = Vector2(110, 0)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.add_theme_font_size_override("font_size", 30)
	count_label.add_theme_color_override("font_color", COL_TEXT)
	bar.add_child(count_label)
	bar.add_child(_button("+", 80, func(): _change_count(1)))
	bar.add_child(_button("Reset", 0, _reset))
	bar.add_child(_button("Clear lines", 0, _clear_lines))


func _button(text: String, min_w: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 88)
	if min_w == 0:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 30)
	b.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_WALL
	normal.set_corner_radius_all(16)
	var pressed := normal.duplicate()
	pressed.bg_color = COL_WALL.lightened(0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.pressed.connect(cb)
	return b


# ------------------------------------------------------------------ state

func _reset() -> void:
	gate_open = false
	countdown = COUNTDOWN
	fps_min = 999.0
	if sim:
		sim.reset(COUNTS[count_idx], tank_spawn)
	_push_segments()
	count_label.text = str(COUNTS[count_idx])


func _change_count(dir: int) -> void:
	count_idx = clampi(count_idx + dir, 0, COUNTS.size() - 1)
	_reset()


func _clear_lines() -> void:
	lines.clear()
	ink_used = 0.0
	drawing = false
	_push_segments()


func _push_segments() -> void:
	var pts := PackedVector2Array()
	var radii := PackedFloat32Array()
	for w in walls:
		pts.append(w[0]); pts.append(w[1]); radii.append(WALL_R)
	if not gate_open:
		pts.append(gate[0]); pts.append(gate[1]); radii.append(WALL_R)
	for p in pegs:
		pts.append(p); pts.append(p); radii.append(PEG_R)
	for l in lines:
		for i in range(l.size() - 1):
			pts.append(l[i]); pts.append(l[i + 1]); radii.append(LINE_R)
		if l.size() == 1:
			pts.append(l[0]); pts.append(l[0]); radii.append(LINE_R)
	if sim:
		sim.set_segments(pts, radii)
	overlay.queue_redraw()


# ------------------------------------------------------------------ drawing input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = make_input_local(event).position
		if event.pressed and p.y < PLAY_H and ink_used < INK_MAX:
			drawing = true
			lines.append(PackedVector2Array([p]))
			_push_segments()
		elif not event.pressed:
			drawing = false
	elif event is InputEventMouseMotion and drawing:
		var p: Vector2 = make_input_local(event).position
		p.y = minf(p.y, PLAY_H - 4)
		var line := lines[lines.size() - 1]
		var last := line[line.size() - 1]
		var d := p.distance_to(last)
		if d >= MIN_SEG:
			var left := INK_MAX - ink_used
			if left <= 0.0:
				drawing = false
				return
			if d > left:
				p = last + (p - last) * (left / d)
				d = left
			line.append(p)
			lines[lines.size() - 1] = line
			ink_used += d
			_push_segments()


# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	if not gate_open:
		countdown -= delta
		if countdown <= 0.0:
			gate_open = true
			_push_segments()
	big_label.text = "" if gate_open else str(ceili(countdown))
	ink_bar.value = INK_MAX - ink_used

	var fps := Engine.get_frames_per_second()
	stats_timer += delta
	if stats_timer >= 0.25:
		stats_timer = 0.0
		if gate_open and fps > 0:
			fps_min = minf(fps_min, fps)
		var n: int = sim.get_particle_count() if sim else 0
		var in_goal: int = sim.count_in_rect(goal_rect) if sim else 0
		var pct: float = 100.0 * in_goal / maxi(n, 1)
		stats_label.text = "FPS %d  (low %s)\nParticles %d\nPhysics %.2f ms/step\nIn goal %d%%" % [
			fps, "-" if fps_min > 998 else str(int(fps_min)), n,
			sim.get_last_step_ms() if sim else 0.0, int(pct)]


func _draw_overlay() -> void:
	# Goal tank tint
	overlay.draw_rect(goal_rect, Color(COL_GOAL, 0.18))
	overlay.draw_line(goal_rect.position + Vector2(0, 0), goal_rect.position + Vector2(goal_rect.size.x, 0), Color(COL_GOAL, 0.8), 4.0)
	for w in walls:
		_capsule(w[0], w[1], WALL_R, COL_WALL)
	if not gate_open:
		_capsule(gate[0], gate[1], WALL_R, COL_WALL.lightened(0.35))
	for p in pegs:
		overlay.draw_circle(p, PEG_R, COL_WALL, true, -1.0, true)
	for l in lines:
		if l.size() == 1:
			overlay.draw_circle(l[0], LINE_R, COL_LINE, true, -1.0, true)
		else:
			overlay.draw_polyline(l, COL_LINE, LINE_R * 2.0, true)
			overlay.draw_circle(l[0], LINE_R, COL_LINE, true, -1.0, true)
			overlay.draw_circle(l[l.size() - 1], LINE_R, COL_LINE, true, -1.0, true)


func _capsule(a: Vector2, b: Vector2, r: float, c: Color) -> void:
	overlay.draw_line(a, b, c, r * 2.0, true)
	overlay.draw_circle(a, r, c, true, -1.0, true)
	overlay.draw_circle(b, r, c, true, -1.0, true)
