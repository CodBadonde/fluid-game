extends SceneTree
## Design aid: screenshots of the menus and a full level run.
##   xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1440 -s res://tools/ui_shots.gd -- <out_dir> [level_id]

const App := preload("res://scripts/app.gd")


func _snap(out: String, name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("wrote ", name)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/ui"
	var lid := args[1] if args.size() > 1 else "1-4"
	DirAccess.make_dir_recursive_absolute(out)
	SaveData.load_data()
	SaveData.is_new = false
	SaveData.stars = {"1-1": 3, "1-2": 2, "1-3": 1}
	SaveData.best = {"1-1": 100.0, "1-2": 91.3, "1-3": 62.0, "1-4": 5.0}
	var app := App.new()
	app.instant = true
	root.add_child(app)
	await process_frame
	app.show_title()
	for i in 240: await process_frame
	await _snap(out, "title")
	app.current.get("settings").visible = true
	await _snap(out, "settings")
	app.show_levels()
	for i in 5: await process_frame
	await _snap(out, "levels")
	var idx := Levels.index_of(lid)
	app.show_level(idx)
	for i in 60: await process_frame
	await _snap(out, "look")
	var game = app.current
	for l in Levels.get_level(idx).solution:
		game.lines.append(PackedVector2Array(l))
	game._push_segments()
	game._begin_countdown()
	for i in 70: await process_frame
	await _snap(out, "countdown")
	game._open_gate()
	for i in 200: await process_frame
	await _snap(out, "pour")
	game.pour_time = 99.0
	for i in 400:
		await process_frame
		if game.state == 3:
			break
	for i in 90: await process_frame
	await _snap(out, "result")
	game._open_pause()
	await _snap(out, "pause")
	quit()
