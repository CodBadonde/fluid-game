class_name Levels
## Level data for World 1 and the shared geometry builder.
##
## Play area is 720 x 1320 (sim units = screen pixels). The HUD covers the top
## ~110 px, so tanks start below that. Every level is checked by
## tools/rules_check.gd: the start tank drains fully, the goal holds 100% of
## the water, and the designer solution earns 3 stars with the ink given.

const W := 720.0
const PLAY_H := 1320.0
const WALL_R := 7.0
const LINE_R := 6.0
const PEG_R := 10.0
const MARKER_R := 42.0
const MARKER_NEED := 0.10 # share of the water that must pass through a ring

const WORLDS := [
	{"name": "Spring", "bg": Color("f3efe6"), "bg2": Color("e9e2d3")},
]

# Level fields:
#   id, name, hint          text shown before the pour
#   count                   particles (max 4,000, rule 4)
#   tank  {x, w, top, floor, gate_w, gate_cx?}   start tank with a funnel floor
#   goal  Rect2             goal tank inside (walls are added round it)
#   walls [[a, b], ...]     extra fixed walls
#   pegs  [Vector2, ...]    round posts
#   markers [Vector2, ...]  gold rings the water must pass through
#   nodraw [Rect2, ...]     hatched areas you can't draw in
#   ink                     ink length in px
#   stars [one, two, three] % needed (default 50 / 80 / 95)
#   guide [[pts]]           dashed hint line (tutorial levels)
#   solution [[pts]]        designer solution, used by the rules check
const LIST := [
	{
		"id": "1-1", "name": "First pour",
		"hint": "Draw a ramp from the gate to the goal tank",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(400, 1000, 300, 300),
		"ink": 1400,
		"guide": [[Vector2(40, 440), Vector2(505, 848)]],
		"solution": [[Vector2(40, 440), Vector2(505, 848)]],
	},
	{
		"id": "1-2", "name": "Switchback",
		"hint": "Use more than one line. The score counts once the water stops",
		"count": 1100,
		"tank": {"x": 420, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(400, 1000, 300, 300),
		"walls": [[Vector2(300, 700), Vector2(720, 700)]],
		"ink": 1500,
		"solution": [
			[Vector2(712, 390), Vector2(316, 552)],
			[Vector2(12, 624), Vector2(530, 1015)],
		],
	},
	{
		"id": "1-3", "name": "Helping hand",
		"hint": "Walls help too. Ink is limited, so use them",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [[Vector2(0, 450), Vector2(600, 660)]],
		"ink": 480,
		"solution": [[Vector2(712, 671), Vector2(354, 907)]],
	},
	{
		"id": "1-4", "name": "Gold ring",
		"hint": "Send water through the gold ring",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"markers": [Vector2(600, 640)],
		"ink": 1500,
		"solution": [
			[Vector2(12, 420), Vector2(508, 585)],
			[Vector2(712, 679), Vector2(346, 883)],
		],
	},
	{
		"id": "1-5", "name": "Peg garden",
		"hint": "Pegs scatter the water. Catch it",
		"count": 1200,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(230, 1050, 260, 250),
		"pegs": [
			Vector2(330, 520), Vector2(390, 520),
			Vector2(300, 600), Vector2(360, 600), Vector2(420, 600),
			Vector2(270, 680), Vector2(330, 680), Vector2(390, 680), Vector2(450, 680),
		],
		"ink": 760,
		"solution": [
			[Vector2(100, 650), Vector2(300, 900)],
			[Vector2(620, 650), Vector2(420, 900)],
		],
	},
	{
		"id": "1-6", "name": "Two rings",
		"hint": "Every ring needs water through it",
		"count": 1200,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(220, 1050, 280, 250),
		"markers": [Vector2(80, 610), Vector2(610, 820)],
		"ink": 1500,
		"solution": [
			[Vector2(344, 436), Vector2(182, 517)],
			[Vector2(12, 671), Vector2(528, 849)],
			[Vector2(712, 865), Vector2(400, 1016)],
		],
	},
	{
		"id": "1-7", "name": "Short on ink",
		"hint": "Not much ink. Let the shelves do the work",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [
			[Vector2(720, 440), Vector2(240, 560)],
			[Vector2(0, 640), Vector2(460, 760)],
		],
		"ink": 400,
		"solution": [[Vector2(639, 662), Vector2(359, 881)]],
	},
	{
		"id": "1-8", "name": "No-draw zone",
		"hint": "You can't draw in striped areas",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"nodraw": [Rect2(120, 540, 440, 300)],
		"markers": [Vector2(670, 620)],
		"ink": 900,
		"solution": [[Vector2(12, 396), Vector2(570, 535)]],
	},
	{
		"id": "1-9", "name": "Detour",
		"hint": "Over the shelf, then under it",
		"count": 1350,
		"tank": {"x": 460, "w": 250, "floor": 350, "gate_w": 90},
		"goal": Rect2(440, 1000, 272, 300),
		"walls": [[Vector2(260, 740), Vector2(720, 740)]],
		"markers": [Vector2(80, 600), Vector2(480, 930)],
		"ink": 1300,
		"solution": [
			[Vector2(712, 480), Vector2(242, 626)],
			[Vector2(12, 634), Vector2(210, 794), Vector2(544, 974)],
		],
	},
	{
		"id": "1-10", "name": "Grand pour",
		"hint": "More water, three rings. Split the stream",
		"count": 2000,
		"tank": {"x": 190, "w": 340, "floor": 360, "gate_w": 110},
		"goal": Rect2(190, 1030, 340, 270),
		"markers": [Vector2(70, 640), Vector2(650, 640), Vector2(360, 930)],
		"ink": 1400,
		"solution": [
			[Vector2(365, 467), Vector2(192, 504)],
			[Vector2(414, 498), Vector2(607, 582)],
			[Vector2(12, 615), Vector2(329, 989)],
			[Vector2(712, 643), Vector2(397, 860)],
		],
	},
]


static func count() -> int:
	return LIST.size()


static func get_level(i: int) -> Dictionary:
	return LIST[i]


static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i].id == id:
			return i
	return -1


