extends Node2D
## One level: look, draw, countdown, pour, result.
##
## Layout is a 720 x 1440 frame. On taller or wider screens the frame is
## centred and the HUD / button bar stick to the screen's top and bottom.
## Layers, back to front: background, world (tanks, water, walls, lines),
## HUD, button bar, result panel, pause menu.

signal go_levels
signal go_level(index: int)
signal go_title

enum { LOOK, COUNT, POUR, DONE }

const COUNTDOWN := 5.0 # level rule 2
const MIN_SEG := 12.0
const SMOOTH := 0.5
const POUR_MAX := 30.0 # seconds before we call the result anyway
const TIME_WARN := 10.0 # show a "time left" countdown for the last seconds
const RESULT_SCALE := 0.56

var level_index := 0
var preview_lines: Array = [] # tools only: lines to start with

var lv: Dictionary
var g: Dictionary
var state := LOOK
var paused := false

var sim: Node2D
var water_vp: SubViewport
var world: Node2D
var back: Node2D
var front: Node2D
var bg: Node2D
var ui: Control

# Screen frame (see _layout)
var top_y := 0.0
var bottom_y := 1440.0
var safe_top := 0.0
var safe_bottom := 1440.0
var left_x := 0.0
var right_x := 720.0
## The column the HUD and result controls live in: the whole screen on phones,
## capped on wide screens (tablets, PC) so bars and labels stay near the play area.
const COL_MAX := 960.0
var col_l := 0.0
var col_r := 720.0

# Drawing
var lines: Array[PackedVector2Array] = []
var drawing := false
var smooth_pt := Vector2.ZERO
var ink_used := 0.0
var ink_shake := 0.0
var pencil_speed := 0.0
var pen_pt := Vector2.ZERO # where the finger is (even over a blocked area)
var pen_on := false # true while a line is being laid
var tapped_line := -1 # the line started by the press itself (a tap leaves a dot)

# Pour
var countdown := COUNTDOWN
var pour_time := 0.0
var calm_time := 0.0
var check_goal := -1
var check_timer := 0.0
var shown_pct := 0.0
var goal_count := 0
var last_goal_count := 0
var flow := 0.0
var marker_hit: Array[bool] = []
var marker_frac: Array[float] = []
var marker_pop: Array[float] = []
var hits_so_far := 0
var gate_anim := 0.0 # 0 closed .. 1 open
var shake := 0.0
var bubble_pop := 0.0
var last_shown_count := 6
var drops: Array = [] # [pos, vel, life]
var result_t := 0.0
var result_pct := 0.0
var result_stars := 0

# UI nodes
var pct_label: Label
var title_label: Label
var hint_label: Label
var ink_bar: Control
var bar_look: HBoxContainer
var bar_pour: HBoxContainer
var start_btn: Button
var undo_btn: Button
var clear_btn: Button
var result_box: Control
var pause_box: Control
var style_btn: Button
var stats_label: Label
var banner: Label
var star_pill: Control
var star_pill_count := 0
var star_pill_bump := 0.0
var fps_low := 999.0
var hud_stars: Control
var hud_lit := 0
var hud_pop: Array[float] = [0.0, 0.0, 0.0]

# Mechanics from World 2 on (see Mech and Levels): key rings, doors, moving parts.
var key_frac: Array = []
var door_anim: Array = []
var seg_base: Array = [] # fixed segments, reused while moving parts move
var cup_anim: Array = []


func _ready() -> void:
	SaveData.load_data()
	lv = Levels.get_level(level_index)
	g = Levels.build(lv)
	Sfx.set_world(Levels.WORLDS[Levels.world_of(level_index)]["name"])
	_layout()
	_build_world()
	_build_ui()
	get_viewport().size_changed.connect(_on_resize)
	reset_level(false)
	for l in preview_lines:
		lines.append(PackedVector2Array(l))
	_push_segments()
	_show_level_banner()


func _on_resize() -> void:
	_layout()
	_place_ui()
	bg.queue_redraw()


## Works out where the screen edges are in frame coordinates.
func _layout() -> void:
	var vis := get_viewport().get_visible_rect().size
	var ox := (vis.x - 720.0) * 0.5
	var oy := (vis.y - 1440.0) * 0.5
	position = Vector2(ox, oy)
	left_x = -ox
	right_x = 720.0 + ox
	top_y = -oy
	bottom_y = 1440.0 + oy
	col_l = maxf(left_x, 360.0 - COL_MAX * 0.5)
	col_r = minf(right_x, 360.0 + COL_MAX * 0.5)
	# Keep text and buttons clear of the camera hole and rounded corners.
	var ins := Pal.safe_insets(get_viewport())
	safe_top = top_y + ins.x
	safe_bottom = bottom_y - ins.y


# ------------------------------------------------------------------ build

func _build_world() -> void:
	bg = Node2D.new()
	bg.draw.connect(_draw_bg)
	add_child(bg)

	world = Node2D.new()
	add_child(world)
	back = Node2D.new()
	back.draw.connect(_draw_back)
	world.add_child(back)

	# Water: particles drawn as soft blobs into a half-resolution image, then
	# a shader turns that into one smooth body of water.
	water_vp = SubViewport.new()
	water_vp.size = Vector2i(360, 660)
	water_vp.transparent_bg = true
	water_vp.disable_3d = true
	water_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(water_vp)
	water_vp.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(0.5, 0.5))
	if ClassDB.class_exists("FluidSim"):
		sim = Levels.make_sim()
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sim.material = mat
		water_vp.add_child(sim)
	else:
		push_error("FluidSim extension failed to load")
	var view := Sprite2D.new()
	view.centered = false
	view.texture = water_vp.get_texture()
	view.scale = Vector2(2, 2)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sm := ShaderMaterial.new()
	sm.shader = load("res://water.gdshader")
	view.material = sm
	world.add_child(view)

	front = Node2D.new()
	front.draw.connect(_draw_front)
	world.add_child(front)


