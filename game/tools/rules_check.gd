extends SceneTree
## Checks the level rules for every level, headless:
##   godot --headless --path game -s res://tools/rules_check.gd [-- 1-3]
##
## 1. After the gate opens, the start tank drains completely.
## 3. The goal holds 100% of the water with room to spare (surface below the rim).
## 5. The designer solution fits in the ink and earns 3 stars.
## Prints "ALL LEVELS PASS" at the end if everything is fine.

const STEPS_MAX := 1800 # 30 s, same cut-off as the game


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var fails := 0
	for i in Levels.count():
		var lv: Dictionary = Levels.get_level(i)
		if only.size() > 0 and not only.has(lv.id):
			continue
		fails += _check(lv)
	print("ALL LEVELS PASS" if fails == 0 else "%d PROBLEM(S) FOUND" % fails)
	quit(1 if fails > 0 else 0)


func _check(lv: Dictionary) -> int:
	var g := Levels.build(lv)
	var n: int = g.count
	var fails := 0
	var sim := Levels.make_sim()
	var segs := Levels.segments(g, [], true)
	if g.tank_top < 135.0:
		print("%s  tank top at y %d is under the HUD: FAIL (lower the tank floor or widen it)" % [lv.id, int(g.tank_top)])
		fails += 1

	# Rule 1: drain. Also at the max particle count, in case the level grows.
	for c in [n, mini(4000, n + 600)]:
		if c == n:
			Levels.fill_tanks(sim, g)
		else:
			# More water packed into the same tank(s).
			var g2 := g.duplicate()
			g2.count = c
			g2.tanks = []
			for tk in g.tanks:
				var t2: Dictionary = tk.duplicate()
				t2.count = int(tk.count * float(c) / n)
				g2.tanks.append(t2)
			Levels.fill_tanks(sim, g2)
		sim.set_segments(segs[0], segs[1])
		var left := -1
		var steps := 0
		for f in 900:
			sim.step_once()
			left = Levels.in_tanks(sim, g)
			steps = f
			if left == 0:
				break
		if left > 0:
			print("%s  drain %d: FAIL, %d left in start tank" % [lv.id, c, left])
			fails += 1
		elif c == n:
			print("%s  drain: empty after %d steps (%.1fs)" % [lv.id, steps, steps / 60.0])

	# Rule 3: goal capacity. Fill the goal with every particle and let it settle.
	var gr: Rect2 = g.goal
	for k in g.door_open.size():
		g.door_open[k] = true # a door over the goal is open by the time water lands
	for k in g.cup_open.size():
		g.cup_open[k] = true
	var open_segs := Levels.segments(g, [], true)
	sim.reset(n, Rect2(gr.position.x + 10, gr.position.y - 200, gr.size.x - 20, gr.size.y + 190))
	sim.set_segments(open_segs[0], open_segs[1])
	for f in 900:
		sim.step_once()
	var inside: int = sim.count_in_rect(gr)
	var surface := 99999.0
	for p in sim.get_positions():
		if gr.has_point(p):
			surface = minf(surface, p.y)
	var fill := (gr.end.y - surface) / gr.size.y
	var ok := inside == n and fill < 0.9
	print("%s  goal capacity: %d of %d inside (%.1f%%), %d%% full  %s" % [lv.id, inside, n, 100.0 * inside / n, int(fill * 100), "ok" if ok else "FAIL"])
	if not ok:
		fails += 1

	# Designer solution: fits the ink and gets 3 stars.
	var lines: Array = []
	var ink := 0.0
	for l in lv.get("solution", []):
		var pl := PackedVector2Array(l)
		lines.append(pl)
		ink += Levels.line_length(pl)
	# The solution must be drawable: nothing inside no-draw zones or the start tank.
	for l in lines:
		for k in range(l.size() - 1):
			var steps_n := int(l[k].distance_to(l[k + 1]) / 6.0) + 1
			for j in steps_n + 1:
				var p: Vector2 = l[k].lerp(l[k + 1], float(j) / steps_n)
				if Levels.blocked_point(g, p):
					print("%s  solution crosses a no-draw area near %s: FAIL" % [lv.id, p.round()])
					fails += 1
					break
	var r := run_level(g, lines)
	var st := Levels.stars_for(g, r.pct, r.markers_ok)
	var ink_ok: bool = ink <= g.ink
	print("%s  solution: %.1f%% in goal, rings %s, doors %s, %d stars, ink %d of %d, %.1fs  %s" % [
		lv.id, r.pct, r.rings, r.doors, st, int(ink), int(g.ink), r.time, "ok" if st == 3 and ink_ok else "FAIL"])
	if st < 3 or not ink_ok:
		fails += 1
	if r.pct < 100.0:
		print("%s  missed drops at %s" % [lv.id, r.strays])
	# And with no lines at all, the level must not pass by itself.
	var r0 := run_level(g, [])
	var st0 := Levels.stars_for(g, r0.pct, r0.markers_ok)
	print("%s  no lines: %.1f%%, rings %s, %d stars  %s" % [lv.id, r0.pct, r0.rings, st0, "ok" if st0 == 0 else "TOO EASY"])
	if st0 > 0:
		fails += 1
	sim.free()
	return fails


