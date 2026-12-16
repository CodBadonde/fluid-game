class_name Scenery
## A recognisable background scene for each world, drawn in code with only that
## world's two background tones (Clean pour rule: worlds swap only BG and BG2).
## Flat shapes, drawn once (call it from a _draw that only redraws on resize).
##
##   Scenery.draw(self, world_index, screen_rect, bg, bg2)
##
## Themes by world index: 0 meadow, 1 coast, 2 mountains, 3 dunes, 4 woods, 5 storm, then repeat.
## Everything sits in the lower and upper thirds, so the middle (where water and
## lines are) stays calm.

const THEMES := ["meadow", "coast", "mountains", "dunes", "woods", "storm"]


static func theme_of(world: int) -> String:
	return THEMES[world % THEMES.size()]


static func draw(ci: CanvasItem, world: int, r: Rect2, bg: Color, bg2: Color) -> void:
	# Soft vertical fade between the two tones.
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([bg, bg, bg2, bg2]))
	var mid := bg2.darkened(0.025)
	var deep := bg2.darkened(0.065)
	match theme_of(world):
		"meadow":
			_sun(ci, Vector2(600, 300), 170, mid)
			_hills(ci, r, r.end.y - 300, 34, 0.010, 1.2, mid)
			_trees(ci, [Vector2(90, r.end.y - 296), Vector2(140, r.end.y - 284), Vector2(640, r.end.y - 318)], deep)
			_hills(ci, r, r.end.y - 220, 30, 0.012, 0.0, deep)
		"coast":
			_sun(ci, Vector2(170, 280), 120, mid)
			_clouds(ci, r, [Vector2(520, 210)], mid)
			# Sea horizon with gentle wave lines, a cliff on the right.
			var sea := r.end.y - 330
			ci.draw_rect(Rect2(r.position.x, sea, r.size.x, r.end.y - sea), mid)
			for k in 3:
				var y := sea + 40 + k * 46
				var pts := PackedVector2Array()
				var x := r.position.x
				while x <= r.end.x + 20:
					pts.append(Vector2(x, y + sin(x * 0.03 + k) * 5))
					x += 20
				ci.draw_polyline(pts, bg, 4.0, true)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, sea - 170), Vector2(r.end.x - 120, sea - 150),
				Vector2(r.end.x - 170, sea - 60), Vector2(r.end.x - 200, r.end.y), Vector2(r.end.x, r.end.y)]), deep)
			_hills(ci, r, r.end.y - 150, 18, 0.02, 2.0, deep)
		"mountains":
			_sun(ci, Vector2(560, 260), 110, mid)
			var base := r.end.y - 260
			var peaks := [[r.position.x - 60, 340], [120, 470], [330, 380], [520, 520], [r.end.x + 60, 360]]
			for pk in peaks:
				var h: float = pk[1]
				ci.draw_colored_polygon(PackedVector2Array([Vector2(pk[0] - h * 0.75, base), Vector2(pk[0], base - h), Vector2(pk[0] + h * 0.75, base)]), mid)
			ci.draw_rect(Rect2(r.position.x, base - 1, r.size.x, r.end.y - base + 1), mid)
			# Snow caps in the light tone.
			for pk in peaks:
				var top := Vector2(pk[0], base - pk[1])
				var hh: float = pk[1]
				var k := 52.0 / hh
				ci.draw_colored_polygon(PackedVector2Array([top, top + Vector2(hh * 0.75 * k, 52), top + Vector2(12, 40), top + Vector2(-8, 54), top + Vector2(-hh * 0.75 * k, 52)]), bg)
			_hills(ci, r, r.end.y - 180, 26, 0.009, 0.4, deep)
		"dunes":
			_sun(ci, Vector2(360, 330), 210, mid)
			_hills(ci, r, r.end.y - 330, 60, 0.006, 0.8, mid)
			_hills(ci, r, r.end.y - 220, 44, 0.008, 2.4, deep)
		"woods":
			_sun(ci, Vector2(520, 250), 120, mid)
			# A far row of tall pines, then a near row on a low bank.
			var far := r.end.y - 290
			var x := r.position.x - 20.0
			var i := 0
			while x < r.end.x + 60:
				_pine(ci, Vector2(x, far + (i % 3) * 10), 150 + (i * 37) % 70, mid)
				x += 62 + (i * 23) % 30
				i += 1
			ci.draw_rect(Rect2(r.position.x, far, r.size.x, r.end.y - far), mid)
			_hills(ci, r, r.end.y - 190, 16, 0.011, 1.6, deep)
			for t in [[40, 230], [130, 190], [600, 250], [690, 200]]:
				_pine(ci, Vector2(t[0], r.end.y - 186), t[1], deep)
		"storm":
			# Heavy cloud banks along the top, soft rain falling from them onto rough sea.
			_bank(ci, r, r.position.y + 150, 70, 0.0, mid)
			_bank(ci, r, r.position.y + 70, 60, 1.7, deep)
			var sea := r.end.y - 260
			# Rain only in short bands under the clouds and above the sea, so the
			# middle of the screen (where the water and lines are) stays calm.
			var k := 0
			var x := r.position.x + 20.0
			while x < r.end.x:
				for band in [r.position.y + 230, sea - 170]:
					var y: float = band + (k * 53) % 60
					for n in 2:
						ci.draw_line(Vector2(x, y), Vector2(x - 10, y + 34), mid, 3.0, true)
						y += 75
				x += 56
				k += 1
			_hills(ci, r, sea, 14, 0.03, 0.5, mid)
			_hills(ci, r, sea + 70, 12, 0.035, 2.1, deep)


