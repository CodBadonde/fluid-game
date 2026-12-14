class_name Mech
## Drawing for the level mechanics added after World 1: traps, key rings and
## doors, sliders and wheels. The physics side lives in Levels (walls, doors and
## moving parts all become segments for FluidSim).
##
## Art rules: flat shapes from the palette only, and never colour alone, so
## traps are striped and carry a cross, keys carry a key shape and doors a
## padlock, and moving parts show their path.


## Behind the water: trap stripes, moving-part paths, key rings and the dotted
## link from each key ring to its door.
static func draw_back(ci: CanvasItem, g: Dictionary, looking: bool, key_frac: Array, now: float) -> void:
	if not g.wind.is_empty():
		_draw_wind(ci, g, looking, now)
	for k in range(1, g.tanks.size()):
		ci.draw_colored_polygon(g.tanks[k].poly, Pal.GLASS)
	for k in g.cups.size():
		var cr: Rect2 = g.cups[k].rect
		ci.draw_rect(cr, Pal.GLASS)
		# The fill line: fill the cup this far and its floor opens.
		var y := cup_line_y(g, k)
		if not g.cup_open[k]:
			ci.draw_dashed_line(Vector2(cr.position.x + 8, y), Vector2(cr.end.x - 8, y), Pal.GOLD, 6.0, 14.0, true, true)
			ci.draw_dashed_line(Vector2(cr.position.x + 8, y), Vector2(cr.end.x - 8, y), Color(Pal.INK, 0.5), 2.0, 14.0, true, true)
			# Small arrow heads at both ends point at the line.
			for side in [cr.position.x - 22, cr.end.x + 22]:
				var dir := 1.0 if side < cr.position.x else -1.0
				var tip := Vector2(side + dir * 12, y)
				ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-dir * 14, -9), tip + Vector2(-dir * 14, 9)]), Pal.INK)
		if g.cups[k].has("door") and not g.cup_open[k]:
			var d: Array = g.cups[k].door
			ci.draw_dashed_line(cr.get_center(), (d[0] + d[1]) * 0.5, Color(Pal.INK, 0.25), 4.0, 14.0, true, true)
	for tr: Rect2 in g.traps:
		_stripes(ci, tr, Color(Pal.INK, 0.16), 34.0, 14.0)
		# A cross badge above the trap (the goal has its label there too).
		var c := Vector2(tr.get_center().x, tr.position.y - 30)
		ci.draw_circle(c, 20, Pal.INK, true, -1.0, true)
		ci.draw_line(c + Vector2(-8, -8), c + Vector2(8, 8), Pal.WHITE, 5.0, true)
		ci.draw_line(c + Vector2(8, -8), c + Vector2(-8, 8), Pal.WHITE, 5.0, true)
	for k in g.movers.size():
		var m: Dictionary = g.movers[k]
		if m.has("slider"):
			# The track: where the bar's middle travels, with a dot at each end.
			var mid: Vector2 = (m.slider[0] + m.slider[1]) * 0.5
			var mv: Vector2 = m.move
			ci.draw_dashed_line(mid, mid + mv, Pal.INK_SOFT, 5.0, 16.0, true, true)
			ci.draw_circle(mid, 7, Pal.INK_SOFT, true, -1.0, true)
			ci.draw_circle(mid + mv, 7, Pal.INK_SOFT, true, -1.0, true)
			_ghost_bar(ci, m.slider[0] + mv, m.slider[1] + mv)
		elif m.has("tipper"):
			_draw_tipper_back(ci, g, m, k)
			if m.has("door") and g.mstate[k].opened < 0.0:
				ci.draw_dashed_line(m.tipper, (m.door[0] + m.door[1]) * 0.5, Color(Pal.INK, 0.25), 4.0, 14.0, true, true)
		elif m.has("car"):
			_draw_car_back(ci, g, m, k)
		elif m.has("seesaw"):
			# Ghost of the plank at its other lean, so players can see it rocks.
			var mx := float(m.get("max", Levels.SEESAW_MAX))
			var a := Levels.mover_angle(g, k)
			var other := -mx if a > 0.0 else mx
			var d := Vector2(cos(other), sin(other)) * float(m.len)
			_ghost_bar(ci, m.seesaw - d, m.seesaw + d)
			if m.has("door"):
				ci.draw_dashed_line(m.seesaw, (m.door[0] + m.door[1]) * 0.5, Color(Pal.INK, 0.25), 4.0, 14.0, true, true)
		else:
			var c: Vector2 = m.wheel
			var r := float(m.r) + Levels.WALL_R + 6.0
			ci.draw_circle(c, r, Color(Pal.INK, 0.05), true, -1.0, true)
			ci.draw_arc(c, r, 0, TAU, 64, Color(Pal.INK, 0.4), 3.0, true)
			# Arrow heads on the rim show which way it turns.
			var dir := signf(float(m.speed))
			for j in 3:
				var a := TAU * j / 3.0 + 0.4
				var p := c + Vector2(cos(a), sin(a)) * r
				var tng := Vector2(-sin(a), cos(a)) * dir
				var nrm := Vector2(cos(a), sin(a))
				ci.draw_colored_polygon(PackedVector2Array([p + tng * 14, p - tng * 6 + nrm * 10, p - tng * 6 - nrm * 10]), Color(Pal.INK, 0.45))
	for k in g.keys.size():
		var key: Dictionary = g.keys[k]
		var c: Vector2 = key.at
		var door: Array = key.door
		var open: bool = g.door_open[k]
		var r := Levels.MARKER_R
		if not open:
			ci.draw_dashed_line(c, (door[0] + door[1]) * 0.5, Color(Pal.INK, 0.25), 4.0, 14.0, true, true)
		if open:
			ci.draw_circle(c, r, Pal.GOLD, true, -1.0, true)
			ci.draw_circle(c, r, Pal.INK, false, 4.0, true)
		else:
			ci.draw_circle(c, r, Pal.GOLD, false, 7.0, true)
			if looking:
				var ph := fmod(now + k * 0.5, 1.6) / 1.6
				ci.draw_circle(c, r + 6 + 30 * ph, Color(Pal.GOLD, 0.8 * (1.0 - ph)), false, 5.0, true)
			var f: float = key_frac[k] if k < key_frac.size() else 0.0
			if f > 0.0:
				ci.draw_arc(c, r - 12, -PI / 2, -PI / 2 + TAU * f, 32, Pal.GOLD, 10.0, true)
		draw_key(ci, c, 1.0, Pal.INK)


