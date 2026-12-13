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
const EDGE_SNAP := 60.0 # a line end this close to a side edge seals to it
const GAP_SEAL := 26.0 # a line end this close to a wall or another line joins it
const LINE_R := 6.0
const PEG_R := 10.0
const MARKER_R := 42.0
const MARKER_NEED := 0.10 # share of the water that must pass through a ring

const LEVELS_PER_WORLD := 10

# Each world swaps only its background tones (art rule). New mechanics per world:
#   Spring: lines, walls, rings, pegs, no-draw zones
#   Coast: traps (striped tanks that keep any water that falls in) and
#           key rings (send water through to open a locked door)
#   Peaks: sliders (bars that glide back and forth) and wheels (spinning arms)
const WORLDS := [
	{"name": "Spring", "bg": Color("f3efe6"), "bg2": Color("e9e2d3")},
	{"name": "Coast", "bg": Color("f5efe0"), "bg2": Color("f0e0bd")},
	{"name": "Peaks", "bg": Color("eef0ea"), "bg2": Color("dce3d8")},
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
#   traps [Rect2, ...]      striped open tanks: water that falls in is lost
#   keys [{at, door: [a, b]}]  a key ring; once 10% of the water has passed
#                           through it, its door (a wall) slides open
#   movers [...]            moving parts, timed from the moment the gate opens:
#       {slider: [a, b], move: Vector2, period: s}  a bar that glides to +move and back
#       {wheel: centre, r, arms, speed (rad/s, + is clockwise), angle}  spinning arms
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
		"solution": [[Vector2(712, 390), Vector2(333, 576)], [Vector2(12, 624), Vector2(509, 1038)]],
	},
	{
		"id": "1-3", "name": "Helping hand",
		"hint": "Walls help too. Ink is limited, so use them",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [[Vector2(0, 450), Vector2(600, 660)]],
		"ink": 480,
		"solution": [[Vector2(712, 671), Vector2(349, 955)]],
	},
	{
		"id": "1-4", "name": "Gold ring",
		"hint": "Send water through the gold ring",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"markers": [Vector2(600, 640)],
		"ink": 1500,
		"solution": [[Vector2(12, 420), Vector2(508, 585)], [Vector2(712, 679), Vector2(346, 883)]],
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
		"solution": [[Vector2(342, 473), Vector2(206, 541)], [Vector2(12, 671), Vector2(520, 882)], [Vector2(712, 865), Vector2(393, 1058)]],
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
		"solution": [[Vector2(368, 885), Vector2(639, 662), Vector2(650, 625)]],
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
		"solution": [[Vector2(712, 448), Vector2(269, 609)], [Vector2(12, 610), Vector2(230, 824), Vector2(558, 981)]],
	},
	{
		"id": "1-10", "name": "Grand pour",
		"hint": "More water, three rings. Split the stream",
		"count": 2000,
		"tank": {"x": 190, "w": 340, "floor": 360, "gate_w": 110},
		"goal": Rect2(190, 1030, 340, 270),
		"markers": [Vector2(70, 640), Vector2(650, 640), Vector2(360, 930)],
		"ink": 1400,
		"solution": [[Vector2(365, 467), Vector2(201, 492)], [Vector2(414, 498), Vector2(628, 607)], [Vector2(12, 615), Vector2(288, 990)], [Vector2(712, 643), Vector2(397, 860)]],
	},
	# ---------------------------------------------------------------- World 2: Coast
	# New: traps (2-1), key rings and doors (2-4). Then they're mixed.
	{
		"id": "2-1", "name": "Mind the trap",
		"hint": "Striped traps keep any water that falls in. Steer around them",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(40, 1060, 280, 240)],
		"ink": 1400,
		"guide": [[Vector2(40, 440), Vector2(520, 850)]],
		"solution": [[Vector2(40, 440), Vector2(520, 850)]],
	},
	{
		"id": "2-2", "name": "Between traps",
		"hint": "Land it in the middle",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(250, 1050, 220, 250),
		"traps": [Rect2(8, 1080, 220, 220), Rect2(492, 1080, 220, 220)],
		"ink": 700,
		"solution": [[Vector2(55, 472), Vector2(298, 859)]],
	},
	{
		"id": "2-3", "name": "Bridge",
		"hint": "A trap can float. Carry the water over it",
		"count": 1150,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"traps": [Rect2(200, 660, 300, 140)],
		"ink": 800,
		"solution": [[Vector2(712, 430), Vector2(170, 600)]],
	},
	{
		"id": "2-4", "name": "Key ring",
		"hint": "Water through the key ring unlocks its door",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(400, 1000, 312, 300),
		"keys": [{"at": Vector2(676, 760), "door": [Vector2(400, 1000), Vector2(712, 1000)]}],
		"ink": 1400,
		"guide": [[Vector2(40, 440), Vector2(520, 560)]],
		"solution": [[Vector2(40, 440), Vector2(520, 560)]],
	},
	{
		"id": "2-5", "name": "Locked out",
		"hint": "The key is over there. Go and get it",
		"count": 1150,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(220, 1050, 280, 250),
		"keys": [{"at": Vector2(670, 760), "door": [Vector2(220, 1050), Vector2(500, 1050)]}],
		"ink": 1100,
		"solution": [[Vector2(132, 390), Vector2(580, 657)], [Vector2(699, 852), Vector2(421, 1017)]],
	},
	{
		"id": "2-6", "name": "Key over a trap",
		"hint": "Catch the water after the key",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(520, 1000, 192, 300),
		"traps": [Rect2(200, 1060, 280, 240)],
		"keys": [{"at": Vector2(440, 700), "door": [Vector2(520, 1000), Vector2(712, 1000)]}],
		"ink": 1100,
		"solution": [[Vector2(40, 440), Vector2(347, 584)], [Vector2(300, 800), Vector2(599, 983)]],
	},
	{
		"id": "2-7", "name": "Nudge",
		"hint": "Nudge some water through the key, then catch what comes out",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"walls": [[Vector2(720, 560), Vector2(250, 690)]],
		"traps": [Rect2(8, 1060, 300, 240)],
		"keys": [{"at": Vector2(400, 480), "door": [Vector2(244, 450), Vector2(244, 706)]}],
		"ink": 900,
		"solution": [[Vector2(571, 418), Vector2(385, 465)], [Vector2(44, 794), Vector2(588, 1018)]],
	},
	{
		"id": "2-8", "name": "Both sides",
		"hint": "A gold ring left, a key ring right",
		"count": 1400,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(250, 1050, 220, 250),
		"traps": [Rect2(8, 1080, 220, 220), Rect2(492, 1080, 220, 220)],
		"markers": [Vector2(90, 640)],
		"keys": [{"at": Vector2(630, 640), "door": [Vector2(250, 1050), Vector2(470, 1050)]}],
		"ink": 1500,
		"solution": [[Vector2(382, 416), Vector2(202, 496)], [Vector2(397, 516), Vector2(626, 641)], [Vector2(12, 704), Vector2(314, 1008)], [Vector2(672, 682), Vector2(391, 987)]],
	},
	{
		"id": "2-9", "name": "Harbour wall",
		"hint": "Draw above or below the striped zone",
		"count": 1300,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 280, 300),
		"traps": [Rect2(330, 1080, 240, 220)],
		"nodraw": [Rect2(150, 560, 420, 300)],
		"keys": [{"at": Vector2(650, 880), "door": [Vector2(8, 1000), Vector2(288, 1000)]}],
		"ink": 1000,
		"solution": [[Vector2(500, 430), Vector2(640, 520)], [Vector2(712, 930), Vector2(240, 985)]],
	},
	{
		"id": "2-10", "name": "High tide",
		"hint": "Both gold rings, then the key. Lots of water",
		"count": 1800,
		"tank": {"x": 190, "w": 340, "floor": 360, "gate_w": 110},
		"goal": Rect2(200, 1030, 320, 270),
		"traps": [Rect2(8, 1080, 170, 220), Rect2(542, 1080, 170, 220)],
		"markers": [Vector2(70, 640), Vector2(650, 640)],
		"keys": [{"at": Vector2(360, 900), "door": [Vector2(200, 1030), Vector2(520, 1030)]}],
		"ink": 1500,
		"solution": [[Vector2(365, 467), Vector2(201, 492)], [Vector2(397, 516), Vector2(628, 607)], [Vector2(12, 640), Vector2(356, 829)], [Vector2(712, 650), Vector2(390, 850)]],
	},
	# ---------------------------------------------------------------- World 3: Peaks
	# New: sliders (3-1), wheels (3-4). Moving parts start when the gate opens and
	# always move the same way, so a Retry plays out exactly the same.
	{
		"id": "3-1", "name": "On the move",
		"hint": "Moving parts start when the gate opens. Watch, then Retry",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(8, 1060, 260, 240)],
		"movers": [{"slider": [Vector2(440, 880), Vector2(560, 880)], "move": Vector2(140, 0), "period": 4.0}],
		"ink": 1300,
		"guide": [[Vector2(40, 440), Vector2(420, 760)]],
		"solution": [[Vector2(30, 408), Vector2(415, 808)]],
	},
	{
		"id": "3-2", "name": "Sliding door",
		"hint": "The door slides open now and then. Get the water to it",
		"count": 1150,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [[Vector2(126, 860), Vector2(480, 785)], [Vector2(480, 785), Vector2(492, 745)]],
		"traps": [Rect2(540, 1060, 172, 240)],
		"movers": [{"slider": [Vector2(120, 700), Vector2(120, 870)], "move": Vector2(0, -170), "period": 5.0}],
		"ink": 900,
		"solution": [[Vector2(712, 522), Vector2(450, 640)]],
	},
	{
		"id": "3-3", "name": "Two doors",
		"hint": "A breather. Watch the doors take turns",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [[Vector2(300, 560), Vector2(600, 640)], [Vector2(727, 800), Vector2(262, 900)]],
		"markers": [Vector2(655, 740)],
		"movers": [
			{"slider": [Vector2(606, 545), Vector2(606, 648)], "move": Vector2(0, -130), "period": 4.0},
			{"slider": [Vector2(255, 790), Vector2(255, 908)], "move": Vector2(0, -150), "period": 5.0},
		],
		"ink": 700,
		"solution": [[Vector2(12, 450), Vector2(270, 489)]],
	},
	{
		"id": "3-4", "name": "Water wheel",
		"hint": "Wheels fling the water the way they spin",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(8, 1060, 300, 240)],
		"movers": [{"wheel": Vector2(260, 640), "r": 95, "arms": 4, "speed": 1.4}],
		"ink": 900,
		"solution": [[Vector2(40, 440), Vector2(220, 520)], [Vector2(330, 820), Vector2(560, 940)]],
	},
	{
		"id": "3-5", "name": "Wrong way",
		"hint": "This wheel throws the water the wrong way. Go around it",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(8, 1060, 300, 240)],
		"movers": [{"wheel": Vector2(200, 650), "r": 90, "arms": 3, "speed": -1.5}],
		"ink": 800,
		"solution": [[Vector2(40, 440), Vector2(420, 560)]],
	},
	{
		"id": "3-6", "name": "Wheel pair",
		"hint": "Two wheels throw the water apart. Bring it back",
		"count": 1300,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(240, 1050, 240, 250),
		"traps": [Rect2(8, 1080, 210, 220), Rect2(502, 1080, 210, 220)],
		"markers": [Vector2(70, 760), Vector2(650, 760)],
		"movers": [
			{"wheel": Vector2(272, 600), "r": 85, "arms": 3, "speed": -1.5},
			{"wheel": Vector2(448, 600), "r": 85, "arms": 3, "speed": 1.5, "angle": 1.0},
		],
		"ink": 1000,
		"solution": [[Vector2(12, 820), Vector2(320, 1010)], [Vector2(712, 820), Vector2(400, 1010)]],
	},
	{
		"id": "3-7", "name": "Wheel and key",
		"hint": "The wheel throws water through the key. Then bring it home",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 280, 300),
		"traps": [Rect2(330, 1060, 382, 240)],
		"keys": [{"at": Vector2(440, 640), "door": [Vector2(8, 1000), Vector2(288, 1000)]}],
		"movers": [{"wheel": Vector2(200, 620), "r": 90, "arms": 4, "speed": 1.6}],
		"ink": 900,
		"solution": [[Vector2(712, 760), Vector2(300, 960)]],
	},
	{
		"id": "3-8", "name": "Pusher",
		"hint": "The pusher shoves water to the right. Don't let it fall in the trap",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [[Vector2(100, 690), Vector2(620, 720)]],
		"traps": [Rect2(420, 1060, 292, 240)],
		"movers": [{"slider": [Vector2(130, 630), Vector2(130, 682)], "move": Vector2(420, 15), "period": 9.0}],
		"ink": 900,
		"solution": [[Vector2(712, 780), Vector2(320, 960)]],
	},
	{
		"id": "3-9", "name": "Mill race",
		"hint": "Wheel, door, ring. Plan the whole run",
		"count": 1400,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"walls": [[Vector2(80, 760), Vector2(470, 860)]],
		"traps": [Rect2(8, 1060, 260, 240)],
		"markers": [Vector2(85, 665)],
		"movers": [
			{"wheel": Vector2(560, 600), "r": 90, "arms": 3, "speed": -1.5},
			{"slider": [Vector2(476, 760), Vector2(476, 868)], "move": Vector2(0, -150), "period": 5.0},
		],
		"ink": 1100,
		"solution": [[Vector2(436, 592), Vector2(211, 620)], [Vector2(19, 613), Vector2(149, 773)]],
	},
	{
		"id": "3-10", "name": "Summit",
		"hint": "Everything at once. Take your time",
		"count": 1800,
		"tank": {"x": 190, "w": 340, "floor": 360, "gate_w": 110},
		"goal": Rect2(200, 990, 320, 310),
		"traps": [Rect2(8, 1080, 170, 220), Rect2(542, 1080, 170, 220)],
		"markers": [Vector2(190, 680), Vector2(530, 680)],
		"keys": [{"at": Vector2(360, 910), "door": [Vector2(200, 990), Vector2(520, 990)]}],
		"movers": [{"wheel": Vector2(360, 600), "r": 80, "arms": 2, "speed": 1.2}],
		"ink": 1500,
		"solution": [[Vector2(12, 648), Vector2(330, 880)], [Vector2(712, 680), Vector2(433, 865)]],
	},
]


