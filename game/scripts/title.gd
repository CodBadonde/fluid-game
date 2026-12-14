extends Screen
## Title screen: logo, Play (continues at the next unbeaten level), Levels, Settings.

signal play
signal levels

var style_btn: Button
var t := 0.0
var settings: Control
var reset_armed := false

# Title loop (Conor's idea, 13 Dec 2026). The word "Water" is made of real water
# particles from the game's simulation (positions from tools/make_title_word.py),
# held still long enough to read. A hand-drawn coral line sketches itself in, the
# word lets go and all of it drops together, runs down the line into the bucket,
# the bucket drains onto a second line that carries it off the right edge, and
# the word fades back in while the bucket drains: from clear when the plug opens
# to solid once the last of the water has left the screen (Conor, 14 Dec 2026).
# The water layer spans the whole visible width, so on wide screens the water
# never stops at a hard edge.
# The bucket's walls are part of the simulation and drawn in front of the water,
# so water never shows through or over it. Tap the scene to replay.
const TitleWord := preload("res://scripts/title_word.gd")

enum { READ, SKETCH, MELT, POUR, FULL, DRAIN, RETURN }

const WORD_Y := 360.0 # baseline of "Water"
const WORD_SIZE := 170
const BUCKET := Rect2(492, 596, 186, 124)
const PLUG_W := 64.0
const SCENE_H := 1100.0 # water is drawn down to here (behind the buttons)
const READ_T := 1.8
const READ_AGAIN_T := 1.2
const SKETCH_T := 1.2
const MELT_T := 0.45

var sim: Node2D
var water_vp: SubViewport
var water_view: Sprite2D
var word_sim: Node2D # a still copy of the word, faded in while the bucket drains
var word_vp: SubViewport
var word_view: Sprite2D
var scene_w := 720.0 # how far right the water layer reaches (the visible edge)
var fade := 0.0
var front: Node2D
var line_pts := PackedVector2Array()
var drain_pts := PackedVector2Array()
var phase := READ
var phase_t := 0.0
var loops := 0
var still_t := 0.0
var plug := 0.0 # 0 closed .. 1 open
var plug_open := false


func build() -> void:
	var play_btn := UI.button("Play", func(): play.emit(), "ink", Vector2(440, 124), 54, "play")
	play_btn.name = "Play"
	ui.add_child(play_btn)
	var nxt: Dictionary = Levels.get_level(SaveData.next_level())
	var sub := UI.label("Level %s  %s" % [nxt.id, nxt.name], 28, Pal.INK_SOFT)
	sub.name = "Sub"
	ui.add_child(sub)
	var lv_btn := UI.button("Levels", func(): levels.emit(), "light", Vector2(440, 104), 42, "levels")
	lv_btn.name = "Levels"
	ui.add_child(lv_btn)
	var set_btn := UI.button("Settings", _open_settings, "light", Vector2(440, 104), 42, "settings")
	set_btn.name = "Settings"
	ui.add_child(set_btn)
	_build_pour()
	_build_settings()


func _build_pour() -> void:
	line_pts = _hand_line()
	drain_pts = _drain_line()
	water_vp = _water_layer(Vector2i(360, int(SCENE_H * 0.5)))
	water_view = water_vp.get_meta("view")
	# The returning word only needs the top of the scene.
	word_vp = _water_layer(Vector2i(360, int(WORD_Y * 0.5) + 40))
	word_view = word_vp.get_meta("view")
	_show_word(false)
	front = Node2D.new()
	front.draw.connect(_draw_front)
	add_child(front)
	# Keep the buttons on top of the scene.
	move_child(ui, -1)
	if ClassDB.class_exists("FluidSim"):
		sim = Levels.make_sim()
		# Taller than the scene so drained water falls away out of sight.
		sim.world_size = Vector2(900, 1500) # wider than the screen: drained water runs off the right edge
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sim.material = mat
		water_vp.add_child(sim)
		word_sim = Levels.make_sim()
		word_sim.material = mat
		word_sim.paused = true
		word_vp.add_child(word_sim)
		word_sim.set_positions(PackedVector2Array(TitleWord.POINTS))
	_fit_scene()
	_start_loop(READ_T)


## The faded-in word copy only renders while it's on screen.
func _show_word(on: bool) -> void:
	word_view.visible = on
	word_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


## A half-resolution layer that the water draws into, shown through the water shader.
func _water_layer(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(0.5, 0.5))
	var view := Sprite2D.new()
	view.centered = false
	view.texture = vp.get_texture()
	view.scale = Vector2(2, 2)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sm := ShaderMaterial.new()
	sm.shader = load("res://water.gdshader")
	view.material = sm
	add_child(view)
	vp.set_meta("view", view)
	return vp


