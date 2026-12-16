extends SceneTree
## The skip test: can a level be won while ignoring its piece?
##   godot --headless --path game -s res://tools/skip_check.gd [-- 3-4 3-5]
##
## The level's moving parts are frozen (wheels and sliders stop, buckets never
## tip, seesaws stay put, the wind never blows) and every door starts open. A
## search then tries line layouts within the ink (obvious ramps from the gate
## to the goal, random lines, then nudges of the best) and keeps the best few.
## Those are replayed with the parts still frozen but doors working normally.
## If any gets a star, the piece can be skipped (or a key or cup sits on the
## natural path) and the level prints SKIPPABLE. Wind can be a hazard, so in a
## windy level those lines are replayed with the wind blowing too: the wind
## matters if they lose stars, or if still air can't reach 3 stars at all. Levels with only World 1
## pieces are left out. A search can miss a clever route, so passing isn't
## proof; failing is.

const RC := preload("res://tools/rules_check.gd")
const RANDOM_TRIES := 24
const NUDGES := 60


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var bad := 0
	for i in Levels.count():
		var lv: Dictionary = Levels.get_level(i)
		if not only.is_empty() and not only.has(lv.id):
			continue
		var g := Levels.build(lv)
		if not _has_piece(g):
			continue
		seed(lv.id.hash()) # each level's search is the same however it's run
		g.solution = lv.get("solution", [])
		var res := _check(g)
		var skippable: bool = res.stars > 0
		var note := ""
		# Wind can be a tool or a hazard. As a tool it matters if still air can't
		# reach 3 stars; as a hazard it matters if the best still-air lines lose
		# stars once it blows.
		if skippable and not g.wind.is_empty() and res.stars < 3:
			skippable = false
			note = "(still air can't reach 3 stars)"
		elif skippable and not g.wind.is_empty():
			var r: Dictionary = RC.run_level(g, res.lines)
			var st := Levels.stars_for(g, r.pct, r.markers_ok)
			note = "(with wind: %.1f%%, %d stars)" % [r.pct, st]
			skippable = st >= res.stars
			# The simplest still-air answer (no lines at all) counts too.
			if skippable:
				g.frozen = true
				var r0: Dictionary = RC.run_level(g, [])
				var s0 := Levels.stars_for(g, r0.pct, r0.markers_ok)
				g.frozen = false
				var r1: Dictionary = RC.run_level(g, [])
				var s1 := Levels.stars_for(g, r1.pct, r1.markers_ok)
				if s0 == 3 and s1 < 3:
					skippable = false
					note += " (no lines: %d stars in still air, %d in wind)" % [s0, s1]
		var flag := "SKIPPABLE" if skippable else "ok"
		if skippable:
			bad += 1
		print("%s  best without the piece: %.1f%%, %d stars %s  %s  %s" % [lv.id, res.pct, res.stars, note, flag, _fmt(res.lines)])
	print("SKIP CHECK: %s" % ("ALL NEED THEIR PIECES" if bad == 0 else "%d SKIPPABLE" % bad))
	quit()


static func _has_piece(g: Dictionary) -> bool:
	return Levels.has_motion(g) or not g.keys.is_empty() or not g.cups.is_empty()


func _check(g: Dictionary) -> Dictionary:
	g.frozen = true
	g.open_all = true
	var pool: Array = [] # [score, lines]
	for c in _obvious(g):
		_try(g, c, pool)
	# The designer's own lines, with the piece switched off. Not for keys and
	# cups: those lines visit the key on purpose, and the question there is
	# whether a route that ignores it opens it by accident.
	if g.keys.is_empty() and g.cups.is_empty():
		var sol: Array = []
		for l in g.solution:
			sol.append(PackedVector2Array(l))
		_try(g, sol, pool)
	for k in RANDOM_TRIES:
		_try(g, _random_lines(g), pool)
	var step := 80.0
	for k in NUDGES:
		pool.sort_custom(func(a, b): return a[0] > b[0])
		if pool.is_empty():
			break
		var base: Array = pool[randi() % mini(3, pool.size())][1]
		_try(g, _nudge(base, step), pool)
		step = maxf(15.0, step * 0.95)
	pool.sort_custom(func(a, b): return a[0] > b[0])
	# Replay the best few with doors working normally (parts still frozen).
	g.open_all = false
	var best := {"pct": 0.0, "stars": 0, "lines": []}
	for k in mini(4, pool.size()):
		var r: Dictionary = RC.run_level(g, pool[k][1])
		var st := Levels.stars_for(g, r.pct, r.markers_ok)
		if st > best.stars or (st == best.stars and r.pct > best.pct):
			best = {"pct": r.pct, "stars": st, "lines": pool[k][1]}
	g.frozen = false
	return best


func _try(g: Dictionary, lines: Array, pool: Array) -> void:
	if lines.is_empty() or not _fits(g, lines):
		return
	var r: Dictionary = RC.run_level(g, lines)
	var sc: float = r.pct + (100.0 if r.markers_ok else 0.0)
	for v in r.rings:
		sc += minf(v, 10) * 3.0
	pool.append([sc, lines])


## Simple ramps a player would try first: from beside each gate to the goal.
func _obvious(g: Dictionary) -> Array:
	var out := []
	var gr: Rect2 = g.goal
	var tgt := Vector2(gr.get_center().x, gr.position.y - 30)
	for tk in g.tanks:
		var gc: Vector2 = (tk.gate[0] + tk.gate[1]) * 0.5
		for dx in [-160.0, -90.0, 90.0, 160.0]:
			var a := Vector2(clampf(gc.x + dx, 12, Levels.W - 12), gc.y + 90)
			out.append([PackedVector2Array([a, tgt])])
			out.append([PackedVector2Array([a, tgt.lerp(a, 0.25)])])
	return out


func _random_lines(g: Dictionary) -> Array:
	var out := []
	for k in randi_range(1, 2):
		var a := Vector2(randf_range(12, Levels.W - 12), randf_range(380, 1150))
		var b := a + Vector2(randf_range(-420, 420), randf_range(40, 320))
		b.x = clampf(b.x, 12, Levels.W - 12)
		b.y = clampf(b.y, 150, Levels.PLAY_H - 30)
		out.append(PackedVector2Array([a.round(), b.round()]))
	return out


func _nudge(lines: Array, step: float) -> Array:
	var out := []
	for l in lines:
		out.append(PackedVector2Array(l))
	for k in randi_range(1, 2):
		var li := randi() % out.size()
		var pl: PackedVector2Array = out[li]
		var pi := randi() % pl.size()
		var p := pl[pi] + Vector2(randf_range(-step, step), randf_range(-step, step))
		pl[pi] = Vector2(clampf(p.x, 12, Levels.W - 8), clampf(p.y, 140, Levels.PLAY_H - 20)).round()
		out[li] = pl
	return out


func _fits(g: Dictionary, lines: Array) -> bool:
	var ink := 0.0
	for l in lines:
		ink += Levels.line_length(l)
		for k in range(l.size() - 1):
			var n := int(l[k].distance_to(l[k + 1]) / 6.0) + 1
			for j in n + 1:
				if Levels.blocked_point(g, l[k].lerp(l[k + 1], float(j) / n)):
					return false
	return ink <= g.ink


static func _fmt(lines: Array) -> String:
	var out := []
	for l in lines:
		var pts := []
		for p in l:
			pts.append("%d,%d" % [roundi(p.x), roundi(p.y)])
		out.append(" ".join(pts))
	return "; ".join(out)