static func count() -> int:
	return LIST.size()


static func get_level(i: int) -> Dictionary:
	return LIST[i]


## Which world (0-based) a level belongs to.
static func world_of(i: int) -> int:
	return clampi(i / LEVELS_PER_WORLD, 0, WORLDS.size() - 1)


static func world_count() -> int:
	return ceili(LIST.size() / float(LEVELS_PER_WORLD))


## Indices of the levels in one world.
static func levels_in_world(w: int) -> Array:
	var out := []
	for i in range(w * LEVELS_PER_WORLD, mini(LIST.size(), (w + 1) * LEVELS_PER_WORLD)):
		out.append(i)
	return out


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
	walls.append([Vector2(x0, top), Vector2(x0, fl)])
	walls.append([Vector2(x1, top), Vector2(x1, fl)])
	walls.append([Vector2(x0, fl), Vector2(ga, gy)])
	walls.append([Vector2(x1, fl), Vector2(gb, gy)])
	g.gate = [Vector2(ga, gy), Vector2(gb, gy)]
	g.gate_y = gy
	g.tank_poly = PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, fl), Vector2(gb, gy), Vector2(ga, gy), Vector2(x0, fl)])
	# You can't draw inside the start tank (or on its walls), but you can draw
	# anywhere around it.
	g.tank_block = Geometry2D.offset_polygon(g.tank_poly, WALL_R + LINE_R + 2.0)[0]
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
	# A goal beside a screen edge gets a short lip from the edge, so water running
	# down the edge is tipped into the tank instead of slipping down behind its wall.
	if gr.position.x < 20:
		walls.append([Vector2(-WALL_R, gr.position.y - 26), Vector2(gr.position.x + 10, gr.position.y + 4)])
	if gr.end.x > W - 20:
		walls.append([Vector2(W + WALL_R, gr.position.y - 26), Vector2(gr.end.x - 10, gr.position.y + 4)])
	g.goal = gr
	for w in lv.get("walls", []):
		walls.append([w[0], w[1]])
	g.level_walls = lv.get("walls", [])
	# Traps: open tanks like the goal, but water that lands in them is lost.
	g.traps = lv.get("traps", [])
	for tr: Rect2 in g.traps:
		walls.append([tr.position, Vector2(tr.position.x, tr.end.y)])
		walls.append([Vector2(tr.end.x, tr.position.y), tr.end])
		walls.append([Vector2(tr.position.x, tr.end.y), tr.end])
	g.walls = walls
	g.pegs = lv.get("pegs", [])
	g.markers = lv.get("markers", [])
	g.nodraw = (lv.get("nodraw", []) as Array).duplicate()
	g.nodraw_circles = []
	# Key rings and their doors. door_open changes during a pour.
	g.keys = lv.get("keys", [])
	g.door_open = []
	for k in g.keys:
		g.door_open.append(false)
	# Moving parts. Their clock (g.t, seconds) starts when the gate opens. You
	# can't draw where they move, so a drawn line never cuts through one.
	g.movers = lv.get("movers", [])
	g.t = 0.0
	for m in g.movers:
		if m.has("slider"):
			var a: Vector2 = m.slider[0]
			var b: Vector2 = m.slider[1]
			var mv: Vector2 = m.move
			var r := Rect2(a, Vector2.ZERO).expand(b).expand(a + mv).expand(b + mv)
			g.nodraw.append(r.grow(WALL_R + 6.0))
		else:
			g.nodraw_circles.append([m.wheel, float(m.r) + WALL_R + 6.0])
	g.ink = float(lv.get("ink", 1200))
	g.stars = lv.get("stars", [50, 80, 95])
	g.count = int(lv.get("count", 1500))
	return g