func _build_ui() -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

	# HUD row 1: pause, hint / title, percent
	var pause_btn := _icon_button("pause", _open_pause)
	pause_btn.name = "PauseBtn"
	ui.add_child(pause_btn)

	hint_label = UI.label("", 27, Pal.INK)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.name = "Hint"
	ui.add_child(hint_label)
	title_label = UI.label("%s  %s" % [lv.id, lv.name], 30, Pal.INK)
	title_label.name = "Title"
	ui.add_child(title_label)

	pct_label = UI.label("0%", 58, Pal.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	pct_label.name = "Pct"
	ui.add_child(pct_label)

	# HUD row 2: ink bar
	ink_bar = Control.new()
	ink_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink_bar.draw.connect(_draw_ink_bar)
	ui.add_child(ink_bar)
	# Star targets beside the bar: they light up live as the score passes 1, 2 and 3 stars.
	hud_stars = Control.new()
	hud_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_stars.draw.connect(_draw_hud_stars)
	ui.add_child(hud_stars)

	# Bottom bar while drawing
	bar_look = HBoxContainer.new()
	bar_look.add_theme_constant_override("separation", 14)
	undo_btn = UI.button("Undo", _undo, "light", Vector2(170, 104), 36, "undo")
	clear_btn = UI.button("Clear", _clear_lines, "light", Vector2(170, 104), 36, "clear")
	start_btn = UI.button("Start", _press_start, "ink", Vector2(0, 104), 42, "play")
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_look.add_child(undo_btn)
	bar_look.add_child(clear_btn)
	bar_look.add_child(start_btn)
	ui.add_child(bar_look)

	# Bottom bar while pouring
	bar_pour = HBoxContainer.new()
	var retry := UI.button("Retry", _retry, "light", Vector2(0, 104), 42, "retry")
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_pour.add_child(retry)
	ui.add_child(bar_pour)

	stats_label = UI.label("", 20, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	ui.add_child(stats_label)

	banner = UI.label("", 64, Pal.INK)
	banner.add_theme_color_override("font_outline_color", Pal.BG)
	banner.add_theme_constant_override("outline_size", 18)
	ui.add_child(banner)

	_build_result()
	_build_pause()
	_place_ui()


func _place_ui() -> void:
	var w := col_r - col_l
	var pb: Control = ui.get_node("PauseBtn")
	pb.position = Vector2(col_l + 16, safe_top + 14)
	pb.size = Vector2(84, 84)
	hint_label.position = Vector2(col_l + 112, safe_top + 8)
	hint_label.size = Vector2(w - 112 - 170, 92)
	title_label.position = hint_label.position
	title_label.size = hint_label.size
	pct_label.position = Vector2(col_r - 190, safe_top + 12)
	pct_label.size = Vector2(170, 84)
	ink_bar.position = Vector2(col_l + 24, safe_top + 104)
	ink_bar.size = Vector2(w - 48 - 150, 26)
	hud_stars.position = Vector2(col_r - 164, safe_top + 92)
	hud_stars.size = Vector2(150, 50)
	for b in [bar_look, bar_pour]:
		b.position = Vector2(col_l + 16, safe_bottom - 116)
		b.size = Vector2(w - 32, 104)
	stats_label.position = Vector2(col_l + 20, safe_top + 140)
	banner.position = Vector2(col_l, 520)
	banner.size = Vector2(w, 200)
	_place_result()
	pause_box.position = Vector2(left_x, top_y)
	pause_box.size = Vector2(right_x - left_x, bottom_y - top_y)


func _icon_button(icon: String, cb: Callable) -> Button:
	return UI.button("", cb, "light", Vector2(84, 84), 36, icon)


# ------------------------------------------------------------------ state

func reset_level(keep_lines := true) -> void:
	state = LOOK
	paused = false
	countdown = COUNTDOWN
	pour_time = 0.0
	calm_time = 0.0
	check_goal = -1
	timed_out = false
	if title_label:
		title_label.text = "%s  %s" % [lv.id, lv.name]
		title_label.add_theme_color_override("font_color", Pal.INK)
	shown_pct = 0.0
	goal_count = 0
	last_goal_count = 0
	flow = 0.0
	gate_anim = 0.0
	hits_so_far = 0
	hud_lit = 0
	hud_pop = [0.0, 0.0, 0.0]
	drops.clear()
	fps_low = 999.0
	last_shown_count = 6
	drawing = false
	if not keep_lines:
		lines.clear()
		ink_used = 0.0
	marker_hit.clear()
	marker_frac.clear()
	marker_pop.clear()
	Levels.reset_movers(g)
	if sim:
		sim.gravity_px = Levels.GRAVITY
	key_frac.clear()
	door_anim.clear()
	for k in g.keys.size():
		g.door_open[k] = false
		key_frac.append(0.0)
		door_anim.append(0.0)
	cup_anim.clear()
	for k in g.cups.size():
		g.cup_open[k] = false
		cup_anim.append(0.0)
	for m in g.markers:
		marker_hit.append(false)
		marker_frac.append(0.0)
		marker_pop.append(0.0)
	if sim:
		sim.paused = false
		Levels.fill_tanks(sim, g)
		sim.set_markers(PackedVector2Array(), PackedFloat32Array())
	_push_segments()
	_set_world_view(false, true)
	_update_bars()
	if result_box:
		result_box.visible = false
	if pause_box:
		pause_box.visible = false
	Sfx.loop_level("pour_loop", 0.0)
	Sfx.loop_level("pencil_loop", 0.0)
	_refresh_hud_text()


func _refresh_hud_text() -> void:
	var looking := state == LOOK or state == COUNT
	var hint: String = lv.get("hint", "")
	hint_label.text = hint
	hint_label.visible = looking and hint != ""
	title_label.visible = not hint_label.visible
	pct_label.text = "%d%%" % int(round(shown_pct))


func _update_bars() -> void:
	bar_look.visible = state == LOOK or state == COUNT
	bar_pour.visible = state == POUR
	undo_btn.disabled = lines.is_empty()
	clear_btn.disabled = lines.is_empty()
	start_btn.text = "Start" if state == LOOK else "Go now"
	start_btn.get_node("Icon").queue_redraw()


func _push_segments() -> void:
	if sim:
		seg_base = Levels.static_segments(g, lines, state == POUR or state == DONE)
		var s := Levels.add_movers(g, seg_base)
		sim.set_segments(s[0], s[1])
	front.queue_redraw()
	back.queue_redraw()


func _press_start() -> void:
	if state == LOOK:
		_begin_countdown()
	elif state == COUNT:
		_open_gate()


func _begin_countdown() -> void:
	if state != LOOK:
		return
	state = COUNT
	countdown = COUNTDOWN
	last_shown_count = 6
	_update_bars()


func _open_gate() -> void:
	if state == POUR or state == DONE:
		return
	_end_stroke()
	state = POUR
	pour_time = 0.0
	_push_segments()
	if sim:
		var mk: Array = Levels.sim_markers(g)
		sim.set_markers(mk[0], mk[1])
	Sfx.play("clunk")
	Sfx.play("splash", 0.0, -4.0)
	Sfx.buzz(30)
	shake = 0.0 if SaveData.reduce_motion else 0.25
	_update_bars()
	_refresh_hud_text()


## Tools only: skip straight to the pour.
func start_pour_now() -> void:
	_open_gate()


func _retry() -> void:
	reset_level(true)


func _undo() -> void:
	if lines.is_empty() or not (state == LOOK or state == COUNT):
		return
	var l: PackedVector2Array = lines.pop_back()
	ink_used = maxf(0.0, ink_used - Levels.line_length(l))
	drawing = false
	_push_segments()
	_update_bars()


func _clear_lines() -> void:
	if not (state == LOOK or state == COUNT):
		return
	lines.clear()
	ink_used = 0.0
	drawing = false
	_push_segments()
	_update_bars()


# ------------------------------------------------------------------ drawing input

func _unhandled_input(event: InputEvent) -> void:
	if paused or not (state == LOOK or state == COUNT):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = world.make_input_local(event).position
		if event.pressed:
			if p.y < 0 or p.y > Levels.PLAY_H or p.x < 0 or p.x > Levels.W:
				return
			if state == LOOK:
				_begin_countdown()
			if ink_used >= g.ink - 1.0:
				ink_shake = 0.4
				return
			drawing = true
			smooth_pt = p
			pen_pt = p
			pen_on = false
			tapped_line = -1
			if _in_nodraw(p):
				# Starting inside a blocked area: no line and no ink until the finger leaves it.
				ink_shake = 0.2
			else:
				lines.append(PackedVector2Array([p]))
				pen_on = true
				tapped_line = lines.size() - 1
				_push_segments()
			_update_bars()
		else:
			_end_stroke()
	elif event is InputEventMouseMotion and drawing:
		var raw: Vector2 = world.make_input_local(event).position
		raw.x = clampf(raw.x, 2, Levels.W - 2)
		raw.y = clampf(raw.y, 2, Levels.PLAY_H - 4)
		smooth_pt = smooth_pt.lerp(raw, SMOOTH)
		_pen_to(smooth_pt)


## Follows the finger. The line is laid only where drawing is allowed: when the
## finger crosses the start tank or a striped zone, the line stops at its edge
## (no ink is used inside) and a new line starts where the finger comes out.
func _pen_to(p: Vector2) -> void:
	var from := pen_pt
	if pen_on:
		var line := lines[lines.size() - 1]
		from = line[line.size() - 1]
		if p.distance_to(from) < MIN_SEG:
			return
	var n := int(from.distance_to(p) / 4.0) + 1
	var prev := from
	var changed := false
	for i in range(1, n + 1):
		var q := from.lerp(p, float(i) / n)
		var ok := not _in_nodraw(q)
		if pen_on and not ok:
			# Stop at the edge of the blocked area.
			if not _append_point(prev):
				return
			_close_run()
			ink_shake = maxf(ink_shake, 0.2)
			changed = true
		elif not pen_on and ok:
			# Out again: a new line starts here.
			lines.append(PackedVector2Array([q]))
			pen_on = true
			changed = true
		prev = q
	pen_pt = p
	if pen_on:
		var line := lines[lines.size() - 1]
		if line[line.size() - 1].distance_to(p) > 1.0:
			_append_point(p)
			changed = true
	if changed:
		_push_segments()
		_update_bars()


## Adds a point to the current line, paying ink for it. Returns false when the
## ink runs out (the stroke then ends).
func _append_point(p: Vector2) -> bool:
	var line := lines[lines.size() - 1]
	var last := line[line.size() - 1]
	var d := p.distance_to(last)
	if d < 0.5:
		return true
	var left: float = g.ink - ink_used
	if left <= 0.5:
		drawing = false
		pen_on = false
		ink_shake = 0.4
		return false
	if d > left:
		p = last + (p - last) * (left / d)
		d = left
	line.append(p)
	lines[lines.size() - 1] = line
	ink_used += d
	pencil_speed = 1.0
	if g.ink - ink_used < g.ink * 0.15:
		ink_shake = maxf(ink_shake, 0.12)
	return true


## Ends the current run of line (at a blocked area). A run that never got past
## its first point is dropped, so it costs nothing.
func _close_run() -> void:
	pen_on = false
	var line := lines[lines.size() - 1]
	if line.size() < 2:
		lines.pop_back()


func _end_stroke() -> void:
	if drawing and pen_on and lines.size() > 0:
		var line := lines[lines.size() - 1]
		if line.size() == 1:
			if tapped_line == lines.size() - 1:
				# A tap makes a dot; keep it (it costs a little ink).
				ink_used += 4.0
			else:
				lines.pop_back()
				_push_segments()
		else:
			_reach_edge(line)
	drawing = false
	pen_on = false
	Sfx.loop_level("pencil_loop", 0.0)
	_update_bars()


## Phones often lose the last bit of a drag near the screen edge (the edge is
## kept for the system's back gesture). If a stroke was heading for a side edge
## and stopped close to it, carry it on to the edge so it seals there.
func _reach_edge(line: PackedVector2Array) -> void:
	var a := line[line.size() - 2]
	var b := line[line.size() - 1]
	var dir := (b - a).normalized()
	if absf(dir.x) < 0.35:
		return
	var edge_x := Levels.W if dir.x > 0.0 else 0.0
	var gap := absf(edge_x - b.x)
	if gap > 140.0 or gap < Levels.EDGE_SNAP:
		return
	var end := b + dir * (gap / absf(dir.x))
	end.x = clampf(end.x, 2.0, Levels.W - 2.0)
	end.y = clampf(end.y, 2.0, Levels.PLAY_H - 4.0)
	var d := b.distance_to(end)
	if d > g.ink - ink_used or _segment_hits_nodraw(b, end):
		return
	line.append(end)
	lines[lines.size() - 1] = line
	ink_used += d
	_push_segments()


func _in_nodraw(p: Vector2) -> bool:
	return Levels.blocked_point(g, p)


func _segment_hits_nodraw(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 4.0) + 1
	for i in n + 1:
		if _in_nodraw(a.lerp(b, float(i) / n)):
			return true
	return false


# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	if paused:
		return
	ink_shake = maxf(0.0, ink_shake - delta)
	shake = maxf(0.0, shake - delta)
	bubble_pop = maxf(0.0, bubble_pop - delta * 3.0)
	star_pill_bump = maxf(0.0, star_pill_bump - delta * 3.0)
	pencil_speed = maxf(0.0, pencil_speed - delta * 6.0)
	if drawing:
		Sfx.loop_level("pencil_loop", 0.5 * pencil_speed)
	for i in marker_pop.size():
		marker_pop[i] = maxf(0.0, marker_pop[i] - delta * 2.5)

	match state:
		COUNT:
			countdown -= delta
			var shown := ceili(countdown)
			if shown < last_shown_count and shown >= 1:
				last_shown_count = shown
				bubble_pop = 1.0
				Sfx.play("tick_last" if shown == 1 else "tick")
			if countdown <= 0.0:
				_open_gate()
		POUR, DONE:
			gate_anim = minf(1.0, gate_anim + delta * 5.0)
			_track_water(delta)
	if state == POUR:
		_move_parts(delta)
		# The pour timer runs on the water's own clock, so a slow phone (or a
		# dropped frame) never cuts a pour short.
		pour_time += sim.get_last_substeps() / 60.0 if sim else delta
		_check_finished(delta)
		_update_timer()
	if state == DONE:
		result_t += delta
		star_pill.queue_redraw()
		r_stars.queue_redraw()

	_update_drops(delta)
	Mech.advance_wind(g, state == LOOK or state == COUNT, delta)
	if state == POUR:
		world.position.x = sin(Time.get_ticks_msec() * 0.09) * 6.0 * shake if shake > 0.0 else 0.0
	if state == DONE and result_t < 0.6:
		bg.queue_redraw()
	front.queue_redraw()
	if not g.markers.is_empty() or not g.keys.is_empty() or not g.movers.is_empty() or not g.cups.is_empty() or g.tanks.size() > 1 or not g.wind.is_empty():
		back.queue_redraw()
	ink_bar.queue_redraw()
	_update_hud_stars(delta)
	if SaveData.show_stats:
		_update_stats(delta)
	stats_label.visible = SaveData.show_stats


func _track_water(delta: float) -> void:
	if not sim:
		return
	var n: int = g.count
	goal_count = sim.count_in_rect(g.goal)
	var gained := goal_count - last_goal_count
	last_goal_count = goal_count
	flow = lerpf(flow, clampf(gained / 6.0, 0.0, 1.0), minf(1.0, delta * 6.0))
	var pct := 100.0 * goal_count / n
	if state == POUR:
		shown_pct = move_toward(shown_pct, pct, maxf(30.0, absf(pct - shown_pct) * 4.0) * delta)
		pct_label.text = "%d%%" % int(round(shown_pct))
	var fill := clampf(float(goal_count) / n, 0.0, 1.0)
	if state == POUR:
		# Watery sound that gets fuller as the tank fills.
		Sfx.loop_level("pour_loop", flow * (0.35 + 0.5 * fill), 1.1 - 0.2 * fill)
	if state == POUR and gained > 0:
		Sfx.plip()
	# Splash droplets where water lands (capped).
	if gained > 0 and drops.size() < 36:
		var gr: Rect2 = g.goal
		var surf := gr.end.y - 6.0 - (gr.size.y - 10.0) * fill * 0.55
		for k in mini(2, 1 + gained / 10):
			var x := randf_range(gr.position.x + 20, gr.end.x - 20)
			drops.append([Vector2(x, surf), Vector2(randf_range(-90, 90), randf_range(-260, -120)), 0.5])
	# Markers
	var counts: PackedInt32Array = sim.get_marker_counts()
	_update_keys(counts)
	for i in g.markers.size():
		marker_frac[i] = clampf(counts[i] / (n * Levels.MARKER_NEED), 0.0, 1.0)
		if not marker_hit[i] and marker_frac[i] >= 1.0:
			marker_hit[i] = true
			marker_pop[i] = 1.0
			Sfx.play("chime", [0, 4, 7, 12, 16][mini(hits_so_far, 4)])
			Sfx.duck(0.6, 6.0)
			Sfx.buzz(20)
			hits_so_far += 1


## Moving parts follow the water's own clock (steps simulated since the gate
## opened), so a slow phone sees exactly the same pour, just a little slower.
func _move_parts(delta: float) -> void:
	for k in door_anim.size():
		if g.door_open[k]:
			door_anim[k] = minf(1.0, door_anim[k] + delta * 3.0)
	for k in cup_anim.size():
		if g.cup_open[k]:
			cup_anim[k] = minf(1.0, cup_anim[k] + delta * 3.0)
	if not g.cups.is_empty() and sim and not Levels.update_cups(g, sim).is_empty():
		_push_segments()
		Sfx.play("clunk")
		Sfx.play("chime", 12)
		Sfx.buzz(25)
		shake = 0.0 if SaveData.reduce_motion else 0.15
	if not Levels.has_motion(g) or sim == null or sim.paused:
		return
	var n_steps: int = sim.get_last_substeps()
	g.t += n_steps / 60.0
	for ev in Levels.update_movers(g, sim, n_steps):
		if ev[0] == "tip":
			Sfx.play("clunk")
			Sfx.play("chime", 7)
			Sfx.buzz(25)
			shake = 0.0 if SaveData.reduce_motion else 0.12
		else:
			Sfx.play("clunk")
	var s := Levels.add_movers(g, seg_base)
	sim.set_segments(s[0], s[1])


## Key rings fill as water passes; at 10% their door slides open.
func _update_keys(counts: PackedInt32Array) -> void:
	if g.keys.is_empty():
		return
	var base: int = g.markers.size()
	for k in g.keys.size():
		if base + k < counts.size():
			key_frac[k] = clampf(counts[base + k] / (g.count * Levels.MARKER_NEED), 0.0, 1.0)
	var opened := Levels.update_doors(g, counts)
	if opened.is_empty():
		return
	_push_segments()
	Sfx.play("clunk")
	Sfx.play("chime", 7)
	Sfx.buzz(25)
	shake = 0.0 if SaveData.reduce_motion else 0.15


func _check_finished(delta: float) -> void:
	check_timer += delta
	if check_timer < 0.25:
		return
	check_timer = 0.0
	var tank_empty: bool = sim == null or Levels.in_tanks(sim, g) == 0
	var still: bool = sim == null or sim.get_average_speed() < 0.25
	# Only score once no more water is reaching the goal, so the last trickle
	# down a long ramp still counts.
	var goal_steady := goal_count == check_goal
	check_goal = goal_count
	if tank_empty and still and goal_steady and not Levels.parts_busy(g):
		calm_time += 0.25
	else:
		calm_time = 0.0
	if calm_time >= Levels.calm_needed(g) or pour_time > POUR_MAX:
		_finish()


## Shows "Time left" for the last seconds of a long pour, so the cut-off is never a surprise.
func _update_timer() -> void:
	var left := POUR_MAX - pour_time
	if left <= TIME_WARN and state == POUR:
		title_label.text = "Time left  %d" % maxi(0, ceili(left))
		title_label.add_theme_color_override("font_color", Pal.LINE if left <= 5.0 else Pal.INK)
	elif title_label.text.begins_with("Time"):
		title_label.text = "%s  %s" % [lv.id, lv.name]
		title_label.add_theme_color_override("font_color", Pal.INK)


func _update_drops(delta: float) -> void:
	var i := 0
	while i < drops.size():
		var d: Array = drops[i]
		d[1].y += 900.0 * delta
		d[0] += d[1] * delta
		d[2] -= delta
		if d[2] <= 0.0:
			drops.remove_at(i)
		else:
			i += 1


func _update_stats(delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if state == POUR and pour_time > 1.0:
		fps_low = minf(fps_low, fps)
	stats_label.text = "FPS %d (low %s)  %d water  %.2f ms" % [
		fps, "-" if fps_low > 998 else str(int(fps_low)), g.count, sim.get_last_step_ms() if sim else 0.0]


# ------------------------------------------------------------------ result

func _finish() -> void:
	state = DONE
	result_t = 0.0
	timed_out = pour_time > POUR_MAX
	# Freeze the water so the picture shows exactly what was counted.
	if sim:
		sim.paused = true
	Sfx.loop_level("pour_loop", 0.0)
	result_pct = 100.0 * goal_count / g.count
	# Round the shown score the same way it is judged.
	result_pct = floorf(result_pct * 10.0) / 10.0
	var markers_ok := not marker_hit.has(false)
	result_stars = Levels.stars_for(g, result_pct, markers_ok)
	var prev := SaveData.stars_of(lv.id)
	var total_before := SaveData.total_stars()
	prev_best = SaveData.best_of(lv.id)
	prev_ink = SaveData.ink_of(lv.id)
	SaveData.record(lv.id, result_stars, result_pct)
	ink_pct = 100.0 * ink_used / g.ink
	new_ink_best = result_pct >= 99.95 and SaveData.record_ink(lv.id, ink_pct)
	_update_bars()
	_set_world_view(true)
	_show_result(markers_ok, prev, total_before)


func _set_world_view(result: bool, instant := false) -> void:
	var target_scale := Vector2.ONE
	var target_pos := Vector2.ZERO
	if result:
		target_scale = Vector2(RESULT_SCALE, RESULT_SCALE)
		target_pos = Vector2((720.0 - 720.0 * RESULT_SCALE) * 0.5, safe_top + 26.0)
	if instant:
		world.scale = target_scale
		world.position = target_pos
	else:
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(world, "scale", target_scale, 0.45)
		tw.tween_property(world, "position", target_pos, 0.45)
	for n in [hint_label, title_label, pct_label, ink_bar, hud_stars, ui.get_node("PauseBtn")]:
		n.visible = not result
	if not result:
		_refresh_hud_text()
	bg.queue_redraw()


var r_pct: Label
var r_msg: Label
var r_sub: Label
var r_stars: Control
var r_next: Button
var r_retry: Button
var r_levels: Button
var r_save: Button
var r_star_t := [0.0, 0.0, 0.0]
var r_best: Label
var r_level: Label
## Water left outside the goal at the end. Single stray drops are too thin for
## the water shader to show, so they are drawn as dots on the result screen.
var stray: PackedVector2Array = PackedVector2Array()
var timed_out := false
var prev_best := -1.0
var prev_ink := -1.0
var ink_pct := 0.0
var new_ink_best := false


func _build_result() -> void:
	result_box = Control.new()
	result_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_box.visible = false
	ui.add_child(result_box)

	r_pct = UI.label("0%", 104, Pal.INK)
	result_box.add_child(r_pct)
	r_stars = Control.new()
	r_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_stars.draw.connect(_draw_result_stars)
	result_box.add_child(r_stars)
	r_msg = UI.label("", 46, Pal.INK)
	result_box.add_child(r_msg)
	r_sub = UI.label("", 28, Pal.INK_SOFT)
	result_box.add_child(r_sub)
	r_best = UI.label("", 28, Pal.INK)
	result_box.add_child(r_best)
	r_level = UI.label("", 26, Pal.INK)
	r_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	result_box.add_child(r_level)
	r_retry = UI.button("Retry", _retry, "light", Vector2(0, 112), 42, "retry")
	r_next = UI.button("Next", _next_level, "ink", Vector2(0, 112), 44, "next")
	r_levels = UI.button("Levels", func(): go_levels.emit(), "light", Vector2(0, 84), 32, "levels")
	r_save = UI.button("Save picture", _save_picture, "light", Vector2(0, 84), 32, "picture")
	for b in [r_retry, r_next, r_levels, r_save]:
		result_box.add_child(b)

	star_pill = Control.new()
	star_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_pill.draw.connect(_draw_star_pill)
	result_box.add_child(star_pill)


func _place_result() -> void:
	var w := right_x - left_x
	var card_bottom := safe_top + 26.0 + Levels.PLAY_H * RESULT_SCALE
	var y := card_bottom + 6.0
	var room := safe_bottom - y
	result_box.position = Vector2(left_x, 0)
	result_box.size = Vector2(w, bottom_y)
	var cx := w * 0.5
	# Squeeze vertically on short screens.
	var k := clampf(room / 680.0, 0.72, 1.0)
	# Centre the score block in the space above the buttons.
	var by_top := safe_bottom - 112 - 16 - 84 - 14
	y += maxf(0.0, (by_top - y - 320 * k) * 0.5 - 10)
	r_pct.position = Vector2(0, y)
	r_pct.size = Vector2(w, 120 * k)
	r_stars.position = Vector2(cx - 180, y + 118 * k)
	r_stars.size = Vector2(360, 96 * k)
	r_msg.position = Vector2(0, y + 214 * k)
	r_msg.size = Vector2(w, 60 * k)
	r_sub.position = Vector2(0, y + 268 * k)
	r_sub.size = Vector2(w, 44 * k)
	r_best.position = Vector2(cx - 270, y + 318 * k)
	r_best.size = Vector2(540, 50)
	r_best.pivot_offset = r_best.size * 0.5
	var bw := minf(col_r - col_l - 48, 660.0)
	var bx := (w - bw) * 0.5
	var by := safe_bottom - 112 - 16 - 84 - 14
	r_retry.position = Vector2(bx, by)
	r_retry.size = Vector2(bw * 0.38, 112)
	r_next.position = Vector2(bx + bw * 0.38 + 14, by)
	r_next.size = Vector2(bw * 0.62 - 14, 112)
	var by2 := by + 112 + 14
	r_levels.position = Vector2(bx, by2)
	r_save.position = Vector2(bx + bw * 0.5 + 7, by2)
	r_levels.size = Vector2(bw * 0.5 - 7, 84)
	r_save.size = Vector2(bw * 0.5 - 7, 84)
	if not r_save.visible:
		r_levels.size.x = bw
	# Keep the star count and level name beside the picture, not at the far
	# edges of a wide screen.
	star_pill.position = Vector2(col_r - left_x - 24 - 150, card_bottom + 22)
	star_pill.size = Vector2(150, 64)
	# Which world and level this was, top left under the picture.
	r_level.position = Vector2(col_l - left_x + 24, card_bottom + 14)
	r_level.size = Vector2(240, 80)


func _show_result(markers_ok: bool, prev_stars: int, total_before: int) -> void:
	result_box.visible = true
	r_save.visible = OS.has_feature("web")
	_place_result()
	var passed := result_stars > 0
	var has_next := level_index + 1 < Levels.count()
	r_next.text = "Next" if has_next else "Levels"
	r_next.get_node("Icon").queue_redraw()
	r_next.disabled = has_next and not SaveData.is_unlocked(level_index + 1)
	star_pill_count = total_before
	r_star_t = [-1.0, -1.0, -1.0]
	var missing := 100.0 - result_pct
	var world_name: String = Levels.WORLDS[Levels.world_of(level_index)]["name"]
	r_level.text = "%s %s\n%s" % [world_name, lv.id, lv.name]
	_update_stray()
	var lost: int = g.count - goal_count
	# Music steps back so the result sounds and stars come through.
	Sfx.duck(3.0, 12.0)
	if timed_out and not passed:
		r_msg.text = "Time's up"
		r_sub.text = "Water must reach the goal within %d seconds" % int(POUR_MAX)
		Sfx.play("fail", 0.0, -2.0)
	elif not passed:
		r_msg.text = "Not quite"
		if not markers_ok:
			r_sub.text = "Every gold ring needs water through it"
		else:
			r_sub.text = "Get %d%% in the goal to pass" % int(g.stars[0])
		Sfx.play("fail", 0.0, -2.0)
	elif result_pct >= 99.95:
		r_msg.text = "Perfect pour!"
		r_sub.text = "Every last drop"
		Sfx.play("fanfare")
		for k in 16:
			var gr: Rect2 = g.goal
			drops.append([Vector2(randf_range(gr.position.x, gr.end.x), gr.position.y + 40), Vector2(randf_range(-220, 220), randf_range(-620, -300)), 0.9])
	elif result_pct >= 85.0:
		r_msg.text = "Almost!"
		if lost <= 30:
			r_sub.text = "%d drop%s splashed out (%s%%)" % [lost, "" if lost == 1 else "s", _fmt_pct(missing)]
		else:
			r_sub.text = "Only %s%% missed" % _fmt_pct(missing)
		Sfx.play("so_close")
	else:
		r_msg.text = "Level clear"
		r_sub.text = "%s%% missed. Can you save more?" % _fmt_pct(missing)
		Sfx.play("clear")
	# Score counts up, then stars pop in one by one.
	r_pct.text = "0%"
	var tw := create_tween()
	tw.tween_method(func(v: float): r_pct.text = "%d%%" % int(v), 0.0, floorf(result_pct), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): r_pct.text = _score_text(result_pct))
	_show_best()
	for i in 3:
		if i < result_stars:
			tw.tween_callback(_pop_star.bind(i, i >= prev_stars))
			tw.tween_interval(0.28)
	if result_stars == 3:
		tw.tween_callback(_celebrate.bind(result_pct >= 99.95))
	r_msg.pivot_offset = Vector2(r_msg.size.x * 0.5, 30)
	r_msg.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(r_msg, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Finds water outside the goal so stray drops can be shown as dots.
func _update_stray() -> void:
	stray.clear()
	if not sim or state != DONE:
		return
	var gr: Rect2 = g.goal
	var pos: PackedVector2Array = sim.get_positions()
	for p in pos:
		if not gr.has_point(p):
			stray.append(p)
			if stray.size() >= 200:
				break
	if stray.size() >= 200:
		stray.clear()  # lots of water outside: the water picture already shows it


## Scores show one decimal (97.4%) so small improvements count.
func _score_text(v: float) -> String:
	if v >= 99.95:
		return "100%"
	return "%.1f%%" % v


## Personal best line: "New best!" in a gold pill, or the best so far.
func _show_best() -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(25)
	sb.anti_aliasing = true
	if result_pct >= 99.95:
		# At 100% the chase is using less ink.
		if new_ink_best and prev_ink >= 0.0:
			r_best.text = "Least ink yet!  %d%% used" % roundi(ink_pct)
			sb.bg_color = Pal.GOLD
		elif new_ink_best:
			r_best.text = "Used %d%% ink. Try with less!" % roundi(ink_pct)
			sb.bg_color = Color(Pal.INK, 0.08)
		else:
			r_best.text = "%d%% ink used  ·  your least %d%%" % [roundi(ink_pct), roundi(prev_ink)]
			sb.bg_color = Color(Pal.INK, 0.08)
		r_best.add_theme_stylebox_override("normal", sb)
		if new_ink_best and prev_ink >= 0.0:
			_pop_best()
		return
	if result_pct > prev_best + 0.05 and prev_best >= 0.0:
		r_best.text = "New best!  was %s" % _score_text(prev_best)
		sb.bg_color = Pal.GOLD
		_pop_best()
	elif prev_best < 0.0:
		r_best.text = "First try"
		sb.bg_color = Color(Pal.INK, 0.08)
	else:
		r_best.text = "Your best  %s" % _score_text(maxf(prev_best, result_pct))
		sb.bg_color = Color(Pal.INK, 0.08)
	r_best.add_theme_stylebox_override("normal", sb)


func _pop_best() -> void:
	r_best.scale = Vector2(0.5, 0.5)
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(r_best, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(func(): Sfx.play("chime", 12, -6.0))


func _fmt_pct(v: float) -> String:
	# One decimal, matching the score (98.6% scored = 1.4% missed).
	if v < 10.0:
		return "%.1f" % maxf(v, 0.1)
	return str(int(round(v)))


func _pop_star(i: int, is_new: bool) -> void:
	r_star_t[i] = 0.0
	Sfx.play("star", [0, 4, 7][i])
	Sfx.buzz(15)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		r_star_t[i] = v
		r_stars.queue_redraw(), 0.0, 1.0, 0.35)
	if is_new:
		# New stars fly up into the star counter.
		var fly := Node2D.new()
		var start := r_stars.position + Vector2(60 + i * 120, 48)
		fly.position = start
		fly.draw.connect(func(): UI.draw_star(fly, Vector2.ZERO, 30, true))
		result_box.add_child(fly)
		var end := star_pill.position + Vector2(36, 32)
		var ft := create_tween()
		ft.tween_interval(0.35)
		ft.tween_property(fly, "position", end, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ft.parallel().tween_property(fly, "scale", Vector2(0.6, 0.6), 0.45)
		ft.tween_callback(func():
			fly.queue_free()
			star_pill_count += 1
			star_pill_bump = 1.0
			Sfx.play("plip", 7 + i * 2)
			star_pill.queue_redraw())


func _draw_result_stars() -> void:
	for i in 3:
		var c := Vector2(60 + i * 120, 48)
		var t: float = r_star_t[i]
		if t < 0:
			UI.draw_star(r_stars, c, 40, false)
		else:
			var s := 1.0 + 0.45 * sin(clampf(t, 0, 1) * PI)
			UI.draw_star(r_stars, c, 40 * s, true)


func _draw_star_pill() -> void:
	var s := star_pill.size
	var r := Rect2(Vector2.ZERO, s)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.WHITE
	sb.set_corner_radius_all(32)
	sb.set_border_width_all(4)
	sb.border_color = Pal.INK
	sb.anti_aliasing = true
	star_pill.draw_style_box(sb, r)
	UI.draw_star(star_pill, Vector2(36, s.y * 0.5), 20 + 6 * star_pill_bump, true)
	star_pill.draw_string(Pal.get_font(), Vector2(66, s.y * 0.5 + 13), str(star_pill_count), HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Pal.INK)


func _next_level() -> void:
	if level_index + 1 < Levels.count():
		go_level.emit(level_index + 1)
	else:
		go_levels.emit()


func _save_picture() -> void:
	if not OS.has_feature("web"):
		return
	var img := get_viewport().get_texture().get_image()
	JavaScriptBridge.download_buffer(img.save_png_to_buffer(), "drawn-to-water-%s.png" % lv.id, "image/png")


# ------------------------------------------------------------------ pause

func _build_pause() -> void:
	pause_box = Control.new()
	pause_box.visible = false
	pause_box.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(pause_box)
	var shade := ColorRect.new()
	shade.color = Color(Pal.BG2, 0.92)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_box.add_child(shade)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(480, 0)
	col.position = Vector2(-240, -360)
	pause_box.add_child(col)
	col.add_child(UI.label("Paused", 64))
	col.add_child(UI.button("Resume", _close_pause, "ink", Vector2(0, 104), 40, "play"))
	col.add_child(UI.button("Restart level", func():
		_close_pause()
		reset_level(false), "light", Vector2(0, 104), 40, "retry"))
	col.add_child(UI.button("Levels", func(): go_levels.emit(), "light", Vector2(0, 104), 40, "levels"))
	# Quick switches as one row of icon buttons; a slash means off.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var quick := [
		["music", func(): return SaveData.music_on, func():
			SaveData.music_on = not SaveData.music_on
			Sfx.update_music()],
		["sound", func(): return SaveData.sfx_on, func(): SaveData.sfx_on = not SaveData.sfx_on],
		["vibrate", func(): return SaveData.vibrate_on, func(): SaveData.vibrate_on = not SaveData.vibrate_on],
	]
	for q in quick:
		var getter: Callable = q[1]
		var toggler: Callable = q[2]
		var qb := UI.button("", func(): pass, "light", Vector2(150, 104), 44, q[0])
		qb.set_meta("off", not getter.call())
		qb.pressed.connect(func():
			toggler.call()
			SaveData.save()
			qb.set_meta("off", not getter.call())
			qb.get_node("Icon").queue_redraw())
		row.add_child(qb)
	var style_b := UI.button(Sfx.style_label(), func(): pass, "light", Vector2(0, 104), 36, "style")
	style_btn = style_b
	style_b.pressed.connect(func():
		Sfx.next_style()
		style_b.text = Sfx.style_label()
		style_b.get_node("Icon").queue_redraw())
	col.add_child(style_b)


func _open_pause() -> void:
	paused = true
	drawing = false
	if sim:
		sim.paused = true
	Sfx.loop_level("pour_loop", 0.0)
	Sfx.loop_level("pencil_loop", 0.0)
	pause_box.visible = true
	Sfx.reset_shown()
	style_btn.text = Sfx.style_label()
	style_btn.get_node("Icon").queue_redraw()


func _close_pause() -> void:
	paused = false
	if sim and state != DONE:
		sim.paused = false
	pause_box.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == LOOK or state == COUNT or state == POUR:
			if pause_box and not paused:
				_open_pause()


# ------------------------------------------------------------------ level banner

func _show_level_banner() -> void:
	banner.text = "%s\n%s" % [lv.id, lv.name]
	banner.modulate.a = 1.0
	banner.pivot_offset = Vector2(banner.size.x * 0.5, 100)
	banner.scale = Vector2(0.7, 0.7)
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.8)
	tw.tween_property(banner, "modulate:a", 0.0, 0.3)


# ------------------------------------------------------------------ drawing

func _draw_bg() -> void:
	var r := Rect2(left_x, top_y, right_x - left_x, bottom_y - top_y)
	var world_def: Dictionary = Levels.WORLDS[Levels.world_of(level_index)]
	var c0: Color = world_def.bg
	var c1: Color = world_def.bg2
	if state == DONE:
		bg.draw_rect(r, c1)
		var card := Rect2(world.position, Vector2(720, Levels.PLAY_H) * RESULT_SCALE).grow(8)
		var sb := StyleBoxFlat.new()
		sb.bg_color = c0
		sb.set_corner_radius_all(26)
		sb.set_border_width_all(5)
		sb.border_color = Pal.INK
		sb.anti_aliasing = true
		bg.draw_style_box(sb, card)
		return
	# Each world has its own scene, drawn in its two background tones.
	Scenery.draw(bg, Levels.world_of(level_index), r, c0, c1)
	_draw_bounds()


## The play area's edges are solid: water stops there. Wherever the screen shows
## more than the play area (below the floor, or beside it on wide screens), that
## space is hatched and the edge is drawn as a wall, so it's never invisible.
func _draw_bounds() -> void:
	var W := Levels.W
	var H := Levels.PLAY_H
	var r := Levels.WALL_R
	if bottom_y > H + 2.0:
		var band := Rect2(left_x, H, right_x - left_x, bottom_y - H)
		_hatch(bg, band)
		UI.draw_capsule(bg, Vector2(0, H + r), Vector2(W, H + r), r, Pal.INK)
	if left_x < -2.0:
		_hatch(bg, Rect2(left_x, 0, -left_x, H))
		UI.draw_capsule(bg, Vector2(-r, 0), Vector2(-r, H + r), r, Pal.INK)
	if right_x > W + 2.0:
		_hatch(bg, Rect2(W, 0, right_x - W, H))
		UI.draw_capsule(bg, Vector2(W + r, 0), Vector2(W + r, H + r), r, Pal.INK)


func _hatch(ci: CanvasItem, rz: Rect2) -> void:
	ci.draw_rect(rz, Color(Pal.INK, 0.06))
	var step := 26.0
	var t := -rz.size.y
	while t < rz.size.x:
		var a := Vector2(rz.position.x + t, rz.end.y)
		var b := Vector2(rz.position.x + t + rz.size.y, rz.position.y)
		if a.x < rz.position.x:
			a = Vector2(rz.position.x, rz.end.y - (rz.position.x - a.x))
		if b.x > rz.end.x:
			b = Vector2(rz.end.x, rz.position.y + (b.x - rz.end.x))
		ci.draw_line(a, b, Color(Pal.INK, 0.12), 4.0, true)
		t += step


func _draw_back() -> void:
	# Tank glass
	back.draw_colored_polygon(g.tank_poly, Pal.GLASS)
	var gr: Rect2 = g.goal
	back.draw_rect(gr, Pal.GLASS)
	# Goal label + fill marks
	var gc := Vector2(gr.get_center().x, gr.position.y - 26)
	back.draw_string(Pal.get_font(), Vector2(gr.position.x, gc.y + 4), "GOAL", HORIZONTAL_ALIGNMENT_CENTER, gr.size.x, 30, Color(Pal.INK, 0.7))
	# Little arrows either side point into the tank.
	for side in [-1.0, 1.0]:
		var ac := gc + Vector2(side * 66, -6)
		back.draw_polyline(PackedVector2Array([ac + Vector2(-9, -5), ac + Vector2(0, 5), ac + Vector2(9, -5)]), Color(Pal.INK, 0.5), 5.0, true)
	# No-draw zones: hatched (never colour alone)
	for z in g.nodraw:
		var rz: Rect2 = z
		back.draw_rect(rz, Color(Pal.INK, 0.05))
		var step := 26.0
		var t := -rz.size.y
		while t < rz.size.x:
			var a := Vector2(rz.position.x + t, rz.end.y)
			var b := Vector2(rz.position.x + t + rz.size.y, rz.position.y)
			# clip the diagonal to the rect
			var p0 := a
			var p1 := b
			if p0.x < rz.position.x:
				p0 = Vector2(rz.position.x, rz.end.y - (rz.position.x - a.x))
			if p1.x > rz.end.x:
				p1 = Vector2(rz.end.x, rz.position.y + (b.x - rz.end.x))
			back.draw_line(p0, p1, Color(Pal.INK, 0.22), 5.0, true)
			t += step
		back.draw_rect(rz, Color(Pal.INK, 0.4), false, 3.0, true)
	# Markers (drawn behind the water so they never hide it): gold rings that fill as water passes, then show a tick
	for i in g.markers.size():
		var c: Vector2 = g.markers[i]
		var r := Levels.MARKER_R * (1.0 + 0.3 * marker_pop[i] if i < marker_pop.size() else 1.0)
		if i < marker_hit.size() and marker_hit[i]:
			back.draw_circle(c, r, Pal.GOLD, true, -1.0, true)
			back.draw_circle(c, r, Pal.INK, false, 4.0, true)
			back.draw_polyline(PackedVector2Array([c + Vector2(-15, 1), c + Vector2(-4, 12), c + Vector2(16, -11)]), Pal.INK, 7.0, true)
		else:
			back.draw_circle(c, r, Pal.GOLD, false, 7.0, true)
			if state == LOOK or state == COUNT:
				# Before the pour, unfilled rings send out a soft pulse so they're easy to spot.
				var ph := fmod(Time.get_ticks_msec() / 1000.0 + i * 0.4, 1.6) / 1.6
				back.draw_circle(c, r + 6 + 30 * ph, Color(Pal.GOLD, 0.8 * (1.0 - ph)), false, 5.0, true)
			var f: float = marker_frac[i] if i < marker_frac.size() else 0.0
			if f > 0.0:
				back.draw_arc(c, r - 12, -PI / 2, -PI / 2 + TAU * f, 32, Pal.GOLD, 10.0, true)
	Mech.draw_back(back, g, state == LOOK or state == COUNT, key_frac, Time.get_ticks_msec() / 1000.0)
	# Tutorial guide: dashed line showing where to draw
	if (state == LOOK or state == COUNT) and lines.is_empty():
		for gl in lv.get("guide", []):
			var pts := PackedVector2Array(gl)
			for i in range(pts.size() - 1):
				back.draw_dashed_line(pts[i], pts[i + 1], Color(Pal.LINE, 0.6), 8.0, 22.0, true, true)


func _draw_front() -> void:
	var gr: Rect2 = g.goal
	# Walls
	for w in g.walls:
		UI.draw_capsule(front, w[0], w[1], Levels.WALL_R, Pal.INK)
	# Gate: slides open into the funnel walls
	var ga: Vector2 = g.gate[0]
	var gb: Vector2 = g.gate[1]
	var gate_col := Pal.INK.lightened(0.4)
	if gate_anim <= 0.0:
		UI.draw_capsule(front, ga, gb, Levels.WALL_R, gate_col)
	elif gate_anim < 1.0:
		var mid := ga.lerp(gb, 0.5)
		var half := (1.0 - gate_anim)
		UI.draw_capsule(front, ga, ga.lerp(mid, half), Levels.WALL_R, gate_col)
		UI.draw_capsule(front, gb, gb.lerp(mid, half), Levels.WALL_R, gate_col)
	for p in g.pegs:
		front.draw_circle(p, Levels.PEG_R, Pal.INK, true, -1.0, true)
	Mech.draw_front(front, g, door_anim, cup_anim, gate_anim)
	# Player's lines with a soft shadow beneath
	for l in lines:
		var sh := PackedVector2Array()
		for p in l:
			sh.append(p + Vector2(0, 6))
		UI.draw_round_polyline(front, sh, Levels.LINE_R + 1, Pal.SHADOW)
	for l in lines:
		UI.draw_round_polyline(front, l, Levels.LINE_R + 1, Pal.LINE)

	# Show the joins where line ends seal to an edge, a wall or another line.
	for sl in Levels.seals(g, lines):
		UI.draw_capsule(front, sl[0], sl[1], Levels.LINE_R + 1, Pal.LINE)
	# Stray drops left outside the goal at the end (too thin to show as water)
	if state == DONE:
		for p in stray:
			front.draw_circle(p, 9.0, Pal.WATER_DEEP, true, -1.0, true)
	# Splash droplets (shrink instead of fading: no see-through effects)
	for d in drops:
		front.draw_circle(d[0], 7.0 * clampf(d[2] / 0.5, 0.2, 1.0), Pal.WATER, true, -1.0, true)
	# Tutorial: a fingertip traces the dashed guide until the player draws.
	if state == LOOK and lines.is_empty() and lv.has("guide") and not paused:
		_draw_finger()
	# Countdown bubble under the gate
	if state == COUNT:
		var c := ga.lerp(gb, 0.5) + Vector2(0, 62)
		var s := 1.0 + 0.35 * bubble_pop
		front.draw_circle(c, 38 * s, Pal.INK, true, -1.0, true)
		var txt := str(maxi(1, ceili(countdown)))
		var fs := int(52 * s)
		front.draw_string(Pal.get_font(), c + Vector2(-60, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, fs, Pal.WHITE)
	# Goal tank outline drawn last so the water sits inside it
	front.draw_line(gr.position + Vector2(-Levels.WALL_R, 0), gr.position + Vector2(Levels.WALL_R + 26, 0), Pal.INK, 4.0, true)
	front.draw_line(Vector2(gr.end.x + Levels.WALL_R, gr.position.y), Vector2(gr.end.x - Levels.WALL_R - 26, gr.position.y), Pal.INK, 4.0, true)


func _draw_ink_bar() -> void:
	var s := ink_bar.size
	var off := Vector2(sin(Time.get_ticks_msec() * 0.07) * 5.0 * minf(ink_shake * 4.0, 1.0), 0)
	var r := Rect2(off, s)
	var frac := clampf(1.0 - ink_used / g.ink, 0.0, 1.0)
	var col := Pal.LINE
	var pouring := state == POUR
	if pouring:
		# Once the gate opens the ink bar becomes the pour timer: it fills up
		# in a blink, then drains while the water flows.
		var time_frac := clampf(1.0 - pour_time / POUR_MAX, 0.0, 1.0)
		frac = lerpf(frac, time_frac, clampf(pour_time / 0.4, 0.0, 1.0))
		col = Pal.WATER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.INK_FAINT
	sb.set_corner_radius_all(int(s.y * 0.5))
	sb.anti_aliasing = true
	ink_bar.draw_style_box(sb, r)
	if frac > 0.0:
		var fill := Rect2(off, Vector2(maxf(s.y, s.x * frac), s.y))
		var sf := sb.duplicate()
		sf.bg_color = col
		ink_bar.draw_style_box(sf, fill)
		if frac < (TIME_WARN / POUR_MAX if pouring else 0.10):
			# Last 10%: ink stripes (not just colour) say "nearly out".
			var x := fill.position.x + 4
			while x < fill.end.x - 6:
				ink_bar.draw_line(Vector2(x, fill.position.y + 4), Vector2(x + 8, fill.end.y - 4), Pal.INK, 3.0, true)
				x += 12
	var sbo := StyleBoxFlat.new()
	sbo.draw_center = false
	sbo.set_border_width_all(3)
	sbo.border_color = Pal.INK
	sbo.set_corner_radius_all(int(s.y * 0.5))
	sbo.anti_aliasing = true
	ink_bar.draw_style_box(sbo, r)
	if pouring:
		# Small stopwatch at the left end, so the bar's new job isn't shown by colour alone.
		var c := r.position + Vector2(s.y * 0.5, s.y * 0.5)
		ink_bar.draw_circle(c, s.y * 0.5 + 6, Pal.WHITE, true, -1.0, true)
		ink_bar.draw_circle(c, s.y * 0.5 + 6, Pal.INK, false, 3.0, true)
		ink_bar.draw_line(c, c + Vector2(0, -8), Pal.INK, 3.0, true)
		ink_bar.draw_line(c, c + Vector2(6, 0), Pal.INK, 3.0, true)
		ink_bar.draw_line(c + Vector2(-4, -s.y * 0.5 - 9), c + Vector2(4, -s.y * 0.5 - 9), Pal.INK, 3.0, true)


# ------------------------------------------------------------------ juice helpers

func _draw_finger() -> void:
	var pts := PackedVector2Array(lv.guide[0])
	var cyc := fmod(Time.get_ticks_msec() / 1000.0, 2.4)
	var k := clampf((cyc - 0.4) / 1.4, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var total := Levels.line_length(pts)
	var want := total * k
	var trail := PackedVector2Array([pts[0]])
	var pos := pts[0]
	for i in range(pts.size() - 1):
		var d := pts[i].distance_to(pts[i + 1])
		if want <= d:
			pos = pts[i].lerp(pts[i + 1], want / maxf(d, 0.001))
			break
		want -= d
		trail.append(pts[i + 1])
		pos = pts[i + 1]
	trail.append(pos)
	var press := 1.0 if cyc > 0.25 and cyc < 1.9 else 0.0
	if press > 0.0 and k > 0.0:
		UI.draw_round_polyline(front, trail, Levels.LINE_R + 1, Color(Pal.LINE, 0.55))
	var r := 24.0 if press > 0.0 else 30.0
	front.draw_circle(pos + Vector2(0, 4), r, Pal.SHADOW, true, -1.0, true)
	front.draw_circle(pos, r, Pal.WHITE, true, -1.0, true)
	front.draw_circle(pos, r, Pal.INK, false, 5.0, true)
	if cyc < 0.4:
		# Ripple as the finger presses down.
		front.draw_circle(pos, r + 30.0 * (cyc / 0.4), Color(Pal.INK, 0.5 * (1.0 - cyc / 0.4)), false, 4.0, true)


func _update_hud_stars(delta: float) -> void:
	for i in 3:
		hud_pop[i] = maxf(0.0, hud_pop[i] - delta * 3.0)
	var lit := 0
	if state == POUR or state == DONE:
		var markers_ok := not marker_hit.has(false)
		if markers_ok:
			for i in 3:
				if shown_pct >= g.stars[i]:
					lit = i + 1
	if lit > hud_lit and state == POUR:
		for i in range(hud_lit, lit):
			hud_pop[i] = 1.0
		Sfx.play("star", [0, 4, 7][lit - 1], -10.0)
	hud_lit = lit
	hud_stars.queue_redraw()


func _draw_hud_stars() -> void:
	for i in 3:
		var c := Vector2(30 + i * 46, 25)
		var r := 19.0 * (1.0 + 0.5 * sin(hud_pop[i] * PI))
		UI.draw_star(hud_stars, c, r, i < hud_lit)


## The 3-star moment: gold stars and water drops burst from the result stars,
## with a gold ring rippling out. A 100% pour gets a bigger burst.
func _celebrate(perfect: bool) -> void:
	var burst := Node2D.new()
	burst.position = r_stars.position + Vector2(180, 48)
	result_box.add_child(burst)
	var parts: Array = []
	var n := 14 if SaveData.reduce_motion else (34 if perfect else 22)
	for k in n:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		var sp := randf_range(380, 820)
		parts.append({"p": Vector2(randf_range(-120, 120), 0), "v": Vector2(cos(a), sin(a)) * sp,
			"r": randf_range(9, 17), "spin": randf_range(-6, 6), "rot": 0.0, "star": k % 3 != 2})
	var t := {"v": 0.0}
	burst.draw.connect(func():
		var life: float = t.v
		if not SaveData.reduce_motion:
			var ring := clampf(life / 0.5, 0.0, 1.0)
			if ring < 1.0:
				burst.draw_circle(Vector2.ZERO, 60 + 260 * ring, Pal.GOLD, false, 12.0 * (1.0 - ring), true)
		for q in parts:
			var sh: float = clampf(1.3 - life / 1.4, 0.0, 1.0)
			if sh <= 0.0:
				continue
			if q.star:
				UI.draw_star(burst, q.p, q.r * sh, true)
			else:
				burst.draw_circle(q.p, q.r * 0.8 * sh, Pal.WATER, true, -1.0, true))
	var tw := create_tween()
	tw.tween_method(func(v: float):
		var dt: float = v - t.v
		t.v = v
		for q in parts:
			q.v.y += 1500.0 * dt
			q.p += q.v * dt
		burst.queue_redraw(), 0.0, 1.8, 1.8)
	tw.tween_callback(burst.queue_free)
	Sfx.play("star", 12, -4.0)
	Sfx.buzz(40)
	# The message gives one extra bounce.
	r_msg.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(r_msg, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
