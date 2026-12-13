extends Screen
## Title screen: logo, Play (continues at the next unbeaten level), Levels, Settings.

signal play
signal levels

var style_btn: Button
var t := 0.0
var settings: Control
var reset_armed := false

# Little pour scene under the logo: real water from the game's own simulation.
# A small tank opens, the water rides a coral line into a cup and settles.
# Tap the scene to pour again. The cup's walls are part of the simulation and
# are drawn in front of the water, so water can never show through the cup.
const POUR_N := 300
const TANK := Rect2(96, 520, 150, 90) # x, top, width, height above the funnel
const GATE_W := 54.0
const FUNNEL_H := 34.0
## The line has a short upturned back so water can't splash off its high end.
const LINE := [Vector2(70, 612), Vector2(74, 662), Vector2(96, 672), Vector2(522, 746)]
const CUP := Rect2(478, 764, 170, 116)
const SCENE_H := 900.0
const GATE_DELAY := 0.9

var sim: Node2D
var water_vp: SubViewport
var front: Node2D
var pour_t := 0.0
var gate_open := false
var gate_anim := 0.0
var still_t := 0.0
var swoosh := 0.0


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
	water_vp = SubViewport.new()
	water_vp.size = Vector2i(360, int(SCENE_H * 0.5))
	water_vp.transparent_bg = true
	water_vp.disable_3d = true
	water_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(water_vp)
	water_vp.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(0.5, 0.5))
	var view := Sprite2D.new()
	view.centered = false
	view.texture = water_vp.get_texture()
	view.scale = Vector2(2, 2)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sm := ShaderMaterial.new()
	sm.shader = load("res://water.gdshader")
	view.material = sm
	add_child(view)
	front = Node2D.new()
	front.draw.connect(_draw_front)
	add_child(front)
	# Keep the buttons on top of the scene.
	move_child(ui, -1)
	if ClassDB.class_exists("FluidSim"):
		sim = Levels.make_sim()
		sim.world_size = Vector2(720, SCENE_H)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sim.material = mat
		water_vp.add_child(sim)
	_restart_pour()


func _restart_pour() -> void:
	pour_t = 0.0
	still_t = 0.0
	gate_open = false
	gate_anim = 0.0
	if sim:
		sim.paused = false
		var fl := TANK.end.y
		sim.reset(POUR_N, Rect2(TANK.position.x + 10, TANK.position.y + 4, TANK.size.x - 20, fl - TANK.position.y - 6))
		_push_walls()


func _gate() -> Array:
	var cx := TANK.position.x + TANK.size.x * 0.5
	var gy := TANK.end.y + FUNNEL_H
	return [Vector2(cx - GATE_W * 0.5, gy), Vector2(cx + GATE_W * 0.5, gy)]


func _walls() -> Array:
	var x0 := TANK.position.x
	var x1 := TANK.end.x
	var fl := TANK.end.y
	var g := _gate()
	return [
		[Vector2(x0, TANK.position.y), Vector2(x0, fl)], [Vector2(x1, TANK.position.y), Vector2(x1, fl)],
		[Vector2(x0, fl), g[0]], [Vector2(x1, fl), g[1]],
		[CUP.position, Vector2(CUP.position.x, CUP.end.y)],
		[Vector2(CUP.end.x, CUP.position.y), CUP.end],
		[Vector2(CUP.position.x, CUP.end.y), CUP.end],
	]


func _push_walls() -> void:
	var pts := PackedVector2Array()
	var radii := PackedFloat32Array()
	for w in _walls():
		pts.append(w[0]); pts.append(w[1]); radii.append(Levels.WALL_R)
	for i in LINE.size() - 1:
		pts.append(LINE[i]); pts.append(LINE[i + 1]); radii.append(Levels.LINE_R + 1)
	if not gate_open:
		var g := _gate()
		pts.append(g[0]); pts.append(g[1]); radii.append(Levels.WALL_R)
	sim.set_segments(pts, radii)


func _unhandled_input(event: InputEvent) -> void:
	if settings and settings.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = make_input_local(event).position
		if p.y > 500 and p.y < 880 and pour_t > 2.0:
			Sfx.play("tap")
			_restart_pour()


func place() -> void:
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
	swoosh = minf(1.0, swoosh + delta * 1.6)
	pour_t += delta
	if not gate_open and pour_t > GATE_DELAY:
		gate_open = true
		if sim:
			_push_walls()
		Sfx.play("clunk", 0.0, -8.0)
	if gate_open:
		gate_anim = minf(1.0, gate_anim + delta * 5.0)
	# Once the water has settled in the cup, stop simulating to save battery.
	if sim and not sim.paused and pour_t > 3.0:
		still_t = still_t + delta if sim.get_average_speed() < 0.2 else 0.0
		if still_t > 1.0:
			sim.paused = true
	if swoosh < 1.0:
		queue_redraw()
	front.queue_redraw()


func _draw() -> void:
	draw_background()
	var f := Pal.get_font()
	# Logo
	draw_string(f, Vector2(0, 300), "Drawn to", HORIZONTAL_ALIGNMENT_CENTER, 720, 84, Pal.INK)
	draw_string(f, Vector2(0, 450), "Water", HORIZONTAL_ALIGNMENT_CENTER, 720, 170, Pal.WATER)
	# Coral swoosh under the logo, drawn in like a pen stroke when the screen opens.
	var sw := PackedVector2Array()
	var n := int(2 + 28 * ease(swoosh, 0.4))
	for k in n:
		var x := 150 + k * 14.0
		sw.append(Vector2(x, 490 + sin(k * 0.35) * 10))
	UI.draw_round_polyline(self, sw, 8, Pal.LINE)
	# Glass behind the water.
	draw_colored_polygon(_tank_poly(), Pal.GLASS)
	draw_rect(CUP, Pal.GLASS)
	star_pill(self, Vector2(right_x - 24, safe_top + 28), "%d / %d" % [SaveData.total_stars(), Levels.count() * 3])


func _tank_poly() -> PackedVector2Array:
	var g := _gate()
	return PackedVector2Array([TANK.position, Vector2(TANK.end.x, TANK.position.y), Vector2(TANK.end.x, TANK.end.y), g[1], g[0], Vector2(TANK.position.x, TANK.end.y)])


## Walls, line and gate, drawn in front of the water so it always sits inside them.
func _draw_front() -> void:
	var line := PackedVector2Array(LINE)
	var shadow := PackedVector2Array()
	for p in line:
		shadow.append(p + Vector2(0, 6))
	UI.draw_round_polyline(front, shadow, Levels.LINE_R + 1, Pal.SHADOW)
	UI.draw_round_polyline(front, line, Levels.LINE_R + 1, Pal.LINE)
	for w in _walls():
		UI.draw_capsule(front, w[0], w[1], Levels.WALL_R, Pal.INK)
	var g := _gate()
	var gate_col := Pal.INK.lightened(0.4)
	if gate_anim < 1.0:
		var mid: Vector2 = g[0].lerp(g[1], 0.5)
		var half := 1.0 - gate_anim
		UI.draw_capsule(front, g[0], g[0].lerp(mid, half), Levels.WALL_R, gate_col)
		UI.draw_capsule(front, g[1], g[1].lerp(mid, half), Levels.WALL_R, gate_col)
	if not sim:
		# No water simulation available: show a full cup instead.
		var r := Rect2(CUP.position.x, CUP.end.y - 60, CUP.size.x, 60)
		front.draw_rect(r, Pal.WATER)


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