## Everything FluidSim collides with: fixed parts plus moving parts at g.t.
static func segments(g: Dictionary, lines: Array, gate_open: bool) -> Array:
	return add_movers(g, static_segments(g, lines, gate_open))


## Adds the moving parts (at time g.t) to a copy of the fixed segments.
static func add_movers(g: Dictionary, base: Array) -> Array:
	if g.movers.is_empty():
		return base
	var pts: PackedVector2Array = base[0].duplicate()
	var radii: PackedFloat32Array = base[1].duplicate()
	for s in mover_segments(g):
		pts.append(s[0]); pts.append(s[1]); radii.append(WALL_R)
	return [pts, radii]


## The moving parts' segments at time g.t.
static func mover_segments(g: Dictionary) -> Array:
	var out := []
	var t: float = g.t
	for m in g.movers:
		if m.has("slider"):
			var off: Vector2 = m.move * (0.5 - 0.5 * cos(TAU * t / float(m.period)))
			out.append([m.slider[0] + off, m.slider[1] + off])
		else:
			var n: int = m.get("arms", 2)
			for i in n:
				var a: float = m.get("angle", 0.0) + TAU * i / n + float(m.speed) * t
				out.append([m.wheel, m.wheel + Vector2(cos(a), sin(a)) * float(m.r)])
	return out