## Wind: faint streaks with arrow heads drifting the way it blows. Before the
## pour they show the wind to come; during it they follow its strength, and they
## fade away once it has died down.
static func wind_shown(g: Dictionary, looking: bool) -> float:
	if not looking:
		return g.wind_now
	if g.wind.get("mode", "steady") == "gust":
		return float(g.wind.x) * 0.6
	return Levels.wind_target(g)


## Moves the streaks on by one frame. Their position is kept (not worked out
## from the clock), so a change in strength or direction never makes them jump.
static func advance_wind(g: Dictionary, looking: bool, delta: float) -> void:
	if g.wind.is_empty():
		return
	var full := maxf(absf(float(g.wind.x)), 0.001)
	g.wind_phase = float(g.get("wind_phase", 0.0)) + delta * 480.0 * wind_shown(g, looking) / full


static func _draw_wind(ci: CanvasItem, g: Dictionary, looking: bool, _now: float) -> void:
	var full := absf(float(g.wind.x))
	var w := wind_shown(g, looking)
	var k := clampf(absf(w) / maxf(full, 0.001), 0.0, 1.0)
	if k < 0.02:
		return
	var dir := signf(w)
	var a := 0.22 * k
	var phase := float(g.get("wind_phase", 0.0))
	for i in 14:
		var y := 170.0 + fmod(i * 337.0, 1000.0)
		var sl := 50.0 + fmod(i * 53.0, 50.0)
		var x := fposmod(i * 211.0 + phase * (0.8 + 0.05 * (i % 5)), Levels.W + 200.0) - 100.0
		var tail := Vector2(x - dir * sl, y)
		var head := Vector2(x, y)
		ci.draw_line(tail, head, Color(Pal.INK, a), 4.0, true)
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(dir * 10, 0), head + Vector2(-dir * 2, -7), head + Vector2(-dir * 2, 7)]), Color(Pal.INK, a))


