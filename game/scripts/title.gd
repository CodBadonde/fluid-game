extends Screen
## Title screen: logo, Play (continues at the next unbeaten level), Levels, Settings.

signal play
signal levels

var style_btn: Button
var t := 0.0
var drops: Array = []
var settings: Control
var reset_armed := false


func build() -> void:
	var play_btn := UI.button("Play", func(): play.emit(), "ink", Vector2(440, 124), 54)
	play_btn.name = "Play"
	ui.add_child(play_btn)
	var nxt: Dictionary = Levels.get_level(SaveData.next_level())
	var sub := UI.label("Level %s  %s" % [nxt.id, nxt.name], 28, Pal.INK_SOFT)
	sub.name = "Sub"
	ui.add_child(sub)
	var lv_btn := UI.button("Levels", func(): levels.emit(), "light", Vector2(440, 104), 42)
	lv_btn.name = "Levels"
	ui.add_child(lv_btn)
	var set_btn := UI.button("Settings", _open_settings, "light", Vector2(440, 104), 42)
	set_btn.name = "Settings"
	ui.add_child(set_btn)
	_build_settings()


func place() -> void:
	var cx := 360.0
	var y := 820.0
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
	# A little pour: drops slide off the coral line into a small tank.
	if fmod(t, 0.09) < delta and drops.size() < 40:
		drops.append([Vector2(200 + randf_range(-6, 6), 560), Vector2(randf_range(150, 190), 0)])
	var i := 0
	while i < drops.size():
		var d: Array = drops[i]
		var p: Vector2 = d[0]
		var v: Vector2 = d[1]
		v.y += 1100 * delta
		p += v * delta
		# The line runs from (180, 590) to (450, 660); slide along it.
		if p.x > 180 and p.x < 450:
			var ly := 590 + (p.x - 180) * (70.0 / 270.0) - 14
			if p.y > ly:
				p.y = ly
				v = Vector2(maxf(v.x, 230), 60)
		d[0] = p
		d[1] = v
		if p.y > 760:
			drops.remove_at(i)
		else:
			i += 1
	queue_redraw()


func _draw() -> void:
	draw_background()
	var f := Pal.get_font()
	# Logo
	draw_string(f, Vector2(0, 300), "Drawn to", HORIZONTAL_ALIGNMENT_CENTER, 720, 84, Pal.INK)
	draw_string(f, Vector2(0, 450), "Water", HORIZONTAL_ALIGNMENT_CENTER, 720, 170, Pal.WATER)
	# Coral swoosh under the logo
	var sw := PackedVector2Array()
	for k in 30:
		var x := 150 + k * 14.0
		sw.append(Vector2(x, 490 + sin(k * 0.35) * 10))
	UI.draw_round_polyline(self, sw, 8, Pal.LINE)
	# Little pour scene
	UI.draw_round_polyline(self, PackedVector2Array([Vector2(180, 596), Vector2(450, 666)]), 7, Pal.SHADOW)
	UI.draw_round_polyline(self, PackedVector2Array([Vector2(180, 590), Vector2(450, 660)]), 7, Pal.LINE)
	var tank := Rect2(470, 660, 120, 100)
	draw_rect(tank, Pal.GLASS)
	var fill := 0.35 + 0.15 * sin(t * 0.8)
	draw_rect(Rect2(tank.position.x, tank.end.y - tank.size.y * fill, tank.size.x, tank.size.y * fill), Pal.WATER)
	draw_rect(Rect2(tank.position.x, tank.end.y - tank.size.y * fill, tank.size.x, 6), Pal.WATER_RIM)
	UI.draw_capsule(self, tank.position, Vector2(tank.position.x, tank.end.y), 6, Pal.INK)
	UI.draw_capsule(self, Vector2(tank.end.x, tank.position.y), tank.end, 6, Pal.INK)
	UI.draw_capsule(self, Vector2(tank.position.x, tank.end.y), tank.end, 6, Pal.INK)
	for d in drops:
		draw_circle(d[0], 9, Pal.WATER, true, -1.0, true)
	star_pill(self, Vector2(right_x - 24, top_y + 28), "%d / %d" % [SaveData.total_stars(), Levels.count() * 3])


# ------------------------------------------------------------------ settings

func _build_settings() -> void:
	settings = Control.new()
	settings.visible = false
	settings.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(settings)
	var shade := ColorRect.new()
	shade.color = Color(Pal.BG2, 0.95)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.add_child(shade)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(500, 0)
	col.position = Vector2(-250, -470)
	settings.add_child(col)
	col.add_child(UI.label("Settings", 64))
	var rows := [
		["Music", func(): return SaveData.music_on, func(): SaveData.music_on = not SaveData.music_on; Sfx.update_music()],
		["Sounds", func(): return SaveData.sfx_on, func(): SaveData.sfx_on = not SaveData.sfx_on],
		["Vibration", func(): return SaveData.vibrate_on, func(): SaveData.vibrate_on = not SaveData.vibrate_on],
		["Show FPS", func(): return SaveData.show_stats, func(): SaveData.show_stats = not SaveData.show_stats],
		# Test build only: stands in for buying the full game until store purchases exist.
		["Full game (test)", func(): return SaveData.full_game, _toggle_full_game],
	]
	for row in rows:
		var b := UI.button("", func(): pass, "light")
		var name: String = row[0]
		var getter: Callable = row[1]
		var toggler: Callable = row[2]
		var refresh := func(): b.text = "%s: %s" % [name, "on" if getter.call() else "off"]
		b.pressed.connect(func():
			toggler.call()
			SaveData.save()
			refresh.call())
		refresh.call()
		col.add_child(b)
	# Sound style: tap to hear the next one.
	var style_b := UI.button("", func(): pass, "light")
	style_btn = style_b
	style_b.text = Sfx.style_label()
	style_b.pressed.connect(func():
		Sfx.next_style()
		style_b.text = Sfx.style_label())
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


func _open_settings() -> void:
	Sfx.reset_shown()
	style_btn.text = Sfx.style_label()
	settings.visible = true
