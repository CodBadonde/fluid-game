extends SceneTree
## Store screenshots, step 1: raw 720 x 1440 game frames for tools/store_compose.py.
##   xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1440 -s res://tools/store_shots.gd -- <out_dir>

const App := preload("res://scripts/app.gd")
var out := "/tmp/store_raw"


func _snap(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("wrote ", name)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _pour(app, id: String, mid_frames: Array, names: Array, result_name := "") -> void:
	var idx := Levels.index_of(id)
	app.show_level(idx)
	await _wait(40)
	var game = app.current
	for l in Levels.get_level(idx).solution:
		game.lines.append(PackedVector2Array(l))
	for l in game.lines:
		game.ink_used += Levels.line_length(l)
	game._push_segments()
	game._update_bars()
	game._open_gate()
	var f := 0
	for i in mid_frames.size():
		while f < mid_frames[i]:
			await process_frame
			f += 1
		await _snap(names[i])
	if result_name != "":
		for i in 1500:
			await process_frame
			if game.state == 3:
				break
		await _wait(110)
		await _snap(result_name)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	SaveData.load_data()
	SaveData.is_new = false
	SaveData.reduce_motion = false
	SaveData.show_stats = false
	SaveData.stars = {"1-1": 3, "1-2": 3, "1-3": 3, "1-4": 2, "1-5": 3}
	SaveData.best = {"1-1": 100.0, "1-2": 100.0, "1-3": 98.2, "1-4": 91.3, "1-5": 100.0}
	SaveData.ink = {}
	var app := App.new()
	app.instant = true
	root.add_child(app)
	await process_frame
	# Title: the word made of water, then pouring.
	app.show_title()
	await _wait(30)
	await _snap("title_word")
	await _wait(170)
	await _snap("title_pour")
	app.show_levels()
	await _wait(60)
	await _snap("levels")
	await _pour(app, "1-6", [150, 230], ["rings_a", "rings_b"], "result")
	await _pour(app, "1-10", [170, 260], ["grand_a", "grand_b"])
	await _pour(app, "1-5", [120], ["pegs"])
	quit()
