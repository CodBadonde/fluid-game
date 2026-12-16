extends SceneTree
## The "how hard" test: gives each level a difficulty number by simulating many
## players. Moving parts, keys and cups all work normally.
##   godot --headless --path game -s res://tools/difficulty.gd [-- 3-4 3-5]
##
## 1. Random players: TRIES random layouts of one to three straight lines (each
##    fits the ink and stays out of blocked areas). How many pass (1 star or
##    more) and how many score 3 stars?
## 2. A determined player: starting from the best random layout, nudge it up to
##    SEARCH times, keeping improvements, and note how many goes it took to pass.
## Difficulty (1 to 10) blends the two: 1 means most random layouts pass, 10
## means nothing random passed and the search didn't find a pass either. It's a
## guide for ordering levels within a world, not an exact measure.

const RC := preload("res://tools/rules_check.gd")
const SK := preload("res://tools/skip_check.gd")
const TRIES := 40
const SEARCH := 40


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for i in Levels.count():
		var lv: Dictionary = Levels.get_level(i)
		if not only.is_empty() and not only.has(lv.id):
			continue
		seed(lv.id.hash())
		var g := Levels.build(lv)
		var sk = SK.new()
		var pass_n := 0
		var three_n := 0
		var best_sc := -1.0
		var best: Array = []
		for k in TRIES:
			var lines := _layout(g, sk)
			if lines.is_empty():
				continue
			var r: Dictionary = RC.run_level(g, lines)
			var st := Levels.stars_for(g, r.pct, r.markers_ok)
			if st >= 1:
				pass_n += 1
			if st >= 3:
				three_n += 1
			var sc := _score(r)
			if sc > best_sc:
				best_sc = sc
				best = lines
		var found := -1
		if pass_n > 0:
			found = 0
		var step := 70.0
		var k2 := 0
		while found < 0 and k2 < SEARCH and not best.is_empty():
			k2 += 1
			var cand: Array = sk._nudge(best, step)
			step = maxf(12.0, step * 0.95)
			if not sk._fits(g, cand):
				continue
			var r: Dictionary = RC.run_level(g, cand)
			var sc := _score(r)
			if Levels.stars_for(g, r.pct, r.markers_ok) >= 1:
				found = k2
			if sc > best_sc:
				best_sc = sc
				best = cand
		var rate := float(pass_n) / TRIES
		var d := 10.0
		if rate > 0.0:
			d = clampf(1.0 + 7.0 * (1.0 - sqrt(rate / 0.5)), 1.0, 8.0)
		elif found > 0:
			d = 8.0 + float(found) / SEARCH * 1.5
		print("%s  %-22s difficulty %4.1f   random players: %2d/%d pass, %2d get 3 stars   search: %s" % [
			lv.id, lv.name, d, pass_n, TRIES, three_n,
			"passed at once" if found == 0 else ("passed after %d goes" % found if found > 0 else "no pass found")])
		sk.free() if sk is Node else null
	quit()


func _score(r: Dictionary) -> float:
	var sc: float = r.pct + (100.0 if r.markers_ok else 0.0)
	for v in r.rings:
		sc += minf(v, 10) * 3.0
	for v in r.get("keys", []):
		sc += minf(v, 10) * 3.0
	return sc


## One to three random straight lines that fit the ink and avoid blocked areas.
func _layout(g: Dictionary, sk) -> Array:
	for attempt in 60:
		var out := []
		for k in randi_range(1, 3):
			var a := Vector2(randf_range(12, Levels.W - 12), randf_range(380, 1150))
			var b := a + Vector2(randf_range(-420, 420), randf_range(30, 300))
			b.x = clampf(b.x, 12, Levels.W - 12)
			b.y = clampf(b.y, 150, Levels.PLAY_H - 30)
			out.append(PackedVector2Array([a.round(), b.round()]))
		if sk._fits(g, out):
			return out
	return []
