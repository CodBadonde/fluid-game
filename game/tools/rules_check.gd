extends SceneTree
## Checks the level rules headless:
##   godot --headless --path game -s res://tools/rules_check.gd
## 1. After the gate opens, the start tank drains completely.
## 2. The goal can hold every particle at the max count and reports 100%.

func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var sim = main.sim
	var tank := Rect2(140, -60, 440, 625)
	for n in [500, 2000, 4000]:
		main.count_idx = main.COUNTS.find(n)
		main._reset()
		main.gate_open = true
		main._push_segments()
		var left := -1
		for f in 1500:
			sim.step_once()
			left = sim.count_in_rect(tank)
			if left == 0:
				print("drain %d: empty after %d steps" % [n, f])
				break
		if left > 0:
			print("drain %d: FAIL, %d particles left in start tank" % [n, left])
	var n_max: int = main.COUNTS[main.COUNTS.size() - 1]
	var g: Rect2 = main.goal_rect
	sim.reset(n_max, Rect2(g.position.x + 8, g.position.y + 5, g.size.x - 16, g.size.y - 10))
	for f in 900:
		sim.step_once()
	var inside: int = sim.count_in_rect(g)
	print("above rim: ", sim.count_in_rect(Rect2(g.position.x, 0, g.size.x, g.position.y)), "  outside floor: ", sim.get_particle_count() - sim.count_in_rect(Rect2(g.position.x, 0, g.size.x, 2000)))
	var lowest := 9999.0
	for p in sim.get_positions():
		if g.has_point(p): lowest = minf(lowest, p.y)
	print("water surface y: ", lowest, "  rim y: ", g.position.y)
	print("goal capacity: %d of %d inside (%.1f%%)" % [inside, n_max, 100.0 * inside / n_max])
	quit()