## Stretch the water layer and the drain line to the visible right edge, so the
## water runs right off the screen on any screen shape.
func _fit_scene() -> void:
	if not water_vp:
		return
	scene_w = maxf(720.0, right_x) + 8.0
	water_vp.size = Vector2i(int(ceil(scene_w * 0.5)), int(SCENE_H * 0.5))
	drain_pts = _drain_line()
	if sim:
		# Room past the edge for drained water to fall away out of sight.
		sim.world_size = Vector2(scene_w + 300.0, 1500)
		_push_walls()


## A slightly wobbly line, like a player drew it: a hook at the high end so
## water can't splash off, then a long slope down to just over the bucket's rim.
func _hand_line() -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(98, 398), Vector2(102, 446)])
	var a := Vector2(112, 458)
	var b := Vector2(512, 580)
	for i in 13:
		var k := i / 12.0
		var p := a.lerp(b, k)
		var wob := 0.0 if i == 0 or i == 12 else sin(k * 17.0 + 0.6) * 4.0 + sin(k * 7.0) * 3.0
		pts.append(p + Vector2(0, wob))
	return pts


## The drain line: from under the bucket's plug, wobbling down and off the right edge
## of the screen (however wide the screen is).
func _drain_line() -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(534, 724), Vector2(538, 754)])
	var a := Vector2(548, 760)
	var end_x := scene_w + 70.0
	# Steep enough that no puddle lingers on it, but it stays inside the water layer.
	var slope := minf(0.4, 280.0 / (end_x - 548))
	var b := Vector2(end_x, 760 + (end_x - 548) * slope)
	var n := maxi(8, int((end_x - 548) / 30.0))
	for i in n + 1:
		var k := i / float(n)
		var wob := 0.0 if i == 0 or i == n else sin(k * 13.0 + 1.3) * 3.5
		pts.append(a.lerp(b, k) + Vector2(0, wob))
	return pts


func _start_loop(read_t: float) -> void:
	phase = READ
	phase_t = -read_t
	still_t = 0.0
	plug = 0.0
	plug_open = false
	fade = 0.0
	_show_word(false)
	if sim:
		sim.set_positions(PackedVector2Array(TitleWord.POINTS))
		sim.paused = true
		_push_walls()


## Walls for the current phase: a hidden tray holds the word's water until it
## melts, the line is solid once sketched, and the bucket's plug opens to drain.
func _push_walls() -> void:
	var pts := PackedVector2Array()
	var radii := PackedFloat32Array()
	var add := func(a: Vector2, b: Vector2, r: float):
		pts.append(a); pts.append(b); radii.append(r)
	var x0 := BUCKET.position.x
	var x1 := BUCKET.end.x
	var y1 := BUCKET.end.y
	add.call(BUCKET.position, Vector2(x0, y1), Levels.WALL_R)
	add.call(Vector2(x1, BUCKET.position.y), Vector2(x1, y1), Levels.WALL_R)
	var mid := (x0 + x1) * 0.5
	add.call(Vector2(x0, y1), Vector2(mid - PLUG_W * 0.5, y1), Levels.WALL_R)
	add.call(Vector2(mid + PLUG_W * 0.5, y1), Vector2(x1, y1), Levels.WALL_R)
	if not plug_open:
		add.call(Vector2(mid - PLUG_W * 0.5, y1), Vector2(mid + PLUG_W * 0.5, y1), Levels.WALL_R)
	for i in line_pts.size() - 1:
		add.call(line_pts[i], line_pts[i + 1], Levels.LINE_R + 1)
	for i in drain_pts.size() - 1:
		add.call(drain_pts[i], drain_pts[i + 1], Levels.LINE_R + 1)
	sim.set_segments(pts, radii)


func _set_phase(ph: int) -> void:
	phase = ph
	phase_t = 0.0
	if sim:
		_push_walls()


func _unhandled_input(event: InputEvent) -> void:
	if settings and settings.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = make_input_local(event).position
		if p.y > 250 and p.y < 900 and phase >= POUR:
			Sfx.play("tap")
			_start_loop(0.3)


func place() -> void:
	_fit_scene()
	var cx := 360.0
	var y := 930.0
	for n in ["Play", "Sub", "Levels", "Settings"]:
		var c: Control = ui.get_node(n)
		if n == "Sub":
			c.position = Vector2(cx - 300, y - 8)
			c.size = Vector2(600, 44)
			y += 56
			continue
		c.size = c.custom_minimum_size
		c.position = Vector2(cx - c.size.x * 0.5, y)
		y += c.size.y + (12 if n == "Play" else 22)
	settings.position = Vector2(left_x, top_y)
	settings.size = Vector2(right_x - left_x, bottom_y - top_y)


