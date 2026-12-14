extends SceneTree
## Design aid: level select for every world, plus each world's first level.
##   xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1440 -s res://tools/world_shots.gd -- <out_dir>

const App := preload("res://scripts/app.gd")
const LS := preload("res://scripts/level_select.gd")


func _snap(out: String, name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("wrote ", name)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/worlds"
	DirAccess.make_dir_recursive_absolute(out)
	SaveData.load_data()
	SaveData.is_new = false
	# Pretend World 1 is done and World 2 is under way.
	SaveData.stars = {}
	SaveData.best = {}
	for i in 13:
		var id: String = Levels.get_level(i).id
		SaveData.stars[id] = 3 if i % 3 else 2
		SaveData.best[id] = 100.0 if i % 3 else 88.0
	var app := App.new()
	app.instant = true
	root.add_child(app)
	await process_frame
	for w in Levels.world_count():
		LS.world = w
		app.show_levels()
		for i in 30: await process_frame
		await _snap(out, "levels_w%d" % (w + 1))
	for w in Levels.world_count():
		app.show_level(Levels.levels_in_world(w)[0])
		for i in 40: await process_frame
		await _snap(out, "first_w%d" % (w + 1))
	quit()

