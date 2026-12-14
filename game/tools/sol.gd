extends SceneTree
## Design aid: plays each level's designer solution and prints the result.
##   godot --headless --path game -s res://tools/sol.gd -- 5-1 5-2 ...

const RC := preload("res://tools/rules_check.gd")


func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		var lv: Dictionary = Levels.get_level(Levels.index_of(id))
		var g := Levels.build(lv)
		var r: Dictionary = RC.run_level(g, lv.get("solution", []))
		var r0: Dictionary = RC.run_level(g, [])
		print("%s  %.1f%% rings %s keys %s doors %s  t %.1fs | no lines %.1f%%  strays %s" % [id, r.pct, r.rings, r.keys, r.doors, r.time, r0.pct, r.strays.slice(0, 3)])
	quit()
