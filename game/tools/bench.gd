extends SceneTree
## Headless sim timing for a level, played with its designer solution:
##   godot --headless --path game -s res://tools/bench.gd -- [level_id] [frames]
## Prints the average and worst milliseconds per physics step.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if args.size() > 0 else "1-10"
	var frames := int(args[1]) if args.size() > 1 else 900
	var lv: Dictionary = Levels.get_level(Levels.index_of(id))
	var g := Levels.build(lv)
	var lines: Array = []
	for l in lv.get("solution", []):
		lines.append(PackedVector2Array(l))
	var sim := Levels.make_sim()
	sim.reset(g.count, g.spawn)
	var s := Levels.segments(g, lines, true)
	sim.set_segments(s[0], s[1])
	var total := 0.0
	var worst := 0.0
	for f in frames:
		var t0 := Time.get_ticks_usec()
		sim.step_once()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		total += ms
		worst = maxf(worst, ms)
	print("%s: %d particles, %.3f ms/step average, %.3f ms worst" % [id, g.count, total / frames, worst])
	sim.free()
	quit()
