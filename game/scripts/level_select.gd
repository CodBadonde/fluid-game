extends Screen
## Level select: a grid of one world's levels with stars and padlocks. The
## arrows beside the world name page between worlds (the grid-or-map choice is
## still open with Conor, so the grid itself is unchanged).

signal pick(index: int)
signal back

const TILE := 190.0 # full tile size; tiles shrink to fit bigger worlds
const GAP := 28.0
const MAX_COLS := 4

var tiles: Array[Button] = []
var t := 0.0
## The world on show; remembered while the game runs. Starts on the world of
## the player's next level.
static var world := -1
var prev_btn: Button
var next_btn: Button


func build() -> void:
	var back_btn := UI.button("Back", func(): back.emit(), "light", Vector2(170, 84), 32, "back")
	back_btn.name = "Back"
	ui.add_child(back_btn)
	if world < 0 or world >= Levels.world_count():
		world = Levels.world_of(SaveData.next_level())
	prev_btn = UI.button("", func(): _turn(-1), "light", Vector2(84, 84), 32, "back")
	next_btn = UI.button("", func(): _turn(1), "light", Vector2(84, 84), 32, "next")
	ui.add_child(prev_btn)
	ui.add_child(next_btn)
	_build_tiles()


func _turn(d: int) -> void:
	var w := clampi(world + d, 0, Levels.world_count() - 1)
	if w == world:
		return
	world = w
	for b in tiles:
		b.queue_free()
	tiles.clear()
	_build_tiles()
	place()
	queue_redraw()


func _build_tiles() -> void:
	Sfx.set_world(Levels.WORLDS[world]["name"])
	prev_btn.disabled = world == 0
	next_btn.disabled = world >= Levels.world_count() - 1
	var idx: Array = Levels.levels_in_world(world)
	for j in idx.size():
		var i: int = idx[j]
		var lv: Dictionary = Levels.get_level(i)
		var open := SaveData.is_unlocked(i)
		var b := UI.button("" , func(): pick.emit(i), "light", Vector2(TILE, TILE), 64)
		b.disabled = not open
		var deco := Control.new()
		deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deco.set_anchors_preset(Control.PRESET_FULL_RECT)
		deco.draw.connect(_draw_tile.bind(deco, i, open, lv))
		b.add_child(deco)
		ui.add_child(b)
		tiles.append(b)
		# Tiles pop in one after another when the screen opens.
		b.pivot_offset = Vector2(TILE, TILE) * 0.5
		if SaveData.reduce_motion:
			continue
		b.scale = Vector2(0.5, 0.5)
		var tw := b.create_tween()
		tw.tween_interval(0.18 + j * 0.035)
		tw.tween_property(b, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func place() -> void:
	var bb: Control = ui.get_node("Back")
	bb.position = Vector2(left_x + 20, safe_top + 24)
	bb.size = bb.custom_minimum_size
	prev_btn.position = Vector2(30, safe_top + 140)
	prev_btn.size = prev_btn.custom_minimum_size
	next_btn.position = Vector2(720 - 30 - 84, safe_top + 140)
	next_btn.size = next_btn.custom_minimum_size
	# Up to 12 levels: 3 columns of big tiles. More (up to 20): 4 columns by 5 rows.
	# Tiles shrink only as much as needed to fit between the header and the
	# bottom of the safe area.
	var n := tiles.size()
	var cols := 3 if n <= 12 else MAX_COLS
	var rows := maxi(1, ceili(n / float(cols)))
	var top := safe_top + 300.0
	var avail_h := safe_bottom - 30.0 - top
	var tile := minf(TILE, (680.0 + GAP) / cols - GAP)
	tile = minf(tile, (avail_h + GAP) / rows - GAP)
	var gap := GAP * tile / TILE
	var grid_w := cols * tile + (cols - 1) * gap
	var grid_h := rows * tile + (rows - 1) * gap
	var x0 := 360 - grid_w * 0.5
	var y0 := maxf(top, minf(720 - grid_h * 0.5 + 80, safe_bottom - 30.0 - grid_h))
	for i in n:
		var r := i / cols
		var c := i % cols
		var x := x0 + c * (tile + gap)
		if r == rows - 1 and n % cols != 0:
			# centre the last row
			var n_last := n % cols
			x = 360 - (n_last * tile + (n_last - 1) * gap) * 0.5 + c * (tile + gap)
		tiles[i].position = Vector2(x, y0 + r * (tile + gap))
		tiles[i].custom_minimum_size = Vector2(tile, tile)
		tiles[i].size = Vector2(tile, tile)
		tiles[i].pivot_offset = Vector2(tile, tile) * 0.5


func _process(delta: float) -> void:
	t += delta
	var nxt: int = Levels.levels_in_world(world).find(SaveData.next_level())
	if nxt >= 0 and nxt < tiles.size():
		tiles[nxt].get_child(0).queue_redraw()


func _draw() -> void:
	var wd: Dictionary = Levels.WORLDS[world]
	Scenery.draw(self, world, Rect2(left_x, top_y, right_x - left_x, bottom_y - top_y), wd.bg, wd.bg2)
	var f := Pal.get_font()
	draw_string(f, Vector2(0, safe_top + 200), "World %d  ·  %s" % [world + 1, wd.name], HORIZONTAL_ALIGNMENT_CENTER, 720, 52, Pal.INK)
	star_pill(self, Vector2(right_x - 24, safe_top + 34), "%d / %d" % [SaveData.total_stars(), Levels.count() * 3])
	# Completionist count: levels poured at 100%.
	draw_drop(self, Vector2(250, safe_top + 252), 16, true)
	draw_string(f, Vector2(274, safe_top + 264), "Perfect pours  %d / %d" % [SaveData.perfect_count(), Levels.count()], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Pal.INK)


## A water drop with a tick: the badge for a 100% pour.
static func draw_drop(ci: CanvasItem, c: Vector2, r: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := -PI * 0.25 + i * (PI * 1.5) / 23.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(c + Vector2(0, -r * 1.75))
	ci.draw_colored_polygon(pts, Pal.WATER if filled else Color(Pal.INK, 0.1))
	pts.append(pts[0])
	ci.draw_polyline(pts, Pal.INK, maxf(2.0, r * 0.14), true)
	if filled:
		ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.45, r * 0.05), c + Vector2(-r * 0.1, r * 0.4), c + Vector2(r * 0.5, -r * 0.3)]), Pal.WHITE, maxf(2.0, r * 0.2), true)