func _process(delta: float) -> void:
	t += delta
	phase_t += delta
	match phase:
		READ:
			if phase_t >= 0.0:
				_set_phase(SKETCH)
		SKETCH:
			if phase_t >= SKETCH_T:
				_set_phase(MELT)
				# The word lets go: all of it drops at once.
				if sim:
					sim.paused = false
				Sfx.play("splash", 0.0, -10.0)
		MELT:
			if phase_t >= MELT_T:
				_set_phase(POUR)
		POUR:
			if sim:
				still_t = still_t + delta if sim.get_average_speed() < 0.2 else 0.0
			if still_t > 0.8 or phase_t > 9.0:
				_set_phase(FULL)
				if sim:
					sim.paused = true # settled: save battery while it sits
		FULL:
			if phase_t > 1.4:
				_set_phase(DRAIN)
				if sim:
					sim.paused = false
				Sfx.play("clunk", 0.0, -10.0)
		DRAIN:
			plug = minf(1.0, plug + delta * 4.0)
			if plug >= 0.5 and not plug_open:
				plug_open = true
				if sim:
					_push_walls()
			# The word fades back in as the water leaves: clear when the plug
			# opens, solid once the last drop is off the screen.
			var gone := 1.0
			if sim and plug_open:
				var total: int = maxi(1, sim.get_particle_count())
				var on_screen: int = sim.count_in_rect(Rect2(-50, -300, scene_w + 50, SCENE_H + 300))
				gone = 1.0 - on_screen / float(total)
				if on_screen < 3:
					gone = 1.0
			elif not plug_open:
				gone = 0.0
			# Never faster than about 1.2 s, and never backwards.
			fade = clampf(maxf(fade, minf(gone, fade + delta / 1.2)), 0.0, 1.0)
			if word_sim:
				_show_word(fade > 0.0)
				(word_view.material as ShaderMaterial).set_shader_parameter("fade", fade)
			if (fade >= 1.0 and phase_t > 0.8) or phase_t > 9.0:
				_set_phase(RETURN)
				# Swap the faded-in copy for the real water, already in place.
				if sim:
					sim.set_positions(PackedVector2Array(TitleWord.POINTS))
					sim.paused = true
				_show_word(false)
		RETURN:
			# The lines rub out, then the loop starts again.
			if phase_t > 0.55:
				loops += 1
				_start_loop(READ_AGAIN_T)
	front.queue_redraw()


func _draw() -> void:
	draw_background()
	var f := Pal.get_font()
	draw_string(f, Vector2(0, 210), "Drawn to", HORIZONTAL_ALIGNMENT_CENTER, 720, 84, Pal.INK)
	draw_rect(BUCKET, Pal.GLASS)
	star_pill(self, Vector2(right_x - 24, safe_top + 28), "%d / %d" % [SaveData.total_stars(), Levels.count() * 3])


## The word, the line, the bucket and its plug, drawn in front of the water.
func _draw_front() -> void:
	var f := Pal.get_font()
	# The coral line sketches itself in, then rubs out as the word returns.
	var k := 1.0
	if phase == READ:
		k = 0.0
	elif phase == SKETCH:
		k = ease(clampf(phase_t / SKETCH_T, 0.0, 1.0), 0.5)
	elif phase == RETURN:
		k = 1.0 - clampf(phase_t / 0.5, 0.0, 1.0)
	# The main line takes the first 70% of the sketch, the drain line the rest.
	var k1 := clampf(k / 0.7, 0.0, 1.0)
	var k2 := clampf((k - 0.7) / 0.3, 0.0, 1.0)
	if phase == RETURN:
		k1 = k
		k2 = k
	for pair in [[line_pts, k1], [drain_pts, k2]]:
		var kk: float = pair[1]
		if kk <= 0.0:
			continue
		var part := _partial(pair[0], kk, phase == RETURN)
		var shadow := PackedVector2Array()
		for p in part:
			shadow.append(p + Vector2(0, 6))
		UI.draw_round_polyline(front, shadow, Levels.LINE_R + 1, Pal.SHADOW)
		UI.draw_round_polyline(front, part, Levels.LINE_R + 1, Pal.LINE)
		if phase == SKETCH and kk < 1.0:
			# The pen tip.
			front.draw_circle(part[part.size() - 1], 13, Pal.INK, true, -1.0, true)
	# Bucket
	var r := Levels.WALL_R
	var x0 := BUCKET.position.x
	var x1 := BUCKET.end.x
	var y1 := BUCKET.end.y
	var mid := (x0 + x1) * 0.5
	UI.draw_capsule(front, BUCKET.position, Vector2(x0, y1), r, Pal.INK)
	UI.draw_capsule(front, Vector2(x1, BUCKET.position.y), Vector2(x1, y1), r, Pal.INK)
	UI.draw_capsule(front, Vector2(x0, y1), Vector2(mid - PLUG_W * 0.5, y1), r, Pal.INK)
	UI.draw_capsule(front, Vector2(mid + PLUG_W * 0.5, y1), Vector2(x1, y1), r, Pal.INK)
	# The plug slides aside to let the water out.
	var shift := plug * (PLUG_W + 10)
	UI.draw_capsule(front, Vector2(mid - PLUG_W * 0.5 + shift, y1 + 2), Vector2(mid + PLUG_W * 0.5 + shift, y1 + 2), r, Pal.INK.lightened(0.4))
	if not sim:
		# No water simulation available: show the word as plain text.
		front.draw_string(Pal.get_font(), Vector2(0, WORD_Y), "Water", HORIZONTAL_ALIGNMENT_CENTER, 720, WORD_SIZE, Pal.WATER)


