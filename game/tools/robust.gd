extends SceneTree
## Design aid: how forgiving is each level? Replays each designer solution with
## every point nudged by up to 8 px (3 random tries) and prints the worst and
## average scores. Players never draw the exact line, so a level whose score
## collapses when a line moves a few pixels is too fiddly.
##   godot --headless --path game -s res://tools/robust.gd [-- 2-1 2-2]

const RC := preload("res://tools/rules_check.gd")
const TRIES := 3
const NUDGE := 8.0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	seed(7)
	for i in Levels.count():
		var lv: Dictionary = Levels.get_level(i)
		if only.size() > 0 and not only.has(lv.id):
			continue
		var g := Levels.build(lv)
		var worst := 999.0
		var total := 0.0
		var stars_ok := 0
		for t in TRIES:
			var lines: Array = []
			for l in lv.solution:
				var pl := PackedVector2Array()
				for p in l:
					pl.append((p + Vector2(randf_range(-NUDGE, NUDGE), randf_range(-NUDGE, NUDGE))).round())
				lines.append(pl)
			var r: Dictionary = RC.run_level(g, lines)
			var st := Levels.stars_for(g, r.pct, r.markers_ok)
			var sc: float = r.pct if r.markers_ok else 0.0
			worst = minf(worst, sc)
			total += sc
			if st == 3:
				stars_ok += 1
		print("%s  worst %.1f%%  average %.1f%%  3 stars in %d of %d%s" % [lv.id, worst, total / TRIES, stars_ok, TRIES, "  FIDDLY" if stars_ok < TRIES else ""])
	quit()
