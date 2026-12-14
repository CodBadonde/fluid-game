extends SceneTree
## Design aid: plays each level's designer solution in the real game scene
## (not the test loop) and prints the score the player would see.
##   godot --headless --path game -s res://tools/ingame.gd -- 6-2 6-8

func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		var i := Levels.index_of(id)
		var lv: Dictionary = Levels.get_level(i)
		var game = load("res://scripts/game.gd").new()
		game.level_index = i
		game.preview_lines = lv.get("solution", [])
		root.add_child(game)
		await process_frame
		game.start_pour_now()
		var f := 0
		while game.state != game.DONE and f < 20000:
			await process_frame
			f += 1
		print("%s  in game: %.1f%%  (frames %d, sim t %.1fs)" % [id, game.result_pct, f, game.g.t])
		game.queue_free()
		await process_frame
	quit()