## Sim markers: the gold rings, then the key rings.
static func sim_markers(g: Dictionary) -> Array:
	var c := PackedVector2Array(g.markers)
	var r := PackedFloat32Array()
	for m in g.markers:
		r.append(MARKER_R)
	for k in g.keys:
		c.append(k.at)
		r.append(MARKER_R)
	return [c, r]


## Opens doors whose key ring has had enough water through it. Returns the
## indices of doors that opened just now.
static func update_doors(g: Dictionary, counts: PackedInt32Array) -> Array:
	var opened := []
	var base: int = g.markers.size()
	for k in g.keys.size():
		if g.door_open[k] or base + k >= counts.size():
			continue
		if counts[base + k] >= g.count * MARKER_NEED:
			g.door_open[k] = true
			opened.append(k)
	return opened


## Fixed walls, gate, closed doors, pegs and drawn lines, packed for FluidSim.
static func static_segments(g: Dictionary, lines: Array, gate_open: bool) -> Array:
	var pts := PackedVector2Array()
	var radii := PackedFloat32Array()
	for w in g.walls:
		pts.append(w[0]); pts.append(w[1]); radii.append(WALL_R)
	if not gate_open:
		pts.append(g.gate[0]); pts.append(g.gate[1]); radii.append(WALL_R)
	for p in g.pegs:
		pts.append(p); pts.append(p); radii.append(PEG_R)
	for k in g.keys.size():
		if not g.door_open[k]:
			var d: Array = g.keys[k].door
			pts.append(d[0]); pts.append(d[1]); radii.append(WALL_R)
	for l in lines:
		if l.size() == 1:
			pts.append(l[0]); pts.append(l[0]); radii.append(LINE_R)
		for i in range(l.size() - 1):
			pts.append(l[i]); pts.append(l[i + 1]); radii.append(LINE_R)
	# Line ends that stop just short of a screen edge, a wall or another line
	# are joined to it, so water can't squeeze through the small gap.
	for sl in seals(g, lines):
		pts.append(sl[0]); pts.append(sl[1]); radii.append(LINE_R)
	return [pts, radii]