## Where a cup's fill line sits (settled water takes about 30 px^2 a drop).
static func cup_line_y(g: Dictionary, k: int) -> float:
	var cr: Rect2 = g.cups[k].rect
	var inner := cr.size.x - 2.0 * Levels.WALL_R
	return maxf(cr.position.y + 10.0, cr.end.y - Levels.WALL_R - Levels.cup_need(g, k) * 30.0 / inner)


## In front of the water: doors (with padlocks), cup floors, extra gates and the moving parts.
static func draw_front(ci: CanvasItem, g: Dictionary, door_anim: Array, cup_anim: Array, gate_anim: float) -> void:
	for k in range(1, g.tanks.size()):
		var ga: Vector2 = g.tanks[k].gate[0]
		var gb: Vector2 = g.tanks[k].gate[1]
		var col := Pal.INK.lightened(0.4)
		if gate_anim <= 0.0:
			UI.draw_capsule(ci, ga, gb, Levels.WALL_R, col)
		elif gate_anim < 1.0:
			var mid := ga.lerp(gb, 0.5)
			UI.draw_capsule(ci, ga, ga.lerp(mid, 1.0 - gate_anim), Levels.WALL_R, col)
			UI.draw_capsule(ci, gb, gb.lerp(mid, 1.0 - gate_anim), Levels.WALL_R, col)
	for k in g.cups.size():
		var cr: Rect2 = g.cups[k].rect
		var t: float = cup_anim[k] if k < cup_anim.size() else 0.0
		_door(ci, Vector2(cr.position.x, cr.end.y), cr.end, t, false)
		if g.cups[k].has("door"):
			_door(ci, g.cups[k].door[0], g.cups[k].door[1], t, true)
	for k in g.keys.size():
		_door(ci, g.keys[k].door[0], g.keys[k].door[1], door_anim[k] if k < door_anim.size() else 0.0, true)
	for s in Levels.mover_segments(g):
		UI.draw_capsule(ci, s[0], s[1], Levels.WALL_R, Pal.INK)
	for k in g.movers.size():
		var m: Dictionary = g.movers[k]
		if m.has("wheel"):
			ci.draw_circle(m.wheel, 15, Pal.INK, true, -1.0, true)
			ci.draw_circle(m.wheel, 6, Pal.GOLD, true, -1.0, true)
		elif m.has("seesaw"):
			if m.has("door"):
				_door(ci, m.door[0], m.door[1], Levels.seesaw_door(g, k), true)
			ci.draw_circle(m.seesaw, 13, Pal.INK, true, -1.0, true)
			ci.draw_circle(m.seesaw, 5, Pal.GOLD, true, -1.0, true)
		elif m.has("tipper"):
			if m.has("door"):
				var op: float = g.mstate[k].opened
				var t := 0.0 if op < 0.0 else clampf((g.t - op) * 3.0, 0.0, 1.0)
				_door(ci, m.door[0], m.door[1], t, true)
			# The hinge it tips over on.
			var hp := Levels.tipper_hinge(m)
			ci.draw_circle(hp, 12, Pal.INK, true, -1.0, true)
			ci.draw_circle(hp, 5, Pal.GOLD, true, -1.0, true)


