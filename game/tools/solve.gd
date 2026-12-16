extends SceneTree
## Design aid: improves a level's designer solution by trial and error.
##   godot --headless --path game -s res://tools/solve.gd -- <id> [iterations] [seed]
## Nudges the line end points, keeps changes that score better, and prints
## the best lines found (paste them into levels.gd as "solution").

const RC := preload("res://tools/rules_check.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0]
	var iters := int(args[1]) if args.size() > 1 else 40
	seed(int(args[2]) if args.size() > 2 else 1)
	var lv: Dictionary = Levels.get_level(Levels.index_of(id))
	var g := Levels.build(lv)
	var best: Array = []
	for l in lv.get("solution", []):
		best.append(PackedVector2Array(l))
	var best_score := _score(g, best)
	print("%s start %.1f" % [id, best_score])
	var step := 50.0
	for it in iters:
		var cand: Array = []
		for l in best:
			cand.append(PackedVector2Array(l))
		# Move one or two points.
		for k in randi_range(1, 2):
			var li := randi() % cand.size()
			var pl: PackedVector2Array = cand[li]
			var pi := randi() % pl.size()
			var p := pl[pi] + Vector2(randf_range(-step, step), randf_range(-step, step))
			p.x = clampf(p.x, 12, Levels.W - 8)
			p.y = clampf(p.y, 140, Levels.PLAY_H - 20)
			p = p.round() # score exactly the lines that get printed
			pl[pi] = p
			cand[li] = pl
		var ink := 0.0
		var bad := false
		for l in cand:
			ink += Levels.line_length(l)
			for k2 in range(l.size() - 1):
				var n := int(l[k2].distance_to(l[k2 + 1]) / 6.0) + 1
				for j in n + 1:
					if Levels.blocked_point(g, l[k2].lerp(l[k2 + 1], float(j) / n)):
						bad = true
		if ink > g.ink * 0.97 or bad:
			continue
		var sc := _score(g, cand)
		if sc > best_score:
			best_score = sc
			best = cand
			print("%s it %d: %.1f" % [id, it, sc])
		if best_score >= 199.0 + 20.0 * g.keys.size():
			break
		step = maxf(12.0, step * 0.985)
	var out := []
	for l in best:
		var pts := []
		for p in l:
			pts.append("Vector2(%d, %d)" % [roundi(p.x), roundi(p.y)])
		out.append("[" + ", ".join(pts) + "]")
	print("%s BEST %.1f solution: [%s]" % [id, best_score, ", ".join(out)])
	quit()


## Score: % in goal, plus 100 once every ring is hit (so rings come first).
func _score(g: Dictionary, lines: Array) -> float:
	var r: Dictionary = RC.run_level(g, lines)
	var s: float = r.pct
	if r.markers_ok:
		s += 100.0
	else:
		for v in r.rings:
			s += minf(v, 10) * 3.0 # partial credit towards each ring
	for v in r.keys:
		s += minf(v, 10) * 2.0 # and towards each key ring
	return s