static func _sun(ci: CanvasItem, c: Vector2, rad: float, col: Color) -> void:
	ci.draw_circle(c, rad, col, true, -1.0, true)


static func _clouds(ci: CanvasItem, _r: Rect2, at: Array, col: Color) -> void:
	for c in at:
		var p: Vector2 = c
		for b in [[-44, 8, 28], [-10, -6, 38], [30, 6, 30], [62, 12, 20]]:
			ci.draw_circle(p + Vector2(b[0], b[1]), b[2], col, true, -1.0, true)
		ci.draw_rect(Rect2(p + Vector2(-70, 8), Vector2(152, 32)), col)


static func _hills(ci: CanvasItem, r: Rect2, y: float, amp: float, freq: float, phase: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var x := r.position.x + r.size.x * i / 32.0
		pts.append(Vector2(x, y + sin(x * freq + phase) * amp + cos(x * freq * 0.45 + phase) * amp * 0.6))
	pts.append(r.end)
	pts.append(Vector2(r.position.x, r.end.y))
	ci.draw_colored_polygon(pts, col)


static func _trees(ci: CanvasItem, at: Array, col: Color) -> void:
	for p in at:
		var b: Vector2 = p
		ci.draw_rect(Rect2(b + Vector2(-5, -36), Vector2(10, 40)), col)
		ci.draw_circle(b + Vector2(0, -58), 30, col, true, -1.0, true)


static func _pine(ci: CanvasItem, b: Vector2, h: float, col: Color) -> void:
	# Three stacked triangles on a short trunk.
	var w := h * 0.36
	ci.draw_rect(Rect2(b + Vector2(-5, -h * 0.14), Vector2(10, h * 0.14 + 4)), col)
	for k in 3:
		var base := b.y - h * 0.12 - k * h * 0.26
		var ww := w * (1.0 - k * 0.24)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(b.x - ww, base), Vector2(b.x, base - h * 0.42), Vector2(b.x + ww, base)]), col)


static func _bank(ci: CanvasItem, r: Rect2, y: float, rad: float, phase: float, col: Color) -> void:
	# A row of overlapping round puffs with a flat fill above, like a cloud ceiling.
	var x := r.position.x - rad
	var i := 0
	while x < r.end.x + rad:
		ci.draw_circle(Vector2(x, y + sin(i * 1.3 + phase) * rad * 0.3), rad * (0.8 + 0.25 * cos(i * 2.1 + phase)), col, true, -1.0, true)
		x += rad * 1.1
		i += 1
	ci.draw_rect(Rect2(r.position.x, r.position.y - 10, r.size.x, y - r.position.y + 10), col)