## Plays a level headless with the given lines, the same way the game does.
static func run_level(g: Dictionary, lines: Array) -> Dictionary:
	var sim := Levels.make_sim()
	var n: int = g.count
	Levels.reset_movers(g)
	for k in g.door_open.size():
		g.door_open[k] = false
	for k in g.cup_open.size():
		g.cup_open[k] = false
	if g.get("open_all", false): # skip test: doors start open
		for k in g.door_open.size():
			g.door_open[k] = true
		for k in g.cup_open.size():
			g.cup_open[k] = true
	Levels.fill_tanks(sim, g)
	var closed := Levels.segments(g, lines, false)
	sim.set_segments(closed[0], closed[1])
	for f in 120: # water settles during the countdown
		sim.step_once()
	var base := Levels.static_segments(g, lines, true)
	var open := Levels.add_movers(g, base)
	sim.set_segments(open[0], open[1])
	var mk: Array = Levels.sim_markers(g)
	sim.set_markers(mk[0], mk[1])
	var moving: bool = Levels.has_motion(g)
	var has_keys: bool = not g.keys.is_empty()
	var has_cups: bool = not g.cups.is_empty()
	var calm := 0
	var steps := 0
	var last_goal := -1
	for f in STEPS_MAX:
		# Same order as the game: update moving parts and doors, then step.
		var changed := false
		if has_keys and not Levels.update_doors(g, sim.get_marker_counts()).is_empty():
			changed = true
		if has_cups and not Levels.update_cups(g, sim).is_empty():
			changed = true
		if changed:
			base = Levels.static_segments(g, lines, true)
			moving = true # push the new walls below
		if moving:
			g.t = f / 60.0
			Levels.update_movers(g, sim, 1)
			var s := Levels.add_movers(g, base)
			sim.set_segments(s[0], s[1])
			moving = Levels.has_motion(g)
		sim.step_once()
		steps = f
		if f % 15 == 0:
			var tank_empty: bool = Levels.in_tanks(sim, g) == 0
			var in_goal: int = sim.count_in_rect(g.goal)
			var steady := in_goal == last_goal
			last_goal = in_goal
			if tank_empty and steady and sim.get_average_speed() < 0.25 and not Levels.parts_busy(g):
				calm += 15
				if calm >= Levels.calm_needed(g) * 60.0:
					break
			else:
				calm = 0
	var pct: float = 100.0 * sim.count_in_rect(g.goal) / n
	var counts: PackedInt32Array = sim.get_marker_counts()
	var ok := true
	var rings := []
	for i in g.markers.size():
		var c: int = counts[i]
		var hit: bool = c >= n * Levels.MARKER_NEED
		rings.append(int(100.0 * c / n))
		ok = ok and hit
	var doors := []
	for k in g.cups.size():
		doors.append(g.cup_open[k])
	var keys := []
	for k in g.keys.size():
		doors.append(g.door_open[k])
		keys.append(int(100.0 * counts[g.markers.size() + k] / n))
	# Where the water that missed the goal ended up (design aid).
	var strays := []
	for p in sim.get_positions():
		if not g.goal.has_point(p) and strays.size() < 12:
			strays.append(p.round())
	sim.free()
	return {"pct": pct, "markers_ok": ok, "rings": rings, "doors": doors, "keys": keys, "time": steps / 60.0, "strays": strays}