func _draw_tile(ci: Control, i: int, open: bool, lv: Dictionary) -> void:
	# Drawn at full tile size and scaled down to fit smaller tiles.
	var sc := ci.size.x / TILE
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
	var s := Vector2(TILE, TILE)
	var f := Pal.get_font()
	if not open:
		# Padlock drawn in code
		var c := s * 0.5 + Vector2(0, -6)
		ci.draw_arc(c + Vector2(0, -14), 22, PI, TAU, 16, Pal.INK_SOFT, 8.0, true)
		ci.draw_rect(Rect2(c + Vector2(-32, -12), Vector2(64, 52)), Pal.INK_SOFT)
		ci.draw_circle(c + Vector2(0, 12), 7, Pal.WHITE)
		ci.draw_string(f, Vector2(0, s.y - 18), lv.id, HORIZONTAL_ALIGNMENT_CENTER, s.x, 26, Pal.INK_SOFT)
		return
	if i == SaveData.next_level() and SaveData.stars_of(lv.id) == 0:
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		ci.draw_arc(s * 0.5, s.x * 0.5 - 6 + 3 * pulse, 0, TAU, 48, Color(Pal.GOLD, 0.9), 6.0, true)
	ci.draw_string(f, Vector2(0, s.y * 0.5 + 6), lv.id, HORIZONTAL_ALIGNMENT_CENTER, s.x, 56, Pal.INK)
	var b := SaveData.best_of(lv.id)
	if b >= 0.0:
		var txt := "%.1f%%" % b
		if b >= 99.95:
			txt = "ink %d%%" % roundi(SaveData.ink_of(lv.id)) if SaveData.ink_of(lv.id) >= 0.0 else "100%"
		ci.draw_string(f, Vector2(0, 46), txt, HORIZONTAL_ALIGNMENT_CENTER, s.x, 26, Pal.INK_SOFT)
	if b >= 99.95:
		draw_drop(ci, Vector2(s.x - 32, 40), 14, true)
	var st := SaveData.stars_of(lv.id)
	for k in 3:
		UI.draw_star(ci, Vector2(s.x * 0.5 + (k - 1) * 44, s.y - 40), 18, k < st)
