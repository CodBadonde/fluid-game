extends SceneTree
## Design aid: where does the water go? Plays a level's designer solution with
## up to 8 probe rings in place of its gold rings and prints the share of the
## water that passed through each.
##   godot --headless --path game -s res://tools/probe.gd -- <id> "x,y x,y ..." [none]
## With "none" it plays with no lines instead.

const RC := preload("res://tools/rules_check.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lv: Dictionary = Levels.get_level(Levels.index_of(args[0])).duplicate(true)
	var pts: Array = []
	for pt in args[1].split(" "):
		var xy := pt.split(",")
		pts.append(Vector2(float(xy[0]), float(xy[1])))
	lv.markers = pts
	var g := Levels.build(lv)
	var lines: Array = [] if args.size() > 2 and args[2] == "none" else lv.get("solution", [])
	var r: Dictionary = RC.run_level(g, lines)
	for i in pts.size():
		print("%s  %d%%" % [pts[i], r.rings[i]])
	print("goal %.1f%%" % r.pct)
	quit()