## Turns level data into geometry the game and the tests both use.
static func build(lv: Dictionary) -> Dictionary:
	var g := {}
	var walls: Array = [] # [a, b]
	var t: Dictionary = lv.tank
	var x0: float = t.x
	var x1: float = t.x + t.w
	var fl: float = t.floor
	var gw: float = t.gate_w
	var gcx: float = t.get("gate_cx", (x0 + x1) * 0.5)
	var ga := gcx - gw * 0.5
	var gb := gcx + gw * 0.5
	# Level rule 1: a funnel floor sloping down to the gate, so nothing is left on a ledge.
	var fh := maxf(ga - x0, x1 - gb) * 0.72
	var gy := fl + fh
	# Tank height is set from the amount of water, so every tank starts about
	# three-quarters full (settled water takes ~30 px^2 per particle).
	var n_water := int(lv.get("count", 1500))
	var funnel_area: float = (t.w + gw) * 0.5 * fh
	var need := n_water * 30.0 * 1.25
	var top: float = fl - maxf(100.0, (need - funnel_area) / (t.w - 2 * WALL_R))
	g.tank_top = top
	g.tank_block = Rect2(x0 - 16, top - 400, t.w + 32, gy + 18 - (top - 400))
	walls.append([Vector2(x0, top), Vector2(x0, fl)])
	walls.append([Vector2(x1, top), Vector2(x1, fl)])
	walls.append([Vector2(x0, fl), Vector2(ga, gy)])
	walls.append([Vector2(x1, fl), Vector2(gb, gy)])
	g.gate = [Vector2(ga, gy), Vector2(gb, gy)]
	g.gate_y = gy
	g.tank_poly = PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, fl), Vector2(gb, gy), Vector2(ga, gy), Vector2(x0, fl)])
	g.tank_outline = PackedVector2Array([Vector2(x0, top), Vector2(x0, fl), Vector2(ga, gy)])
	g.tank_outline2 = PackedVector2Array([Vector2(x1, top), Vector2(x1, fl), Vector2(gb, gy)])
	g.spawn = Rect2(x0 + 10, top + 6, t.w - 20, fl - top - 6)
	# Anything above the gate (and inside the tank's width) still counts as in the tank.
	g.tank_rect = Rect2(x0 - 4, top - 400, t.w + 8, gy - 3 - (top - 400))
	# Goal tank (level rule 3: it holds 100%, and the count area reaches its floor).
	var gr: Rect2 = lv.goal
	walls.append([gr.position, Vector2(gr.position.x, gr.end.y)])
	walls.append([Vector2(gr.end.x, gr.position.y), gr.end])
	walls.append([Vector2(gr.position.x, gr.end.y), gr.end])
	g.goal = gr
	for w in lv.get("walls", []):
		walls.append([w[0], w[1]])
	g.level_walls = lv.get("walls", [])
	g.walls = walls
	g.pegs = lv.get("pegs", [])
	g.markers = lv.get("markers", [])
	g.nodraw = lv.get("nodraw", [])
	g.ink = float(lv.get("ink", 1200))
	g.stars = lv.get("stars", [50, 80, 95])
	g.count = int(lv.get("count", 1500))
	return g


## Packs walls, gate, pegs and drawn lines into the arrays FluidSim wants.
static func segments(g: Dictionary, lines: Array, gate_open: bool) -> Array:
	var pts := PackedVector2Array()
	var radii := PackedFloat32Array()
	for w in g.walls:
		pts.append(w[0]); pts.append(w[1]); radii.append(WALL_R)
	if not gate_open:
		pts.append(g.gate[0]); pts.append(g.gate[1]); radii.append(WALL_R)
	for p in g.pegs:
		pts.append(p); pts.append(p); radii.append(PEG_R)
	for l in lines:
		if l.size() == 1:
			pts.append(l[0]); pts.append(l[0]); radii.append(LINE_R)
		for i in range(l.size() - 1):
			pts.append(l[i]); pts.append(l[i + 1]); radii.append(LINE_R)
	return [pts, radii]


## True where the player can't draw: striped zones, and inside the start tank.
static func blocked_point(g: Dictionary, p: Vector2) -> bool:
	for z in g.nodraw:
		if (z as Rect2).grow(LINE_R).has_point(p):
			return true
	return g.tank_block.has_point(p)


static func line_length(l: PackedVector2Array) -> float:
	var d := 0.0
	for i in range(l.size() - 1):
		d += l[i].distance_to(l[i + 1])
	return d


## Stars for a result. Returns 0 if the level isn't passed.
static func stars_for(g: Dictionary, pct: float, markers_ok: bool) -> int:
	if not markers_ok or pct < g.stars[0]:
		return 0
	if pct >= g.stars[2]:
		return 3
	if pct >= g.stars[1]:
		return 2
	return 1


## A fresh FluidSim with the game's settings (also used by the tests).
static func make_sim() -> Node2D:
	var sim: Node2D = ClassDB.instantiate("FluidSim")
	sim.world_size = Vector2(W, PLAY_H)
	sim.radius = 19.0
	sim.particle_draw_radius = 15.0
	sim.max_substeps = 1
	return sim
