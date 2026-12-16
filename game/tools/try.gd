extends SceneTree
## Design aid: scores candidate solutions for one level.
##   godot --headless --path game -s res://tools/try.gd -- <id> "<x,y x,y; x,y x,y>" ["<...>" ...]
## Each argument after the id is one candidate: lines separated by ";", points by spaces.

const RC := preload("res://tools/rules_check.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lv: Dictionary = Levels.get_level(Levels.index_of(args[0]))
	var g := Levels.build(lv)
	for cand in args.slice(1):
		var lines: Array = []
		for part in cand.split(";"):
			var pl := PackedVector2Array()
			for pt in part.strip_edges().split(" "):
				var xy := pt.split(",")
				pl.append(Vector2(float(xy[0]), float(xy[1])))
			lines.append(pl)
		var r: Dictionary = RC.run_level(g, lines)
		print("%s  %.1f%% rings %s keys %s doors %s  strays %s" % [cand, r.pct, r.rings, r.keys, r.doors, r.strays.slice(0, 4)])
	quit()