## The first k (0..1) of a polyline by length; from_end keeps the last part instead.
func _partial(pts: PackedVector2Array, k: float, from_end := false) -> PackedVector2Array:
	var total := Levels.line_length(pts)
	var want := total * k
	var src := pts.duplicate()
	if from_end:
		src.reverse()
	var out := PackedVector2Array([src[0]])
	for i in src.size() - 1:
		var d := src[i].distance_to(src[i + 1])
		if want <= d:
			out.append(src[i].lerp(src[i + 1], want / maxf(d, 0.001)))
			break
		want -= d
		out.append(src[i + 1])
	return out


# ------------------------------------------------------------------ settings

func _build_settings() -> void:
	settings = Control.new()
	settings.visible = false
	settings.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(settings)
	var shade := ColorRect.new()
	shade.color = Pal.BG2
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.add_child(shade)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(540, 0)
	col.position = Vector2(-270, -560)
	settings.add_child(col)
	col.add_child(UI.label("Settings", 64))
	var rows := [
		["Music", "music", func(): return SaveData.music_on, func():
			SaveData.music_on = not SaveData.music_on
			Sfx.update_music()],
		["Sounds", "sound", func(): return SaveData.sfx_on, func(): SaveData.sfx_on = not SaveData.sfx_on],
		["Vibration", "vibrate", func(): return SaveData.vibrate_on, func(): SaveData.vibrate_on = not SaveData.vibrate_on],
		["Calm motion", "motion", func(): return SaveData.reduce_motion, func(): SaveData.reduce_motion = not SaveData.reduce_motion],
		["Show FPS", "stats", func(): return SaveData.show_stats, func(): SaveData.show_stats = not SaveData.show_stats],
		# Test build only: stands in for buying the full game until store purchases exist.
		["Full game (test)", "star", func(): return SaveData.full_game, _toggle_full_game],
	]
	for row in rows:
		col.add_child(UI.toggle_row(row[0], row[1], row[2], row[3]))
	# Sound style: tap to hear the next one.
	var style_b := UI.button(Sfx.style_label(), func(): pass, "light", Vector2(0, 96), 36, "style")
	style_btn = style_b
	style_b.pressed.connect(func():
		Sfx.next_style()
		style_b.text = Sfx.style_label()
		style_b.get_node("Icon").queue_redraw())
	col.add_child(style_b)
	var reset := UI.button("Reset progress", func(): pass, "light", Vector2(0, 90), 32)
	reset.pressed.connect(func():
		if reset_armed:
			SaveData.reset_progress()
			reset.text = "Progress cleared"
			reset_armed = false
			queue_redraw()
		else:
			reset_armed = true
			reset.text = "Tap again to clear all stars")
	col.add_child(reset)
	col.add_child(UI.button("Done", func():
		settings.visible = false
		reset_armed = false
		reset.text = "Reset progress"
		var nxt: Dictionary = Levels.get_level(SaveData.next_level())
		(ui.get_node("Sub") as Label).text = "Level %s  %s" % [nxt.id, nxt.name]))
	var credit := UI.label("Drawn to Water  ·  test build", 24, Pal.INK_SOFT)
	col.add_child(credit)


func _toggle_full_game() -> void:
	SaveData.full_game = not SaveData.full_game
	Sfx.reset_shown()
	style_btn.text = Sfx.style_label()
	style_btn.get_node("Icon").queue_redraw()


func _open_settings() -> void:
	Sfx.reset_shown()
	style_btn.text = Sfx.style_label()
	style_btn.get_node("Icon").queue_redraw()
	settings.visible = true
