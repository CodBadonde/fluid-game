extends SceneTree
## Design aid: pulls each solution line's ends back out of no-draw areas (the
## way a player's stroke would stop at the edge), then plays the clipped lines.
##   godot --headless --path game -s res://tools/clip.gd -- 5-1 5-2 ...

const RC := preload("res://tools/rules_check.gd")


func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		var lv: Dictionary = Levels.get_level(Levels.index_of(id))
		var g := Levels.build(lv)
		var out := []
		for l in lv.get("solution", []):
			var pts: Array = Array(l).duplicate()
			while pts.size() >= 2 and Levels.blocked_point(g, pts[-1]):
				pts[-1] = _pull(g, pts[-1], pts[-2])
			while pts.size() >= 2 and Levels.blocked_point(g, pts[0]):
				pts[0] = _pull(g, pts[0], pts[1])
			out.append(pts)
		var r: Dictionary = RC.run_level(g, out)
		var s := []
		for l in out:
			s.append("[" + ", ".join(l.map(func(p): return "Vector2(%d, %d)" % [roundi(p.x), roundi(p.y)])) + "]")
		print("%s  %.1f%% rings %s  [%s]" % [id, r.pct, r.rings, ", ".join(s)])
	quit()


## Moves p towards q, 4 px at a time, until it is drawable (or reaches q).
static func _pull(g: Dictionary, p: Vector2, q: Vector2) -> Vector2:
	var d := p.distance_to(q)
	var n := int(d / 4.0)
	for i in n:
		var c := p.move_toward(q, 4.0 * (i + 1) + 4.0)
		if not Levels.blocked_point(g, c):
			return c.round()
	return q