## A cable car behind the water: the cable with a wheel at each end, the hangers,
## the bucket's glass, its fill line while it waits, and a ghost at the far end.
static func _draw_car_back(ci: CanvasItem, g: Dictionary, m: Dictionary, k: int) -> void:
	var up := Vector2(0, float(m.h) * 0.5 + 46.0)
	var a: Vector2 = Vector2(m.car) - up
	var b: Vector2 = Vector2(m.to) - up
	ci.draw_line(a, b, Pal.INK_SOFT, 4.0, true)
	for p in [a, b]:
		ci.draw_circle(p, 11, Pal.INK_SOFT, true, -1.0, true)
		ci.draw_circle(p, 4, Pal.GOLD, true, -1.0, true)
	var far := Levels.car_rect(m, m.to)
	ci.draw_rect(far, Color(Pal.INK, 0.04))
	ci.draw_rect(far, Color(Pal.INK, 0.3), false, 3.0, true)
	var c := Levels.car_pos(g, k)
	var rc := Levels.car_rect(m, c)
	var hook := c - up + Vector2(0, 8)
	ci.draw_line(hook, rc.position, Pal.INK, 4.0, true)
	ci.draw_line(hook, Vector2(rc.end.x, rc.position.y), Pal.INK, 4.0, true)
	ci.draw_circle(hook, 9, Pal.INK, true, -1.0, true)
	ci.draw_rect(rc, Pal.GLASS)
	if g.mstate[k].go >= 0.0:
		return
	# The fill line: fill the bucket this far and it sets off.
	var inner := rc.size.x - 2.0 * Levels.WALL_R
	var y := maxf(rc.position.y + 10.0, rc.end.y - Levels.WALL_R - Levels.car_need(g, m) * 30.0 / inner)
	ci.draw_dashed_line(Vector2(rc.position.x + 8, y), Vector2(rc.end.x - 8, y), Pal.GOLD, 6.0, 14.0, true, true)
	ci.draw_dashed_line(Vector2(rc.position.x + 8, y), Vector2(rc.end.x - 8, y), Color(Pal.INK, 0.5), 2.0, 14.0, true, true)


## A tipper bucket behind the water: glass, the area it swings through, its
## fill line and a curved arrow showing which way it tips.
static func _draw_tipper_back(ci: CanvasItem, g: Dictionary, m: Dictionary, k: int) -> void:
	var zone: Array = []
	for z in g.nodraw_circles:
		if z.size() >= 4 and z[0] == Levels.tipper_hinge(m):
			zone = z
	if not zone.is_empty():
		var h: Vector2 = zone[0]
		var r: float = zone[1]
		var pts := PackedVector2Array([h])
		for i in 41:
			var a: float = zone[2] + zone[3] * i / 40.0
			pts.append(h + Vector2(cos(a), sin(a)) * r)
		ci.draw_colored_polygon(pts, Color(Pal.INK, 0.05))
		pts.append(h)
		ci.draw_polyline(pts, Color(Pal.INK, 0.4), 3.0, true)
		# Curved arrow along the swing, from the bucket's top towards where it lands.
		var dir := float(m.get("dir", 1))
		var a0 := -PI / 2 - dir * 0.75
		var a1 := -PI / 2 + dir * 0.35
		var rr := r - 18.0
		ci.draw_arc(h, rr, minf(a0, a1), maxf(a0, a1), 16, Color(Pal.INK, 0.45), 5.0, true)
		var tip := h + Vector2(cos(a1), sin(a1)) * rr
		var tng := Vector2(-sin(a1), cos(a1)) * dir
		var nrm := Vector2(cos(a1), sin(a1))
		ci.draw_colored_polygon(PackedVector2Array([tip + tng * 14, tip - tng * 6 + nrm * 10, tip - tng * 6 - nrm * 10]), Color(Pal.INK, 0.45))
	var ang := Levels.mover_angle(g, k)
	ci.draw_colored_polygon(PackedVector2Array(Levels.tipper_corners(m, ang)), Pal.GLASS)
	if ang != 0.0:
		return
	# The fill line: fill the bucket this far and it tips.
	var rc := Levels.tipper_rect(m)
	var inner := rc.size.x - 2.0 * Levels.WALL_R
	var y := maxf(rc.position.y + 10.0, rc.end.y - Levels.WALL_R - Levels.tipper_need(g, m) * 30.0 / inner)
	ci.draw_dashed_line(Vector2(rc.position.x + 8, y), Vector2(rc.end.x - 8, y), Pal.GOLD, 6.0, 14.0, true, true)
	ci.draw_dashed_line(Vector2(rc.position.x + 8, y), Vector2(rc.end.x - 8, y), Color(Pal.INK, 0.5), 2.0, 14.0, true, true)


