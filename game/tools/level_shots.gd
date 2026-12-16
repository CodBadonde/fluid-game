extends SceneTree
## Design aid: renders each level with its designer solution at a few moments.
##   xvfb-run godot --path game --rendering-driver opengl3 -s res://tools/level_shots.gd -- <out_dir> [ids...]
## Writes <id>.png: a strip of frames (start, mid-pour, end).

const FRAMES := [0, 150, 400, 1100]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/shots"
	var ids := args.slice(1)
	DirAccess.make_dir_recursive_absolute(out)
	for i in Levels.count():
		var lv: Dictionary = Levels.get_level(i)
		if ids.size() > 0 and not ids.has(lv.id):
			continue
		var imgs: Array[Image] = []
		var game = load("res://scripts/game.gd").new()
		game.level_index = i
		game.preview_lines = lv.get("solution", [])
		root.add_child(game)
		await process_frame
		game.start_pour_now()
		var f := 0
		for target in FRAMES:
			while f < target:
				await process_frame
				f += 1
			await process_frame
			imgs.append(root.get_texture().get_image())
		game.queue_free()
		await process_frame
		var w := imgs[0].get_width()
		var h := imgs[0].get_height()
		var sheet := Image.create(w * imgs.size() / 2, h / 2, false, imgs[0].get_format())
		for k in imgs.size():
			imgs[k].resize(w / 2, h / 2)
			sheet.blit_rect(imgs[k], Rect2i(0, 0, w / 2, h / 2), Vector2i(k * w / 2, 0))
		sheet.save_png("%s/%s.png" % [out, lv.id])
		print("wrote ", lv.id)
	quit()
