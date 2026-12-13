extends SceneTree
## Headless check: godot --headless --fixed-fps 60 -s res://tools/bench.gd -- <count> <frames>
## Prints sim time per step and where the water ended up.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 2000
	var frames := int(args[1]) if args.size() > 1 else 600
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.count_idx = main.COUNTS.find(n) if main.COUNTS.has(n) else 3
	main._reset()
	var sim = main.sim
	var total := 0.0
	var t_start := Time.get_ticks_usec()
	for f in frames:
		var t0 := Time.get_ticks_usec()
		sim.step_once()
		total += (Time.get_ticks_usec() - t0) / 1000.0
		if f == 180:
			main.gate_open = true
			main._push_segments()
		if f % 120 == 0 or f == frames - 1:
			var tank: int = sim.count_in_rect(Rect2(140, 0, 440, 560))
			var goal: int = sim.count_in_rect(main.goal_rect)
			var floor_: int = sim.count_in_rect(Rect2(0, 1250, 720, 80))
			var top: int = sim.count_in_rect(Rect2(140, 0, 440, 100))
			print("f%4d  avg %.3f ms/step  tank %d  top100 %d  goal %d  floor %d" % [f, total / (f + 1), tank, top, goal, floor_])
	print("done %d particles, %.3f ms/step avg" % [sim.get_particle_count(), total / frames])
	quit()
