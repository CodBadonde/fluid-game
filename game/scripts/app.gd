extends Node
## Root of the game: switches between the title, level select and a level.
## A brand-new player skips the menus and lands straight in level 1-1.

const Game := preload("res://scripts/game.gd")
const Title := preload("res://scripts/title.gd")
const LevelSelect := preload("res://scripts/level_select.gd")

var current: Node
## Screen change: a wave of water sweeps up over the screen, the new screen is
## swapped in underneath, and the wave carries on up and away (under half a second).
var cover_layer: CanvasLayer
var cover: Control
var cover_k := 0.0 # 0..1 rising over, 1..2 leaving
var busy := false
var pending: Node
## Tools set this to swap screens straight away (no wipe).
var instant := false
const WIPE_IN := 0.2
const WIPE_OUT := 0.26


func _ready() -> void:
	cover_layer = CanvasLayer.new()
	cover_layer.layer = 50
	add_child(cover_layer)
	cover = Control.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.visible = false
	cover.draw.connect(_draw_cover)
	cover_layer.add_child(cover)
	SaveData.load_data()
	Sfx.update_music()
	if SaveData.is_new:
		show_level(0)
	else:
		show_title()


func _swap(n: Node) -> void:
	if current == null or instant or SaveData.reduce_motion:
		if current:
			current.queue_free()
		current = n
		add_child(n)
		return
	if busy:
		# A second tap during the wipe: go where the latest tap asked.
		if pending:
			pending.free()
		pending = n
		return
	pending = n
	busy = true
	cover.visible = true
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	Sfx.play("plip", -5.0, -8.0)
	var tw := create_tween()
	tw.tween_method(_set_cover, 0.0, 1.0, WIPE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		current.queue_free()
		current = pending
		pending = null
		add_child(current))
	tw.tween_method(_set_cover, 1.0, 2.0, WIPE_OUT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		cover.visible = false
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		busy = false)


func _set_cover(k: float) -> void:
	cover_k = k
	cover.queue_redraw()


func _draw_cover() -> void:
	var s := cover.size
	var amp := 26.0
	var wave := 60.0 + amp # extra height so the wave crest clears the edge
	# Top edge rises from below the screen to above it; once covered, the
	# bottom edge follows it up and away.
	var top := lerpf(s.y + wave, -wave, minf(cover_k, 1.0))
	var bot := s.y + wave
	if cover_k > 1.0:
		bot = lerpf(s.y + wave, -wave, cover_k - 1.0)
		top = -wave
	var phase := cover_k * 5.0
	var poly := PackedVector2Array()
	var n := 24
	# Only the moving edge is wavy; the other edge is off screen and flat.
	var top_amp := amp if cover_k <= 1.0 else 0.0
	var bot_amp := amp if cover_k > 1.0 else 0.0
	if bot - top < 2.0 * amp + 2.0:
		return
	for i in n + 1:
		var x := s.x * i / n
		poly.append(Vector2(x, top + sin(x * 0.012 + phase) * top_amp))
	for i in range(n, -1, -1):
		var x := s.x * i / n
		poly.append(Vector2(x, bot + sin(x * 0.012 + phase) * bot_amp))
	cover.draw_colored_polygon(poly, Pal.WATER)
	# A light rim along the leading edge, like the water's surface in the game.
	var rim := PackedVector2Array()
	var start := 0 if cover_k <= 1.0 else n + 1
	for i in n + 1:
		rim.append(poly[start + i])
	cover.draw_polyline(rim, Pal.WATER_RIM, 10.0, true)


func show_title() -> void:
	var t := Title.new()
	t.play.connect(func(): show_level(SaveData.next_level()))
	t.levels.connect(show_levels)
	_swap(t)


func show_levels() -> void:
	var s := LevelSelect.new()
	s.pick.connect(show_level)
	s.back.connect(show_title)
	_swap(s)


func show_level(i: int) -> void:
	var g := Game.new()
	g.level_index = i
	g.go_levels.connect(show_levels)
	g.go_level.connect(show_level)
	g.go_title.connect(show_title)
	_swap(g)


func _notification(what: int) -> void:
	# Go quiet while the game is in the background (a call, another app, or a
	# hidden browser tab) and come back when the player returns.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		Sfx.set_background(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Sfx.set_background(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _is_phone_or_web():
		Sfx.set_background(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Sfx.set_background(false)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button: step back one screen.
		if current is Game:
			show_levels()
		elif current is LevelSelect:
			show_title()


func _is_phone_or_web() -> bool:
	return OS.has_feature("web") or OS.has_feature("mobile")