## Short joins from each line end to a nearby screen edge, wall or other line.
static func seals(g: Dictionary, lines: Array) -> Array:
	var out: Array = []
	for li in lines.size():
		var l: PackedVector2Array = lines[li]
		if l.is_empty():
			continue
		var ends := [l[0]] if l.size() == 1 else [l[0], l[l.size() - 1]]
		for p in ends:
			var e: Vector2 = _edge_point(p)
			if e != p:
				out.append([p, e])
				continue
			var best := GAP_SEAL
			var q: Vector2 = p
			for w in g.walls:
				var c := Geometry2D.get_closest_point_to_segment(p, w[0], w[1])
				var d: float = p.distance_to(c) - WALL_R
				if d < best:
					best = d
					q = c
			for lj in lines.size():
				if lj == li:
					continue
				var o: PackedVector2Array = lines[lj]
				for k in range(o.size() - 1):
					var c := Geometry2D.get_closest_point_to_segment(p, o[k], o[k + 1])
					var d: float = p.distance_to(c) - LINE_R
					if d < best:
						best = d
						q = c
			if q != p and best > 1.0:
				out.append([p, q])
	return out


static func _edge_point(p: Vector2) -> Vector2:
	if p.x < EDGE_SNAP:
		return Vector2(-LINE_R, p.y)
	if p.x > W - EDGE_SNAP:
		return Vector2(W + LINE_R, p.y)
	return p


## True where the player can't draw: striped zones, and inside the start tank.
static func blocked_point(g: Dictionary, p: Vector2) -> bool:
	for z in g.nodraw:
		if (z as Rect2).grow(LINE_R).has_point(p):
			return true
	for c in g.nodraw_circles:
		if p.distance_to(c[0]) < float(c[1]) + LINE_R:
			return true
	return Geometry2D.is_point_in_polygon(p, g.tank_block)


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
	sim.wall_friction = 0.02
	return sim