## A door: a wall with gold studs that slides back to its first end as t goes 0 to 1.
static func _door(ci: CanvasItem, a: Vector2, b: Vector2, t: float, lock: bool) -> void:
	if t >= 1.0:
		# Open: a small stub stays at the hinge end.
		ci.draw_circle(a, Levels.WALL_R + 2, Pal.INK, true, -1.0, true)
		return
	var e := b.lerp(a, t)
	UI.draw_capsule(ci, a, e, Levels.WALL_R, Pal.INK)
	# Gold studs along the door so it reads as different from a wall.
	var n := int(a.distance_to(e) / 22.0)
	for i in n:
		var p := a.lerp(e, (i + 0.5) / maxf(1.0, n))
		ci.draw_circle(p, 3.0, Pal.GOLD, true, -1.0, true)
	if not lock:
		return
	if t <= 0.0:
		draw_lock(ci, (a + b) * 0.5)
	else:
		# The padlock pops up and away as the door opens.
		draw_lock(ci, (a + b) * 0.5 + Vector2(0, -60 * t), 1.0 - t)


## A small key: ring bow on the left, shaft and two teeth to the right.
static func draw_key(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var bow := c + Vector2(-12, 0) * s
	ci.draw_arc(bow, 9 * s, 0, TAU, 20, col, 5 * s, true)
	ci.draw_line(bow + Vector2(9, 0) * s, c + Vector2(20, 0) * s, col, 5 * s, true)
	ci.draw_line(c + Vector2(12, 0) * s, c + Vector2(12, 9) * s, col, 5 * s, true)
	ci.draw_line(c + Vector2(19, 0) * s, c + Vector2(19, 7) * s, col, 5 * s, true)


static func draw_lock(ci: CanvasItem, c: Vector2, s := 1.0) -> void:
	if s <= 0.05:
		return
	ci.draw_arc(c + Vector2(0, -8) * s, 9 * s, PI, TAU, 12, Pal.INK, 5 * s, true)
	ci.draw_rect(Rect2(c + Vector2(-14, -8) * s, Vector2(28, 22) * s), Pal.GOLD)
	ci.draw_rect(Rect2(c + Vector2(-14, -8) * s, Vector2(28, 22) * s), Pal.INK, false, 3.0 * s, true)
	ci.draw_circle(c + Vector2(0, 2) * s, 3.5 * s, Pal.INK, true, -1.0, true)


## Hatched circle for a wheel's no-draw area is drawn in draw_back; this draws
## the faint outline of where a slider ends up.
static func _ghost_bar(ci: CanvasItem, a: Vector2, b: Vector2) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * Levels.WALL_R
	var pts := PackedVector2Array([a + n, b + n, b - n, a - n, a + n])
	ci.draw_polyline(pts, Color(Pal.INK, 0.3), 3.0, true)


## Bold diagonal hazard stripes inside a rect (traps).
static func _stripes(ci: CanvasItem, rz: Rect2, col: Color, step: float, width: float) -> void:
	ci.draw_rect(rz, Color(Pal.INK, 0.05))
	var t := -rz.size.y
	while t < rz.size.x:
		var a := Vector2(rz.position.x + t, rz.end.y)
		var b := Vector2(rz.position.x + t + rz.size.y, rz.position.y)
		if a.x < rz.position.x:
			a = Vector2(rz.position.x, rz.end.y - (rz.position.x - a.x))
		if b.x > rz.end.x:
			b = Vector2(rz.end.x, rz.position.y + (b.x - rz.end.x))
		if a.distance_to(b) > 2.0:
			ci.draw_line(a, b, col, width, true)
		t += step
