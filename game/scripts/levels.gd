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

const LEVELS_PER_WORLD := 20 # Conor, 14 Dec 2026: 6 worlds of 20 (120 levels)
const TIP_ANGLE := 2.0 # how far a tipper bucket turns (radians, about 115 degrees)
const TIP_TIME := 0.9 # seconds a tipper takes to tip
const TIP_HOLD := 0.8 # seconds a refilling tipper stays tipped before it swings back
const CAR_SPEED := 120.0 # how fast a cable car travels (px per second)
const CAR_DUMP := 1.4 # seconds a cable car's floor stays open at the far end
const CAR_WAIT := 6.0 # longest a filled cable car waits for more water
const CAR_SETTLE := 0.8 # a filled car sets off once no water has arrived for this long
const CASING_GAP := 16.0 # a wheel's casing sits this far outside its arm tips
const GRAVITY := Vector2(0, 0.25) # FluidSim's gravity, px per step squared
const WIND_RAMP := 0.004 # how fast the wind rises and falls (per sim step)
const WIND_LINGER := 2.5 # seconds the wind keeps blowing after the tanks are empty
const SEESAW_MAX := 0.35 # a seesaw's lean either way (radians, about 20 degrees)
const SEESAW_RATE := 0.02 # how fast a seesaw swings (radians per sim step), slow so it never flings water

# Each world swaps only its background tones (art rule). New mechanics per world:
#   Spring: lines, walls, rings, pegs, no-draw zones
#   Coast: traps (striped tanks that keep any water that falls in) and
#           key rings (send water through to open a locked door)
#   Dunes: cups (fill to the line and the floor opens) and two start tanks
#   Peaks: sliders (bars that glide back and forth) and cable cars (buckets on a cable)
#   Storm: wind that blows while the tanks pour (steady, then gusts that come
#           and go, then wind that swings from side to side)
#   Woods: tippers (buckets that tip over once filled) and seesaws (planks
#           that lean towards the side with more water on it)
const WORLDS := [
	{"name": "Spring", "bg": Color("f3efe6"), "bg2": Color("e9e2d3")},
	{"name": "Coast", "bg": Color("f5efe0"), "bg2": Color("f0e0bd")},
	{"name": "Peaks", "bg": Color("eef0ea"), "bg2": Color("dce3d8")},
	{"name": "Dunes", "bg": Color("f8ede4"), "bg2": Color("efd6c4")},
	{"name": "Woods", "bg": Color("eff1e6"), "bg2": Color("dde6cf")},
	{"name": "Storm", "bg": Color("eef1f3"), "bg2": Color("d8dfe6")},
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
#   tank2 {...}             a second start tank; the water is shared between them
#   cups [{rect, need, door?}]  fill to need (share of the water, default 0.15)
#                           and the cup's floor opens, plus its linked door
#   traps [Rect2, ...]      striped open tanks: water that falls in is lost
#   keys [{at, door: [a, b]}]  a key ring; once 10% of the water has passed
#                           through it, its door (a wall) slides open
#   movers [...]            moving parts, timed from the moment the gate opens:
#       {slider: [a, b], move: Vector2, period: s}  a bar that glides to +move and back
#       {wheel: centre, r, arms, speed (rad/s, + is clockwise), angle}  spinning arms
#       {tipper: centre, w, h, need, dir (+1 tips right, -1 left), door?}  a bucket that
#           tips over once it holds `need` of the water (and opens its door, if any)
#       {car: start centre, to: end centre, w, h, need}  a cable car: a bucket on
#           a cable that sets off once it holds `need` of the water (default 0.15),
#           opens its floor at the far end, then comes back for more
#       {seesaw: pivot, len (half length), tilt (-1 starts left end down, +1 right),
#           max (lean, radians), door?, side?}  a plank that leans to the side with more
#           water; its door is open while it leans down on `side` (+1 right, -1 left)
#   wind {x, mode, period}  wind while the tanks pour: x is the sideways push
#                           (0.06 is strong; + blows right); mode "steady",
#                           "gust" (comes and goes) or "swing" (changes side)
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
		"ink": 600,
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
		"id": "1-10", "name": "Zigzag",
		"hint": "Three shelves. Lines can link them",
		"count": 1300,
		"tank": {"x": 440, "w": 250, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"walls": [[Vector2(0, 560), Vector2(420, 640)], [Vector2(300, 800), Vector2(720, 720)]],
		"ink": 900,
		"solution": [[Vector2(708, 470), Vector2(380, 580)], [Vector2(40, 820), Vector2(300, 900), Vector2(480, 1010)]],
	},
	{
		"id": "1-11", "name": "Easy does it",
		"hint": "A breather. One line is plenty",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(300, 1000, 412, 300),
		"pegs": [Vector2(180, 760), Vector2(250, 820)],
		"ink": 900,
		"solution": [[Vector2(12, 460), Vector2(420, 700)]],
	},
	{
		"id": "1-12", "name": "High ring",
		"hint": "The ring is up high. Get there first",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"markers": [Vector2(620, 520)],
		"ink": 1400,
		"solution": [[Vector2(12, 430), Vector2(520, 470)], [Vector2(708, 640), Vector2(300, 900)]],
	},
	{
		"id": "1-13", "name": "Peg forest",
		"hint": "Pegs everywhere. Funnel what falls through",
		"count": 1250,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(480, 1060, 200, 240),
		"pegs": [
			Vector2(300, 520), Vector2(420, 520),
			Vector2(240, 600), Vector2(360, 600), Vector2(480, 600),
			Vector2(180, 680), Vector2(300, 680), Vector2(420, 680), Vector2(540, 680),
			Vector2(240, 760), Vector2(360, 760), Vector2(480, 760),
		],
		"ink": 900,
		"solution": [[Vector2(40, 780), Vector2(500, 1020)], [Vector2(700, 800), Vector2(650, 1000)]],
	},
	{
		"id": "1-14", "name": "Ink saver",
		"hint": "Hardly any ink. Start your line at the wall",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(340, 1040, 372, 260),
		"nodraw": [Rect2(0, 430, 720, 230)],
		"ink": 360,
		"solution": [[Vector2(30, 700), Vector2(330, 820)]],
	},
	{
		"id": "1-15", "name": "Narrow cup",
		"hint": "A small goal. Make a funnel",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(460, 1060, 190, 240),
		"ink": 1300,
		"solution": [[Vector2(12, 460), Vector2(420, 700)], [Vector2(708, 760), Vector2(600, 1000)]],
	},
	{
		"id": "1-16", "name": "Round the block",
		"hint": "A big striped block. Go round the edge",
		"count": 1250,
		"tank": {"x": 440, "w": 250, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"nodraw": [Rect2(90, 520, 600, 300)],
		"markers": [Vector2(50, 700)],
		"ink": 1300,
		"solution": [[Vector2(708, 440), Vector2(150, 500)], [Vector2(12, 860), Vector2(520, 1010)]],
	},
	{
		"id": "1-17", "name": "Ring chain",
		"hint": "Three rings, one after another",
		"count": 1300,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 300, 260),
		"markers": [Vector2(420, 540), Vector2(676, 740), Vector2(380, 930)],
		"ink": 1500,
		"solution": [[Vector2(12, 440), Vector2(560, 600)], [Vector2(708, 840), Vector2(200, 1010)]],
	},
	{
		"id": "1-18", "name": "Pegs and rings",
		"hint": "Pegs scatter, rings need water. Gather it up",
		"count": 1400,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"pegs": [Vector2(330, 540), Vector2(390, 540), Vector2(300, 620), Vector2(360, 620), Vector2(420, 620)],
		"markers": [Vector2(120, 810), Vector2(330, 912)],
		"ink": 1500,
		"solution": [[Vector2(560, 670), Vector2(160, 740)], [Vector2(12, 850), Vector2(560, 1010)]],
	},
	{
		"id": "1-19", "name": "Long way down",
		"hint": "Catch the water before it reaches the striped zone",
		"count": 1400,
		"tank": {"x": 440, "w": 250, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"walls": [[Vector2(300, 620), Vector2(720, 560)]],
		"nodraw": [Rect2(0, 810, 280, 160)],
		"markers": [Vector2(520, 900)],
		"ink": 1400,
		"solution": [[Vector2(12, 690), Vector2(430, 830)]],
	},
	{
		"id": "1-20", "name": "Grand pour",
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
		"id": "2-4", "name": "Trap below",
		"hint": "A trap waits under the gate. Steer the water away",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(70, 720, 230, 120)],
		"ink": 700,
		"solution": [[Vector2(12, 520), Vector2(390, 640)]],
	},
	{
		"id": "2-5", "name": "Under the lid",
		"hint": "A trap sits over the goal. Come in from the side",
		"count": 1100,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1060, 300, 240),
		"traps": [Rect2(20, 750, 240, 90)],
		"ink": 1100,
		"solution": [[Vector2(708, 480), Vector2(520, 540)], [Vector2(560, 870), Vector2(220, 1015)]],
	},
	{
		"id": "2-6", "name": "Trap ramp",
		"hint": "The wall pours straight into a trap. Build a bridge",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(540, 1060, 172, 240),
		"walls": [[Vector2(0, 560), Vector2(300, 620)]],
		"traps": [Rect2(270, 760, 250, 160)],
		"ink": 600,
		"solution": [[Vector2(290, 640), Vector2(570, 730)]],
	},
	{
		"id": "2-7", "name": "Scatter",
		"hint": "Pegs spray water at the traps. Funnel it in",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(330, 1060, 200, 240),
		"traps": [Rect2(8, 1060, 300, 240), Rect2(552, 1060, 160, 240)],
		"pegs": [Vector2(120, 540), Vector2(240, 540), Vector2(60, 620), Vector2(180, 620), Vector2(300, 620)],
		"ink": 1000,
		"solution": [[Vector2(12, 700), Vector2(380, 1000)], [Vector2(600, 700), Vector2(480, 1000)]],
	},
	{
		"id": "2-8", "name": "Easy crossing",
		"hint": "A breather. One line over the trap",
		"count": 1100,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 330, 300),
		"traps": [Rect2(380, 900, 332, 400)],
		"ink": 1000,
		"solution": [[Vector2(708, 460), Vector2(250, 800)]],
	},
	{
		"id": "2-9", "name": "Key ring",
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
		"id": "2-10", "name": "Locked out",
		"hint": "The key is over there. Go and get it",
		"count": 1150,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(220, 1050, 280, 250),
		"keys": [{"at": Vector2(670, 760), "door": [Vector2(220, 1050), Vector2(500, 1050)]}],
		"ink": 1150,
		"solution": [[Vector2(132, 390), Vector2(580, 657)], [Vector2(699, 852), Vector2(421, 1017)]],
	},
	{
		"id": "2-11", "name": "Key over a trap",
		"hint": "The key is the long way round. Then cross the trap",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(520, 1000, 192, 300),
		"traps": [Rect2(200, 1060, 280, 240)],
		"keys": [{"at": Vector2(50, 760), "door": [Vector2(520, 1000), Vector2(712, 1000)]}],
		"ink": 950,
		"solution": [[Vector2(330, 450), Vector2(100, 540)], [Vector2(12, 850), Vector2(600, 990)]],
	},
	{
		"id": "2-12", "name": "Nudge",
		"hint": "Nudge some water through the key, then catch what comes out",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"walls": [[Vector2(720, 560), Vector2(250, 690)]],
		"traps": [Rect2(8, 1060, 300, 240)],
		"keys": [{"at": Vector2(400, 480), "door": [Vector2(244, 450), Vector2(244, 706)]}],
		"ink": 1050,
		"solution": [[Vector2(571, 418), Vector2(385, 465)], [Vector2(44, 794), Vector2(588, 1018)]],
	},
	{
		"id": "2-13", "name": "Both sides",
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
		"id": "2-14", "name": "Harbour wall",
		"hint": "Draw above or below the striped zone",
		"count": 1300,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 280, 300),
		"traps": [Rect2(330, 1080, 240, 220)],
		"nodraw": [Rect2(150, 560, 420, 300)],
		"keys": [{"at": Vector2(685, 740), "door": [Vector2(8, 1000), Vector2(288, 1000)]}],
		"ink": 900,
		"solution": [[Vector2(500, 430), Vector2(640, 520)], [Vector2(712, 930), Vector2(240, 985)]],
	},
	{
		"id": "2-15", "name": "Round trip",
		"hint": "Out to the key and back again. Mind the trap under it",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 300, 260),
		"traps": [Rect2(520, 940, 192, 360)],
		"keys": [{"at": Vector2(650, 640), "door": [Vector2(8, 1040), Vector2(308, 1040)]}],
		"ink": 1400,
		"solution": [[Vector2(40, 440), Vector2(600, 590)], [Vector2(712, 720), Vector2(250, 1000)]],
	},
	{
		"id": "2-16", "name": "Open wide",
		"hint": "A breather. Let it run to the key",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(330, 1000, 382, 300),
		"keys": [{"at": Vector2(660, 700), "door": [Vector2(330, 1000), Vector2(712, 1000)]}],
		"ink": 1200,
		"solution": [[Vector2(40, 440), Vector2(600, 620)]],
	},
	{
		"id": "2-17", "name": "Key above the trap",
		"hint": "The key hangs over a trap. Catch the water after it",
		"count": 1200,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"traps": [Rect2(8, 880, 240, 140)],
		"keys": [{"at": Vector2(80, 640), "door": [Vector2(420, 1040), Vector2(712, 1040)]}],
		"ink": 1500,
		"solution": [[Vector2(708, 470), Vector2(157, 594)], [Vector2(12, 730), Vector2(539, 1023)]],
	},
	{
		"id": "2-18", "name": "Key in the pegs",
		"hint": "Pegs spray the water. Enough must find the key",
		"count": 1300,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 300, 260),
		"traps": [Rect2(380, 980, 220, 320)],
		"pegs": [Vector2(420, 620), Vector2(500, 620), Vector2(460, 690), Vector2(540, 690)],
		"keys": [{"at": Vector2(470, 820), "door": [Vector2(8, 1040), Vector2(308, 1040)]}],
		"ink": 1400,
		"solution": [[Vector2(40, 440), Vector2(400, 560)], [Vector2(680, 860), Vector2(600, 900), Vector2(240, 1010)]],
	},
	{
		"id": "2-19", "name": "Gauntlet",
		"hint": "A ring, a key, two traps and a striped zone. Plan the whole way down",
		"count": 1400,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(250, 1060, 220, 240),
		"traps": [Rect2(8, 1060, 230, 240), Rect2(482, 1060, 230, 240)],
		"nodraw": [Rect2(220, 600, 300, 140)],
		"markers": [Vector2(60, 680)],
		"keys": [{"at": Vector2(660, 930), "door": [Vector2(250, 1060), Vector2(470, 1060)]}],
		"ink": 1700,
		"solution": [[Vector2(708, 450), Vector2(150, 560)], [Vector2(12, 760), Vector2(640, 880)], [Vector2(712, 970), Vector2(400, 1040)]],
	},
	{
		"id": "2-20", "name": "High tide",
		"hint": "Both gold rings, then the key. Lots of water",
		"count": 1800,
		"tank": {"x": 190, "w": 340, "floor": 360, "gate_w": 110},
		"goal": Rect2(200, 1030, 320, 270),
		"traps": [Rect2(8, 1080, 170, 220), Rect2(542, 1080, 170, 220)],
		"markers": [Vector2(90, 650), Vector2(630, 650)],
		"keys": [{"at": Vector2(360, 900), "door": [Vector2(200, 1030), Vector2(520, 1030)]}],
		"ink": 1500,
		"solution": [[Vector2(365, 467), Vector2(201, 492)], [Vector2(397, 516), Vector2(628, 607)], [Vector2(12, 640), Vector2(356, 829)], [Vector2(712, 650), Vector2(390, 850)]],
	},
	# ---------------------------------------------------------------- World 3: Peaks
	# New: sliders (3-1: doors, trapdoors and pushers), cable cars (3-9). Sliders
	# start when the gate opens and always move the same way; a cable car sets
	# off once it's filled, so a Retry plays out exactly the same.
	{
		"id": "3-1", "name": "On the move",
		"hint": "Moving parts start when the gate opens. The door slides open now and then",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(440, 1000, 272, 300),
		"walls": [[Vector2(420, 400), Vector2(420, 720)], [Vector2(420, 840), Vector2(420, 1300)]],
		"traps": [Rect2(8, 1060, 260, 240)],
		"movers": [{"slider": [Vector2(420, 700), Vector2(420, 860)], "move": Vector2(0, -150), "period": 4.0}],
		"ink": 1000,
		"guide": [[Vector2(40, 440), Vector2(400, 820)]],
		"solution": [[Vector2(40, 440), Vector2(400, 820)]],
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
		"ink": 400,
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
		"ink": 400,
		"solution": [[Vector2(12, 450), Vector2(270, 489)]],
	},
	{
		"id": "3-4", "name": "Door and ring",
		"hint": "The ring is behind the door. Wait for it to open",
		"count": 1150,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 300, 260),
		"walls": [[Vector2(330, 420), Vector2(330, 640)], [Vector2(330, 760), Vector2(330, 1300)]],
		"traps": [Rect2(360, 1060, 352, 240)],
		"markers": [Vector2(200, 820)],
		"movers": [{"slider": [Vector2(330, 620), Vector2(330, 780)], "move": Vector2(0, -150), "period": 4.0}],
		"ink": 1000,
		"solution": [[Vector2(708, 470), Vector2(350, 750)]],
	},
	{
		"id": "3-5", "name": "Pusher",
		"hint": "The pusher sweeps the shelf. Catch what it shoves off the end",
		"count": 1100,
		"tank": {"x": 300, "w": 240, "floor": 500, "gate_w": 90},
		"goal": Rect2(8, 1000, 300, 300),
		"walls": [[Vector2(100, 750), Vector2(640, 640)], [Vector2(100, 540), Vector2(100, 750)]],
		"traps": [Rect2(420, 1060, 292, 240)],
		"movers": [{"slider": [Vector2(110, 600), Vector2(110, 738)], "move": Vector2(460, -94), "period": 4.0}],
		"ink": 700,
		"solution": [[Vector2(712, 760), Vector2(300, 960)]],
	},
	{
		"id": "3-6", "name": "Trapdoor",
		"hint": "A door in the floor slides open now and then. Pool the water over it",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(140, 1000, 300, 300),
		"walls": [[Vector2(0, 790), Vector2(226, 830)], [Vector2(306, 830), Vector2(720, 760)]],
		"traps": [Rect2(70, 610, 220, 100)],
		"movers": [{"slider": [Vector2(220, 830), Vector2(312, 830)], "move": Vector2(-110, 0), "period": 3.0}],
		"ink": 700,
		"solution": [[Vector2(12, 520), Vector2(400, 600)]],
	},
	{
		"id": "3-7", "name": "Sweep and catch",
		"hint": "The pusher sweeps water off the shelf, through the ring",
		"count": 1150,
		"tank": {"x": 200, "w": 240, "floor": 500, "gate_w": 90},
		"goal": Rect2(412, 1000, 300, 300),
		"walls": [[Vector2(620, 750), Vector2(80, 640)], [Vector2(620, 540), Vector2(620, 750)]],
		"traps": [Rect2(8, 1060, 300, 240)],
		"markers": [Vector2(60, 800)],
		"movers": [{"slider": [Vector2(610, 600), Vector2(610, 738)], "move": Vector2(-460, -94), "period": 4.0}],
		"ink": 800,
		"solution": [[Vector2(12, 880), Vector2(480, 980)]],
	},
	{
		"id": "3-8", "name": "Wide door",
		"hint": "A breather. A big door and plenty of ink",
		"count": 1100,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 280, 300),
		"walls": [[Vector2(300, 400), Vector2(300, 640)], [Vector2(300, 860), Vector2(300, 1300)]],
		"traps": [Rect2(330, 1060, 382, 240)],
		"movers": [{"slider": [Vector2(300, 620), Vector2(300, 880)], "move": Vector2(0, -240), "period": 3.0}],
		"ink": 1100,
		"solution": [[Vector2(708, 440), Vector2(320, 840)]],
	},
	{
		"id": "3-9", "name": "Cable car",
		"hint": "Fill the cable car to its line and it carries the water across",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(470, 1000, 242, 300),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)]],
		"traps": [Rect2(8, 1060, 420, 240)],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"ink": 900,
		"guide": [[Vector2(16, 428), Vector2(262, 552)]],
		"solution": [[Vector2(16, 428), Vector2(262, 552)]],
	},
	{
		"id": "3-10", "name": "Downhill",
		"hint": "This cable runs downhill. The ring is under its far end",
		"count": 750,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(480, 1080, 232, 220),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(720, 600)]],
		"traps": [Rect2(8, 1080, 440, 220)],
		"markers": [Vector2(600, 1030)],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 880), "w": 200, "h": 160, "need": 0.5}],
		"ink": 900,
		"solution": [[Vector2(40, 450), Vector2(220, 550)]],
	},
	{
		"id": "3-11", "name": "Cable key",
		"hint": "The car drops its water through the key. Catch it after",
		"count": 750,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(300, 1060, 250, 240),
		"walls": [[Vector2(270, 250), Vector2(270, 600)], [Vector2(0, 600), Vector2(270, 600)], [Vector2(270, 752), Vector2(270, 900)]],
		"traps": [Rect2(8, 1060, 270, 240), Rect2(570, 1060, 142, 240)],
		"keys": [{"at": Vector2(130, 880), "door": [Vector2(300, 1060), Vector2(550, 1060)]}],
		"movers": [{"car": Vector2(390, 670), "to": Vector2(130, 670), "w": 200, "h": 140, "need": 0.5}],
		"ink": 1200,
		"solution": [[Vector2(708, 450), Vector2(517, 574)], [Vector2(12, 940), Vector2(340, 1060)]],
	},
	{
		"id": "3-12", "name": "Car and trapdoor",
		"hint": "The car drops the water onto a trapdoor. Wait for it",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(480, 1080, 232, 220),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)], [Vector2(470, 880), Vector2(560, 920)], [Vector2(652, 920), Vector2(712, 890)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}, {"slider": [Vector2(552, 920), Vector2(660, 920)], "move": Vector2(110, 0), "period": 3.0}],
		"traps": [Rect2(8, 1080, 420, 220)],
		"ink": 900,
		"solution": [[Vector2(16, 428), Vector2(262, 552)]],
	},
	{
		"id": "3-13", "name": "Ring ride",
		"hint": "Water riding in the car counts for the ring",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(480, 1060, 232, 240),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"traps": [Rect2(8, 1060, 420, 240)],
		"markers": [Vector2(470, 690)],
		"ink": 900,
		"solution": [[Vector2(16, 428), Vector2(262, 552)]],
	},
	{
		"id": "3-14", "name": "Scatter drop",
		"hint": "The car drops onto pegs. Funnel the water home",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(540, 1080, 172, 220),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"traps": [Rect2(8, 1080, 420, 220)],
		"pegs": [Vector2(540, 840), Vector2(620, 840), Vector2(500, 900), Vector2(580, 900), Vector2(660, 900)],
		"ink": 1000,
		"solution": [[Vector2(16, 428), Vector2(262, 552)], [Vector2(470, 960), Vector2(580, 1040)]],
	},
	{
		"id": "3-15", "name": "Far side",
		"hint": "Over and back. Mind the trap above the goal",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1080, 220, 220),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 900)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"traps": [Rect2(250, 1080, 462, 220), Rect2(30, 820, 180, 80)],
		"ink": 1300,
		"solution": [[Vector2(16, 428), Vector2(262, 552)], [Vector2(712, 950), Vector2(160, 1060)]],
	},
	{
		"id": "3-16", "name": "Easy ride",
		"hint": "A breather. Fill it up and enjoy the ride",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(470, 1000, 242, 300),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"ink": 1200,
		"solution": [[Vector2(16, 428), Vector2(262, 552)]],
	},
	{
		"id": "3-17", "name": "Key ride",
		"hint": "The ring rides along. The key waits under the far end",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(480, 1080, 232, 220),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"traps": [Rect2(8, 1080, 420, 220)],
		"markers": [Vector2(470, 690)],
		"keys": [{"at": Vector2(590, 900), "door": [Vector2(480, 1080), Vector2(712, 1080)]}],
		"ink": 900,
		"solution": [[Vector2(16, 428), Vector2(262, 552)]],
	},
	{
		"id": "3-18", "name": "Trapdoor ring",
		"hint": "Car, trapdoor, ring. One after another",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(480, 1100, 232, 200),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 1300)], [Vector2(470, 880), Vector2(560, 920)], [Vector2(652, 920), Vector2(712, 890)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}, {"slider": [Vector2(552, 920), Vector2(660, 920)], "move": Vector2(110, 0), "period": 3.0}],
		"traps": [Rect2(8, 1100, 420, 200)],
		"markers": [Vector2(606, 1020)],
		"ink": 900,
		"solution": [[Vector2(16, 428), Vector2(262, 552)]],
	},
	{
		"id": "3-19", "name": "Long way round",
		"hint": "Across, down through the key, and all the way back",
		"count": 700,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1100, 220, 200),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 900)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}],
		"traps": [Rect2(250, 1100, 462, 200), Rect2(30, 840, 180, 80)],
		"keys": [{"at": Vector2(590, 880), "door": [Vector2(8, 1100), Vector2(228, 1100)]}],
		"ink": 1300,
		"solution": [[Vector2(16, 428), Vector2(262, 552)], [Vector2(712, 960), Vector2(160, 1080)]],
	},
	{
		"id": "3-20", "name": "Summit",
		"hint": "Everything at once: car, trapdoor, ring and key. Take your time",
		"count": 820,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1100, 220, 200),
		"walls": [[Vector2(450, 250), Vector2(450, 600)], [Vector2(450, 600), Vector2(712, 600)], [Vector2(450, 772), Vector2(450, 880)], [Vector2(470, 860), Vector2(560, 900)], [Vector2(652, 900), Vector2(712, 870)]],
		"movers": [{"car": Vector2(330, 680), "to": Vector2(590, 680), "w": 200, "h": 160, "need": 0.5}, {"slider": [Vector2(552, 900), Vector2(660, 900)], "move": Vector2(110, 0), "period": 3.0}],
		"traps": [Rect2(250, 1100, 462, 200), Rect2(30, 840, 180, 80)],
		"markers": [Vector2(470, 690)],
		"keys": [{"at": Vector2(606, 990), "door": [Vector2(8, 1100), Vector2(228, 1100)]}],
		"ink": 1300,
		"solution": [[Vector2(16, 428), Vector2(262, 552)], [Vector2(712, 1050), Vector2(160, 1090)]],
	},
	# ---------------------------------------------------------------- World 4: Dunes
	# New: cups (4-1), two start tanks (4-4).
	{
		"id": "4-1", "name": "Fill the cup",
		"hint": "Fill the cup to the dashed line. Its floor opens, and so does the goal",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(8, 1060, 300, 240)],
		"cups": [{"rect": Rect2(500, 640, 150, 170), "need": 0.3, "door": [Vector2(420, 1000), Vector2(712, 1000)]}],
		"ink": 1000,
		"guide": [[Vector2(40, 440), Vector2(520, 600)]],
		"solution": [[Vector2(40, 440), Vector2(520, 600)]],
	},
	{
		"id": "4-2", "name": "Cup and lid",
		"hint": "A full cup also opens its linked door",
		"count": 1150,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(140, 1050, 360, 250),
		"cups": [{"rect": Rect2(560, 690, 130, 150), "need": 0.12, "door": [Vector2(140, 1050), Vector2(500, 1050)]}],
		"ink": 1000,
		"solution": [[Vector2(232, 421), Vector2(560, 686)], [Vector2(699, 872), Vector2(442, 1026)]],
	},
	{
		"id": "4-3", "name": "Bucket chain",
		"hint": "One cup pours into the next. The last one opens the goal",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"traps": [Rect2(8, 1060, 300, 240)],
		"cups": [{"rect": Rect2(115, 520, 140, 150), "need": 0.3}, {"rect": Rect2(500, 780, 150, 160), "need": 0.3, "door": [Vector2(420, 1040), Vector2(712, 1040)]}],
		"ink": 900,
		"solution": [[Vector2(12, 720), Vector2(520, 770)]],
	},
	{
		"id": "4-4", "name": "Cup over a trap",
		"hint": "The cup empties straight down into a trap. Catch it",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(520, 1000, 192, 300),
		"traps": [Rect2(250, 1060, 240, 240)],
		"cups": [{"rect": Rect2(300, 620, 140, 160), "need": 0.3, "door": [Vector2(520, 1000), Vector2(712, 1000)]}],
		"ink": 1000,
		"solution": [[Vector2(40, 440), Vector2(299, 610)], [Vector2(216, 819), Vector2(602, 1033)]],
	},
	{
		"id": "4-5", "name": "Ring then cup",
		"hint": "Through the ring first, then fill the cup",
		"count": 1150,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"traps": [Rect2(8, 1060, 300, 240)],
		"markers": [Vector2(90, 640)],
		"cups": [{"rect": Rect2(8, 780, 180, 160), "need": 0.25, "door": [Vector2(420, 1040), Vector2(712, 1040)]}],
		"ink": 1300,
		"solution": [[Vector2(708, 460), Vector2(150, 600)], [Vector2(12, 990), Vector2(500, 1030)]],
	},
	{
		"id": "4-6", "name": "Cup in the pegs",
		"hint": "Pegs scatter the water. Gather it into the cup",
		"count": 1200,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 300, 260),
		"traps": [Rect2(330, 1060, 382, 240)],
		"pegs": [Vector2(300, 540), Vector2(420, 540), Vector2(240, 620), Vector2(360, 620), Vector2(480, 620)],
		"cups": [{"rect": Rect2(400, 790, 190, 170), "need": 0.3, "door": [Vector2(8, 1040), Vector2(308, 1040)]}],
		"ink": 1300,
		"solution": [[Vector2(12, 680), Vector2(470, 810)], [Vector2(708, 680), Vector2(520, 810)], [Vector2(712, 993), Vector2(219, 1053)]],
	},
	{
		"id": "4-7", "name": "Lids",
		"hint": "The first cup unlocks the lid on the second",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1040, 292, 260),
		"traps": [Rect2(8, 1060, 300, 240)],
		"cups": [{"rect": Rect2(115, 540, 140, 150), "need": 0.3, "door": [Vector2(480, 780), Vector2(630, 780)]}, {"rect": Rect2(480, 780, 150, 160), "need": 0.3, "door": [Vector2(420, 1040), Vector2(712, 1040)]}],
		"ink": 900,
		"solution": [[Vector2(12, 680), Vector2(520, 770)]],
	},
	{
		"id": "4-8", "name": "Big cup",
		"hint": "A breather. One big cup, one line",
		"count": 1100,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 330, 300),
		"traps": [Rect2(380, 1060, 332, 240)],
		"cups": [{"rect": Rect2(60, 640, 220, 200), "need": 0.25, "door": [Vector2(8, 1000), Vector2(338, 1000)]}],
		"ink": 1100,
		"solution": [[Vector2(708, 460), Vector2(246, 647)]],
	},
	{
		"id": "4-9", "name": "Two taps",
		"hint": "Two tanks pour at once. Catch both",
		"count": 1200,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(240, 1050, 240, 250),
		"ink": 1300,
		"guide": [[Vector2(12, 520), Vector2(300, 900)], [Vector2(708, 520), Vector2(420, 900)]],
		"solution": [[Vector2(12, 520), Vector2(300, 900)], [Vector2(708, 520), Vector2(420, 900)]],
	},
	{
		"id": "4-10", "name": "Taps and traps",
		"hint": "Both streams to one side",
		"count": 1200,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 300, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(520, 1000, 192, 300),
		"traps": [Rect2(30, 1060, 200, 240), Rect2(270, 1060, 220, 240)],
		"ink": 1100,
		"solution": [[Vector2(12, 470), Vector2(330, 640)], [Vector2(250, 700), Vector2(640, 900)]],
	},
	{
		"id": "4-11", "name": "Wide rings",
		"hint": "Each tank has a ring just out of reach",
		"count": 1300,
		"tank": {"x": 160, "w": 180, "floor": 330, "gate_w": 80},
		"tank2": {"x": 380, "w": 180, "floor": 330, "gate_w": 80},
		"goal": Rect2(240, 1050, 240, 250),
		"traps": [Rect2(8, 1080, 210, 220), Rect2(502, 1080, 210, 220)],
		"markers": [Vector2(48, 650), Vector2(672, 650)],
		"ink": 1600,
		"solution": [[Vector2(270, 470), Vector2(110, 560)], [Vector2(450, 470), Vector2(610, 560)], [Vector2(12, 700), Vector2(320, 980)], [Vector2(708, 700), Vector2(400, 980)]],
	},
	{
		"id": "4-12", "name": "Lid and tap",
		"hint": "Lead the left tank into the cup. The right one waits on the lid",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(120, 1040, 410, 260),
		"traps": [Rect2(552, 1060, 160, 240)],
		"cups": [{"rect": Rect2(220, 640, 160, 170), "need": 0.2, "door": [Vector2(120, 1040), Vector2(530, 1040)]}],
		"ink": 1100,
		"solution": [[Vector2(43, 391), Vector2(257, 679)], [Vector2(708, 520), Vector2(414, 930)]],
	},
	{
		"id": "4-13", "name": "Cup between taps",
		"hint": "Both taps must fill the cup in the middle",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(240, 1050, 240, 250),
		"traps": [Rect2(8, 1080, 210, 220), Rect2(502, 1080, 210, 220)],
		"cups": [{"rect": Rect2(280, 700, 160, 180), "need": 0.4, "door": [Vector2(240, 1050), Vector2(480, 1050)]}],
		"ink": 1000,
		"solution": [[Vector2(12, 520), Vector2(320, 680)], [Vector2(708, 520), Vector2(400, 680)]],
	},
	{
		"id": "4-14", "name": "Relay",
		"hint": "The left tank opens the lid. Then lead the right tank into the cup",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(250, 1060, 462, 240),
		"traps": [Rect2(8, 1060, 220, 240)],
		"cups": [{"rect": Rect2(50, 600, 150, 160), "need": 0.12, "door": [Vector2(300, 760), Vector2(460, 760)]}, {"rect": Rect2(300, 760, 160, 170), "need": 0.2, "door": [Vector2(250, 1060), Vector2(712, 1060)]}],
		"ink": 1300,
		"solution": [[Vector2(712, 553), Vector2(416, 747)], [Vector2(12, 800), Vector2(330, 1040)]],
	},
	{
		"id": "4-15", "name": "Key to the cup",
		"hint": "The key unlocks the cup lid. The cup unlocks the goal",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 362, 260),
		"traps": [Rect2(420, 1060, 292, 240)],
		"keys": [{"at": Vector2(650, 640), "door": [Vector2(170, 800), Vector2(330, 800)]}],
		"cups": [{"rect": Rect2(170, 800, 160, 170), "need": 0.25, "door": [Vector2(8, 1040), Vector2(370, 1040)]}],
		"ink": 1400,
		"solution": [[Vector2(40, 440), Vector2(617, 614)], [Vector2(712, 700), Vector2(269, 813)]],
	},
	{
		"id": "4-16", "name": "Two easy cups",
		"hint": "A breather. Each tap has its own cup",
		"count": 1200,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(8, 1040, 704, 260),
		"cups": [{"rect": Rect2(150, 640, 140, 150), "need": 0.15}, {"rect": Rect2(430, 640, 140, 150), "need": 0.15, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 900,
		"solution": [[Vector2(12, 480), Vector2(200, 620)], [Vector2(708, 480), Vector2(520, 620)]],
	},
	{
		"id": "4-17", "name": "Ring tap",
		"hint": "Left tank through the ring, right tank into the cup",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(270, 1060, 442, 240),
		"traps": [Rect2(8, 1060, 240, 240)],
		"markers": [Vector2(50, 700)],
		"cups": [{"rect": Rect2(300, 720, 160, 170), "need": 0.2, "door": [Vector2(270, 1060), Vector2(712, 1060)]}],
		"ink": 1300,
		"solution": [[Vector2(176, 482), Vector2(112, 562)], [Vector2(12, 802), Vector2(330, 1040)], [Vector2(708, 480), Vector2(433, 746)]],
	},
	{
		"id": "4-18", "name": "Key tap",
		"hint": "The right tank finds the key. The left tank fills the cup",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(8, 1060, 300, 240),
		"traps": [Rect2(330, 1060, 382, 240)],
		"keys": [{"at": Vector2(595, 800), "door": [Vector2(60, 700), Vector2(220, 700)]}],
		"cups": [{"rect": Rect2(60, 700, 160, 170), "need": 0.15, "door": [Vector2(8, 1060), Vector2(308, 1060)]}],
		"ink": 1200,
		"solution": [[Vector2(712, 900), Vector2(240, 1040)]],
	},
	{
		"id": "4-19", "name": "Long relay",
		"hint": "Cup, key, cup. Each one opens the next",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1060, 292, 240),
		"traps": [Rect2(8, 1060, 380, 240)],
		"keys": [{"at": Vector2(110, 760), "door": [Vector2(520, 870), Vector2(680, 870)]}],
		"cups": [{"rect": Rect2(40, 510, 160, 170), "need": 0.2}, {"rect": Rect2(520, 870, 160, 160), "need": 0.2, "door": [Vector2(420, 1060), Vector2(712, 1060)]}],
		"ink": 1300,
		"solution": [[Vector2(12, 800), Vector2(570, 870)]],
	},
	{
		"id": "4-20", "name": "Oasis",
		"hint": "Two taps, a ring, a key and a cup. The last pour of the dunes",
		"count": 1500,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(220, 1080, 280, 220),
		"traps": [Rect2(8, 1080, 190, 220), Rect2(522, 1080, 190, 220)],
		"markers": [Vector2(60, 620)],
		"keys": [{"at": Vector2(430, 740), "door": [Vector2(8, 760), Vector2(188, 760)]}],
		"cups": [{"rect": Rect2(8, 760, 180, 170), "need": 0.2, "door": [Vector2(220, 1080), Vector2(500, 1080)]}],
		"ink": 1800,
		"solution": [[Vector2(213, 476), Vector2(112, 562)], [Vector2(12, 990), Vector2(300, 1060)], [Vector2(708, 520), Vector2(470, 690)]],
	},
	# ---------------------------------------------------------------- World 5: Woods
	# New: tippers (5-1), seesaws (5-4).
	{
		"id": "5-1", "name": "Tip the bucket",
		"hint": "Fill the bucket to the line. It tips over and unlocks the goal",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(320, 1000, 392, 300),
		"traps": [Rect2(8, 1060, 290, 240)],
		"movers": [{"tipper": Vector2(440, 660), "w": 120, "h": 120, "need": 0.25, "dir": 1, "door": [Vector2(320, 1000), Vector2(712, 1000)]}],
		"ink": 1000,
		"guide": [[Vector2(12, 440), Vector2(386, 568)]],
		"solution": [[Vector2(12, 440), Vector2(386, 568)]],
	},
	{
		"id": "5-2", "name": "Splash ring",
		"hint": "A tipping bucket throws its water to one side. Aim it at the ring",
		"count": 1150,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 400, 300),
		"traps": [Rect2(436, 1060, 276, 240)],
		"markers": [Vector2(70, 760)],
		"movers": [{"tipper": Vector2(280, 700), "w": 120, "h": 120, "need": 0.2, "dir": -1, "door": [Vector2(8, 1000), Vector2(408, 1000)]}],
		"ink": 700,
		"solution": [[Vector2(708, 450), Vector2(333, 606)]],
	},
	{
		"id": "5-3", "name": "Bucket chain",
		"hint": "The top bucket unlocks the bottom one, and the bottom one unlocks the goal",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"movers": [{"tipper": Vector2(400, 560), "w": 110, "h": 110, "need": 0.2, "dir": 1, "door": [Vector2(592, 740), Vector2(712, 740)]}, {"tipper": Vector2(652, 800), "w": 120, "h": 110, "need": 0.1, "dir": -1, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 700,
		"solution": [[Vector2(12, 418), Vector2(342, 473)]],
	},
	{
		"id": "5-4", "name": "Rain gauge",
		"hint": "The bucket's splash can open a door",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 340, 300),
		"traps": [Rect2(380, 1060, 332, 240)],
		"movers": [{"tipper": Vector2(420, 660), "w": 120, "h": 120, "need": 0.2, "dir": -1}],
		"keys": [{"at": Vector2(200, 760), "door": [Vector2(8, 1000), Vector2(348, 1000)]}],
		"ink": 700,
		"solution": [[Vector2(708, 460), Vector2(520, 560)], [Vector2(600, 800), Vector2(300, 950)]],
	},
	{
		"id": "5-5", "name": "Across the gap",
		"hint": "The bucket is far away. Get the water there",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 704, 300),
		"movers": [{"tipper": Vector2(652, 640), "w": 120, "h": 120, "need": 0.25, "dir": -1, "door": [Vector2(8, 1000), Vector2(712, 1000)]}],
		"ink": 800,
		"solution": [[Vector2(12, 440), Vector2(478, 542)]],
	},
	{
		"id": "5-6", "name": "Ring on the way",
		"hint": "Pass the ring, then fill the bucket",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"markers": [Vector2(595, 715)],
		"movers": [{"tipper": Vector2(68, 900), "w": 120, "h": 100, "need": 0.2, "dir": 1, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 1100,
		"solution": [[Vector2(12, 440), Vector2(560, 640)], [Vector2(712, 720), Vector2(242, 814)]],
	},
	{
		"id": "5-7", "name": "Pegs and pail",
		"hint": "Lead the water past the pegs and into the bucket",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1020, 704, 280),
		"pegs": [Vector2(470, 540), Vector2(540, 540), Vector2(610, 540), Vector2(505, 610), Vector2(575, 610), Vector2(645, 610), Vector2(470, 680), Vector2(540, 680), Vector2(610, 680)],
		"movers": [{"tipper": Vector2(68, 700), "w": 120, "h": 120, "need": 0.25, "dir": 1, "door": [Vector2(8, 1020), Vector2(712, 1020)]}],
		"ink": 800,
		"solution": [[Vector2(708, 440), Vector2(215, 590)]],
	},
	{
		"id": "5-8", "name": "Big bucket",
		"hint": "A big bucket and plenty of ink. Take a breather",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 704, 300),
		"movers": [{"tipper": Vector2(460, 640), "w": 180, "h": 130, "need": 0.2, "dir": 1, "door": [Vector2(8, 1000), Vector2(712, 1000)]}],
		"ink": 1100,
		"solution": [[Vector2(51, 474), Vector2(363, 552)]],
	},
	{
		"id": "5-9", "name": "Seesaw",
		"hint": "The plank leans to the side the water lands on. Lean it towards the door",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(400, 1020, 312, 280),
		"traps": [Rect2(8, 1060, 360, 240)],
		"movers": [{"seesaw": Vector2(360, 820), "len": 180, "tilt": -1, "side": 1, "door": [Vector2(400, 1020), Vector2(712, 1020)]}],
		"ink": 900,
		"guide": [[Vector2(12, 440), Vector2(470, 700)]],
		"solution": [[Vector2(12, 440), Vector2(470, 700)]],
	},
	{
		"id": "5-10", "name": "Tip the balance",
		"hint": "Land the water on the high end",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(412, 1000, 300, 300),
		"traps": [Rect2(8, 1060, 300, 240)],
		"markers": [Vector2(610, 810)],
		"movers": [{"seesaw": Vector2(400, 720), "len": 180, "tilt": -1}],
		"ink": 560,
		"solution": [[Vector2(12, 450), Vector2(330, 560), Vector2(380, 600)]],
	},
	{
		"id": "5-11", "name": "Lean left",
		"hint": "This time the door is on the left",
		"count": 1150,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1020, 320, 280),
		"traps": [Rect2(352, 1060, 360, 240)],
		"movers": [{"seesaw": Vector2(360, 820), "len": 180, "tilt": 1, "side": -1, "door": [Vector2(8, 1020), Vector2(328, 1020)]}],
		"ink": 900,
		"solution": [[Vector2(708, 440), Vector2(250, 700)]],
	},
	{
		"id": "5-12", "name": "Heavy side",
		"hint": "Two taps, one plank. Make the right side heavier",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(412, 1000, 300, 300),
		"traps": [Rect2(8, 1060, 300, 240)],
		"movers": [{"seesaw": Vector2(360, 780), "len": 260, "tilt": -1, "side": 1, "door": [Vector2(412, 1000), Vector2(712, 1000)]}],
		"ink": 650,
		"solution": [[Vector2(12, 470), Vector2(440, 640)]],
	},
	{
		"id": "5-13", "name": "Plank to bucket",
		"hint": "Keep the plank leaning towards the bucket",
		"count": 1300,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"movers": [{"seesaw": Vector2(380, 720), "len": 170, "tilt": 1}, {"tipper": Vector2(657, 870), "w": 110, "h": 110, "need": 0.12, "dir": -1, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 660,
		"solution": [[Vector2(12, 450), Vector2(350, 560), Vector2(470, 620)]],
	},
	{
		"id": "5-14", "name": "Plank lid",
		"hint": "The bucket opens once the plank leans its way",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"movers": [{"seesaw": Vector2(470, 680), "len": 150, "tilt": -1, "side": 1, "door": [Vector2(592, 800), Vector2(712, 800)]}, {"tipper": Vector2(652, 860), "w": 120, "h": 120, "need": 0.15, "dir": -1, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 800,
		"solution": [[Vector2(12, 440), Vector2(510, 600)]],
	},
	{
		"id": "5-15", "name": "Bucket relay",
		"hint": "The top bucket opens the bottom one. Mind the ring",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 560, 260),
		"traps": [Rect2(596, 1080, 116, 220)],
		"markers": [Vector2(65, 735)],
		"walls": [[Vector2(568, 1040), Vector2(568, 980)]],
		"movers": [{"tipper": Vector2(330, 560), "w": 110, "h": 110, "need": 0.15, "dir": -1, "door": [Vector2(8, 790), Vector2(128, 790)]}, {"tipper": Vector2(68, 850), "w": 120, "h": 120, "need": 0.12, "dir": 1, "door": [Vector2(8, 1040), Vector2(568, 1040)]}],
		"ink": 600,
		"solution": [[Vector2(712, 460), Vector2(427, 524)]],
	},
	{
		"id": "5-16", "name": "Easy lean",
		"hint": "Lots of ink. Lean the plank and relax",
		"count": 1200,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(300, 1040, 412, 260),
		"traps": [Rect2(8, 1080, 270, 220)],
		"movers": [{"seesaw": Vector2(300, 820), "len": 200, "tilt": -1, "side": 1, "door": [Vector2(300, 1040), Vector2(712, 1040)]}],
		"ink": 1200,
		"solution": [[Vector2(12, 440), Vector2(440, 700)]],
	},
	{
		"id": "5-17", "name": "Two planks",
		"hint": "The top plank opens the shelf. The bottom one opens the goal",
		"count": 1250,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1060, 400, 240),
		"traps": [Rect2(560, 1080, 152, 220)],
		"walls": [[Vector2(0, 720), Vector2(420, 820)], [Vector2(520, 820), Vector2(720, 740)], [Vector2(408, 1060), Vector2(408, 1000)]],
		"movers": [{"seesaw": Vector2(250, 640), "len": 150, "tilt": -1, "side": 1, "door": [Vector2(420, 820), Vector2(520, 820)]}, {"seesaw": Vector2(540, 920), "len": 180, "tilt": 1, "side": -1, "door": [Vector2(8, 1060), Vector2(408, 1060)]}],
		"ink": 800,
		"solution": [[Vector2(12, 440), Vector2(356, 569)]],
	},
	{
		"id": "5-18", "name": "Peg wood",
		"hint": "Ring first, then lean the plank left",
		"count": 1250,
		"tank": {"x": 440, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1020, 320, 280),
		"traps": [Rect2(352, 1060, 360, 240)],
		"markers": [Vector2(240, 620)],
		"pegs": [Vector2(520, 520), Vector2(600, 520), Vector2(560, 580), Vector2(640, 580), Vector2(520, 640), Vector2(600, 640)],
		"movers": [{"seesaw": Vector2(340, 840), "len": 190, "tilt": 1, "side": -1, "door": [Vector2(8, 1020), Vector2(328, 1020)]}],
		"ink": 900,
		"solution": [[Vector2(712, 473), Vector2(326, 639)]],
	},
	{
		"id": "5-19", "name": "Old mill",
		"hint": "A bucket, a plank, a key and a ring. The last pour of the woods",
		"count": 1800,
		"tank": {"x": 30, "w": 220, "floor": 340, "gate_w": 90},
		"tank2": {"x": 470, "w": 220, "floor": 340, "gate_w": 90},
		"goal": Rect2(200, 1020, 320, 280),
		"traps": [Rect2(8, 1080, 170, 220), Rect2(542, 1080, 170, 220)],
		"markers": [Vector2(400, 680)],
		"keys": [{"at": Vector2(300, 770), "door": [Vector2(200, 1020), Vector2(520, 1020)]}],
		"movers": [
			{"tipper": Vector2(150, 630), "w": 110, "h": 110, "need": 0.06, "dir": 1},
			{"seesaw": Vector2(520, 840), "len": 150, "tilt": -1},
		],
		"ink": 780,
		"solution": [[Vector2(708, 500), Vector2(450, 640)], [Vector2(12, 830), Vector2(250, 960)]],
	},
	{
		"id": "5-20", "name": "Woodcutter",
		"hint": "A bucket opens the shelf, the plank opens the goal. The last pour of the woods",
		"count": 1500,
		"tank": {"x": 40, "w": 300, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1050, 420, 250),
		"traps": [Rect2(600, 1100, 112, 200)],
		"walls": [[Vector2(0, 740), Vector2(400, 820)], [Vector2(520, 820), Vector2(720, 740)], [Vector2(428, 1050), Vector2(428, 990)]],
		"movers": [{"tipper": Vector2(420, 560), "w": 120, "h": 110, "need": 0.12, "dir": 1, "door": [Vector2(400, 820), Vector2(520, 820)]}, {"seesaw": Vector2(540, 950), "len": 180, "tilt": 1, "side": -1, "door": [Vector2(8, 1050), Vector2(428, 1050)]}],
		"ink": 700,
		"solution": [[Vector2(12, 440), Vector2(327, 514)]],
	},
	# ---------------------------------------------------------------- World 6: Storm
	# New: steady wind (6-1), gusts (6-4), turning wind (6-7). The wind blows
	# while there's water in the start tank, then dies down.
	{
		"id": "6-1", "name": "Tailwind",
		"hint": "The wind blows while the tank pours. Let it carry the water over",
		"count": 1000,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(530, 980, 182, 320),
		"traps": [Rect2(8, 1060, 490, 240)],
		"nodraw": [Rect2(320, 140, 210, 900)],
		"wind": {"x": 0.1},
		"ink": 600,
		"guide": [[Vector2(20, 426), Vector2(311, 586)]],
		"solution": [[Vector2(20, 426), Vector2(311, 586)]],
	},
	{
		"id": "6-2", "name": "Windbreak",
		"hint": "The wind blows the water off course. Build a wall against it",
		"count": 1000,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(60, 1000, 260, 300),
		"traps": [Rect2(350, 1060, 362, 240)],
		"wind": {"x": 0.1},
		"ink": 700,
		"solution": [[Vector2(300, 560), Vector2(330, 990)]],
	},
	{
		"id": "6-3", "name": "Headwind",
		"hint": "The wind pushes back. Aim further",
		"count": 1000,
		"tank": {"x": 420, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 250, 300),
		"traps": [Rect2(290, 1060, 422, 240)],
		"nodraw": [Rect2(8, 640, 270, 340)],
		"wind": {"x": 0.115},
		"ink": 700,
		"solution": [[Vector2(684, 438), Vector2(192, 632)]],
	},
	{
		"id": "6-4", "name": "Blown ring",
		"hint": "Only the wind can carry water through this ring",
		"count": 1000,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(420, 1000, 292, 300),
		"traps": [Rect2(8, 1060, 380, 240)],
		"markers": [Vector2(600, 760)],
		"nodraw": [Rect2(360, 560, 352, 380)],
		"wind": {"x": 0.1},
		"ink": 700,
		"solution": [[Vector2(12, 440), Vector2(340, 540)]],
	},
	{
		"id": "6-5", "name": "Into the wind",
		"hint": "Throw the water against the wind and through the ring",
		"count": 1050,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 300, 260),
		"traps": [Rect2(340, 1080, 372, 220)],
		"markers": [Vector2(185, 690)],
		"nodraw": [Rect2(60, 560, 230, 300)],
		"wind": {"x": 0.12},
		"ink": 500,
		"solution": [[Vector2(433, 403), Vector2(296, 582)]],
	},
	{
		"id": "6-6", "name": "Windy bucket",
		"hint": "The wind can fill a bucket you cannot reach",
		"count": 1050,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"nodraw": [Rect2(330, 140, 382, 600)],
		"wind": {"x": 0.1},
		"movers": [{"tipper": Vector2(600, 820), "w": 140, "h": 110, "need": 0.2, "dir": -1, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 700,
		"solution": [[Vector2(12, 440), Vector2(310, 540)]],
	},
	{
		"id": "6-7", "name": "Shelter",
		"hint": "The ring is right under the tank, but the wind blows the stream away",
		"count": 1050,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 330, 260),
		"traps": [Rect2(370, 1080, 342, 220)],
		"markers": [Vector2(180, 800)],
		"wind": {"x": 0.11},
		"ink": 600,
		"solution": [[Vector2(250, 520), Vector2(260, 990)]],
	},
	{
		"id": "6-8", "name": "Breezy",
		"hint": "The wind is on your side. Let it carry the water over",
		"count": 1000,
		"tank": {"x": 420, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 960, 220, 340),
		"traps": [Rect2(250, 1060, 462, 240)],
		"nodraw": [Rect2(230, 140, 230, 880)],
		"wind": {"x": -0.1},
		"ink": 900,
		"solution": [[Vector2(708, 426), Vector2(470, 586)]],
	},
	{
		"id": "6-9", "name": "Gusts",
		"hint": "Gusts come and go. Shield the stream",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 250, 300),
		"traps": [Rect2(280, 1060, 432, 240)],
		"wind": {"x": 0.07, "mode": "gust", "period": 3.0},
		"ink": 900,
		"guide": [[Vector2(330, 620), Vector2(230, 960)]],
		"solution": [[Vector2(330, 620), Vector2(230, 960)]],
	},
	{
		"id": "6-10", "name": "Storm door",
		"hint": "Gusts help you reach the key. Then catch everything",
		"count": 1300,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1020, 320, 280),
		"traps": [Rect2(350, 1060, 362, 240)],
		"keys": [{"at": Vector2(420, 760), "door": [Vector2(8, 1020), Vector2(328, 1020)]}],
		"wind": {"x": 0.07, "mode": "gust", "period": 3.0},
		"ink": 860,
		"solution": [[Vector2(12, 460), Vector2(220, 530)], [Vector2(708, 840), Vector2(320, 1000)]],
	},
	{
		"id": "6-11", "name": "Gust ring",
		"hint": "Only a gust can carry water through the ring",
		"count": 1200,
		"tank": {"x": 420, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(440, 1000, 272, 300),
		"traps": [Rect2(8, 1060, 400, 240)],
		"markers": [Vector2(160, 690)],
		"nodraw": [Rect2(60, 480, 380, 360)],
		"wind": {"x": -0.12, "mode": "gust", "period": 3.0},
		"ink": 1050,
		"solution": [[Vector2(708, 460), Vector2(447, 557)], [Vector2(12, 880), Vector2(470, 1010)]],
	},
	{
		"id": "6-12", "name": "Gusty bucket",
		"hint": "Gusts come and go. The bucket fills a bit at a time",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"nodraw": [Rect2(330, 140, 382, 600)],
		"wind": {"x": 0.13, "mode": "gust", "period": 3.0},
		"movers": [{"tipper": Vector2(600, 820), "w": 140, "h": 110, "need": 0.2, "dir": -1, "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 700,
		"solution": [[Vector2(12, 440), Vector2(310, 540)]],
	},
	{
		"id": "6-13", "name": "Turning wind",
		"hint": "This wind changes sides. Catch it both ways",
		"count": 1200,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(270, 1040, 180, 260),
		"traps": [Rect2(8, 1080, 240, 220), Rect2(472, 1080, 240, 220)],
		"wind": {"x": 0.14, "mode": "swing", "period": 3.0},
		"ink": 1040,
		"guide": [[Vector2(12, 660), Vector2(320, 1000)], [Vector2(708, 660), Vector2(400, 1000)]],
		"solution": [[Vector2(12, 660), Vector2(320, 1000)], [Vector2(708, 660), Vector2(400, 1000)]],
	},
	{
		"id": "6-14", "name": "Sway",
		"hint": "The stream sways with the wind. Let it swing through the ring, then catch it",
		"count": 1100,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(400, 1020, 312, 280),
		"traps": [Rect2(8, 1080, 370, 220)],
		"markers": [Vector2(250, 800)],
		"nodraw": [Rect2(170, 640, 160, 280)],
		"wind": {"x": 0.12, "mode": "swing", "period": 2.0},
		"ink": 700,
		"solution": [[Vector2(12, 900), Vector2(440, 1000)]],
	},
	{
		"id": "6-15", "name": "Storm plank",
		"hint": "Keep the plank leaning right while the wind swings",
		"count": 1150,
		"tank": {"x": 240, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1020, 704, 280),
		"movers": [{"seesaw": Vector2(380, 820), "len": 190, "tilt": -1, "side": 1, "door": [Vector2(8, 1020), Vector2(712, 1020)]}],
		"wind": {"x": 0.1, "mode": "swing", "period": 5.0},
		"ink": 800,
		"solution": [[Vector2(166, 478), Vector2(437, 735)]],
	},
	{
		"id": "6-16", "name": "Calm spell",
		"hint": "Gusts nudge the stream sideways. One short wall is all it takes",
		"count": 1000,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1000, 250, 300),
		"traps": [Rect2(280, 1060, 432, 240)],
		"wind": {"x": 0.14, "mode": "gust", "period": 2.0},
		"ink": 1000,
		"solution": [[Vector2(304, 552), Vector2(224, 986)]],
	},
	{
		"id": "6-17", "name": "Gale plank",
		"hint": "Gusts push the water along the plank. Lean it right",
		"count": 1150,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(400, 1020, 312, 280),
		"traps": [Rect2(8, 1060, 360, 240)],
		"nodraw": [Rect2(300, 480, 412, 260)],
		"wind": {"x": 0.12, "mode": "gust", "period": 3.0},
		"movers": [{"seesaw": Vector2(360, 840), "len": 180, "tilt": -1, "side": 1, "door": [Vector2(400, 1020), Vector2(712, 1020)]}],
		"ink": 700,
		"solution": [[Vector2(12, 440), Vector2(290, 600)]],
	},
	{
		"id": "6-18", "name": "Windy key",
		"hint": "Let the wind carry the water through the key",
		"count": 1100,
		"tank": {"x": 60, "w": 240, "floor": 330, "gate_w": 90},
		"goal": Rect2(8, 1040, 704, 260),
		"nodraw": [Rect2(380, 500, 332, 360)],
		"wind": {"x": 0.1},
		"keys": [{"at": Vector2(560, 720), "door": [Vector2(8, 1040), Vector2(712, 1040)]}],
		"ink": 600,
		"solution": [[Vector2(12, 440), Vector2(360, 540)]],
	},
	{
		"id": "6-19", "name": "Two taps, one gale",
		"hint": "The wind pushes both streams away. Bring them home",
		"count": 1300,
		"tank": {"x": 30, "w": 200, "floor": 330, "gate_w": 80},
		"tank2": {"x": 490, "w": 200, "floor": 330, "gate_w": 80},
		"goal": Rect2(8, 1020, 320, 280),
		"traps": [Rect2(350, 1080, 362, 220)],
		"nodraw": [Rect2(320, 620, 140, 380), Rect2(8, 700, 312, 300)],
		"wind": {"x": 0.12},
		"ink": 1050,
		"solution": [[Vector2(250, 480), Vector2(150, 690)], [Vector2(712, 420), Vector2(300, 610), Vector2(206, 689)]],
	},
	{
		"id": "6-20", "name": "Eye of the storm",
		"hint": "Two taps, a turning wind, a ring and a key. The last pour of the storm",
		"count": 1800,
		"tank": {"x": 30, "w": 220, "floor": 340, "gate_w": 90},
		"tank2": {"x": 470, "w": 220, "floor": 340, "gate_w": 90},
		"goal": Rect2(200, 1020, 320, 280),
		"traps": [Rect2(8, 1080, 170, 220), Rect2(542, 1080, 170, 220)],
		"markers": [Vector2(360, 700)],
		"keys": [{"at": Vector2(140, 800), "door": [Vector2(200, 1020), Vector2(520, 1020)]}],
		"wind": {"x": 0.06, "mode": "swing", "period": 5.0},
		"ink": 1250,
		"solution": [[Vector2(708, 520), Vector2(420, 640)], [Vector2(12, 860), Vector2(290, 990)], [Vector2(708, 860), Vector2(430, 990)]],
	},
]


static func count() -> int:
	return LIST.size()


static func get_level(i: int) -> Dictionary:
	return LIST[i]


## Which world (0-based) a level belongs to.
static func world_of(i: int) -> int:
	return clampi(int(String(LIST[i].id).get_slice("-", 0)) - 1, 0, WORLDS.size() - 1)


static func world_count() -> int:
	return world_of(LIST.size() - 1) + 1


## Indices of the levels in one world (from their ids, so worlds can grow to
## LEVELS_PER_WORLD one at a time).
static func levels_in_world(w: int) -> Array:
	var out := []
	for i in LIST.size():
		if world_of(i) == w:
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
	# Start tanks: one, or two ("tank2") that pour at the same time and share the water.
	var n_water := int(lv.get("count", 1500))
	var defs: Array = [lv.tank]
	if lv.has("tank2"):
		defs.append(lv.tank2)
	g.tanks = []
	for k in defs.size():
		var share := n_water / defs.size() + (n_water % defs.size() if k == 0 else 0)
		var tk := _make_tank(defs[k], share)
		walls.append_array(tk.walls)
		g.tanks.append(tk)
	var t0: Dictionary = g.tanks[0]
	g.tank_top = t0.top
	g.gate = t0.gate
	g.gate_y = t0.gate_y
	g.tank_poly = t0.poly
	g.tank_block = t0.block
	g.tank_outline = t0.outline
	g.tank_outline2 = t0.outline2
	g.spawn = t0.spawn
	g.tank_rect = t0.rect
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
	# Cups: fill one to its line and its floor opens (and its linked door, if any).
	g.cups = lv.get("cups", [])
	g.cup_open = []
	for c in g.cups:
		var cr: Rect2 = c.rect
		walls.append([cr.position, Vector2(cr.position.x, cr.end.y)])
		walls.append([Vector2(cr.end.x, cr.position.y), cr.end])
		g.cup_open.append(false)
	# Moving parts. Their clock (g.t, seconds) starts when the gate opens. You
	# can't draw where they move, so a drawn line never cuts through one.
	g.movers = lv.get("movers", [])
	g.wind = lv.get("wind", {})
	for m in g.movers:
		if m.has("slider"):
			var a: Vector2 = m.slider[0]
			var b: Vector2 = m.slider[1]
			var mv: Vector2 = m.move
			var r := Rect2(a, Vector2.ZERO).expand(b).expand(a + mv).expand(b + mv)
			g.nodraw.append(r.grow(WALL_R + 6.0))
		elif m.has("wheel"):
			g.nodraw_circles.append([m.wheel, float(m.r) + WALL_R + 6.0])
			if m.get("casing", false):
				for sgm in casing_segments(m):
					walls.append(sgm)
		elif m.has("tipper"):
			# The part of a circle round the hinge that the bucket swings through.
			var span := deg_to_rad(215.0)
			var start := deg_to_rad(175.0) if float(m.get("dir", 1)) > 0.0 else deg_to_rad(150.0)
			g.nodraw_circles.append([tipper_hinge(m), tipper_reach(m) + WALL_R + 6.0, start, span])
		elif m.has("car"):
			# You can't draw anywhere the car travels.
			var r0 := car_rect(m, m.car)
			g.nodraw.append(r0.merge(car_rect(m, m.to)).grow(WALL_R + 6.0))
		elif m.has("seesaw"):
			# A fixed stand under the pivot, and a no-draw box round the plank's swing.
			var p: Vector2 = m.seesaw
			var ln := float(m.len)
			walls.append([p, p + Vector2(-34, 70)])
			walls.append([p, p + Vector2(34, 70)])
			walls.append([p + Vector2(-34, 70), p + Vector2(34, 70)])
			var dy := ln * sin(float(m.get("max", SEESAW_MAX)))
			g.nodraw.append(Rect2(p.x - ln, p.y - dy, 2.0 * ln, 2.0 * dy + 70.0).grow(WALL_R + 6.0))
	reset_movers(g)
	g.ink = float(lv.get("ink", 1200))
	g.stars = lv.get("stars", [50, 80, 95])
	g.count = int(lv.get("count", 1500))
	return g


## One start tank: walls, gate and the areas used for spawning, drawing and
## checking it has drained.
static func _make_tank(t: Dictionary, n_water: int) -> Dictionary:
	var tk := {}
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
	var funnel_area: float = (t.w + gw) * 0.5 * fh
	var need := n_water * 30.0 * 1.25
	var top: float = fl - maxf(100.0, (need - funnel_area) / (t.w - 2 * WALL_R))
	tk.top = top
	tk.count = n_water
	tk.walls = [
		[Vector2(x0, top), Vector2(x0, fl)],
		[Vector2(x1, top), Vector2(x1, fl)],
		[Vector2(x0, fl), Vector2(ga, gy)],
		[Vector2(x1, fl), Vector2(gb, gy)],
	]
	tk.gate = [Vector2(ga, gy), Vector2(gb, gy)]
	tk.gate_y = gy
	tk.poly = PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, fl), Vector2(gb, gy), Vector2(ga, gy), Vector2(x0, fl)])
	# You can't draw inside the start tank (or on its walls), but you can draw
	# anywhere around it.
	tk.block = Geometry2D.offset_polygon(tk.poly, WALL_R + LINE_R + 2.0)[0]
	tk.outline = PackedVector2Array([Vector2(x0, top), Vector2(x0, fl), Vector2(ga, gy)])
	tk.outline2 = PackedVector2Array([Vector2(x1, top), Vector2(x1, fl), Vector2(gb, gy)])
	tk.spawn = Rect2(x0 + 10, top + 6, t.w - 20, fl - top - 6)
	# Anything above the gate (and inside the tank's width) still counts as in the tank.
	tk.rect = Rect2(x0 - 4, top - 400, t.w + 8, gy - 3 - (top - 400))
	return tk


## Fills the start tank(s) with the level's water.
static func fill_tanks(sim: Node2D, g: Dictionary) -> void:
	if g.tanks.size() == 1:
		sim.reset(g.count, g.spawn)
		return
	var pts := PackedVector2Array()
	for tk in g.tanks:
		sim.reset(tk.count, tk.spawn)
		pts.append_array(sim.get_positions())
	sim.set_positions(pts)


## Water still in the start tank(s).
static func in_tanks(sim: Node2D, g: Dictionary) -> int:
	var n := 0
	for tk in g.tanks:
		n += sim.count_in_rect(tk.rect)
	return n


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
	var t: float = 0.0 if g.get("frozen", false) else g.t # the skip test freezes parts
	for k in g.movers.size():
		var m: Dictionary = g.movers[k]
		if m.has("slider"):
			var off: Vector2 = m.move * (0.5 - 0.5 * cos(TAU * t / float(m.period)))
			out.append([m.slider[0] + off, m.slider[1] + off])
		elif m.has("wheel"):
			var n: int = m.get("arms", 2)
			for i in n:
				var a: float = m.get("angle", 0.0) + TAU * i / n + float(m.speed) * t
				out.append([m.wheel, m.wheel + Vector2(cos(a), sin(a)) * float(m.r)])
		elif m.has("tipper"):
			var c := tipper_corners(m, mover_angle(g, k))
			out.append([c[0], c[1]])
			out.append([c[1], c[2]])
			out.append([c[2], c[3]])
			# A bucket's linked door stays shut until the bucket first tips.
			if m.has("door") and g.mstate[k].opened < 0.0:
				out.append([m.door[0], m.door[1]])
		elif m.has("seesaw"):
			var a := mover_angle(g, k)
			var d := Vector2(cos(a), sin(a)) * float(m.len)
			out.append([m.seesaw - d, m.seesaw + d])
			# A seesaw's linked door is open only while the plank leans to its side.
			if m.has("door") and seesaw_door(g, k) < 0.5:
				out.append([m.door[0], m.door[1]])
		elif m.has("car"):
			var rc := car_rect(m, car_pos(g, k))
			var bl := Vector2(rc.position.x, rc.end.y)
			out.append([rc.position, bl])
			out.append([rc.end, Vector2(rc.end.x, rc.position.y)])
			if not car_open(g, k):
				out.append([bl, rc.end])
	return out


## How open a seesaw's linked door is (0 shut, 1 open): it opens as the plank
## leans down on the door's side (`side`, +1 right, -1 left).
static func seesaw_door(g: Dictionary, k: int) -> float:
	var m: Dictionary = g.movers[k]
	var mx := float(m.get("max", SEESAW_MAX))
	var a: float = g.mstate[k].a * float(m.get("side", 1))
	return clampf(0.5 + 0.5 * a / mx, 0.0, 1.0)


## A cable car's bucket at centre c.
static func car_rect(m: Dictionary, c: Vector2) -> Rect2:
	return Rect2(c - Vector2(float(m.w), float(m.h)) * 0.5, Vector2(float(m.w), float(m.h)))


## Seconds a cable car takes to travel one way.
static func car_trip(m: Dictionary) -> float:
	return Vector2(m.car).distance_to(m.to) / CAR_SPEED


## Where a cable car's bucket is now: waiting at the start, travelling out,
## emptying at the far end, or travelling back.
static func car_pos(g: Dictionary, k: int) -> Vector2:
	var m: Dictionary = g.movers[k]
	var st: Dictionary = g.mstate[k]
	if st.go < 0.0:
		return m.car
	var e: float = g.t - st.go
	var tt := car_trip(m)
	var u := 0.0
	if e < tt:
		u = e / tt
	elif e < tt + CAR_DUMP:
		u = 1.0
	else:
		u = 1.0 - clampf((e - tt - CAR_DUMP) / tt, 0.0, 1.0)
	return Vector2(m.car).lerp(m.to, u * u * (3.0 - 2.0 * u))


## True while a cable car's floor is open at the far end.
static func car_open(g: Dictionary, k: int) -> bool:
	var st: Dictionary = g.mstate[k]
	if st.go < 0.0:
		return false
	var e: float = g.t - st.go
	var tt := car_trip(g.movers[k])
	return e >= tt and e < tt + CAR_DUMP


static func car_need(g: Dictionary, m: Dictionary) -> int:
	return maxi(8, int(g.count * float(m.get("need", 0.15))))


## A wheel's casing: a fixed curved wall round the lower part of the wheel, on
## the side the arms scoop up, so water poured in is lifted out over the top and
## a pool beside it can't leak past. It is a real wall, so lines join it.
static func casing_segments(m: Dictionary) -> Array:
	var c: Vector2 = m.wheel
	var rr := float(m.r) + CASING_GAP
	# Clockwise wheels scoop from right to left along the bottom and lift up the
	# left side; anticlockwise ones the other way round.
	var cw := float(m.speed) > 0.0
	var a0 := deg_to_rad(10.0) if cw else deg_to_rad(-30.0)
	var a1 := deg_to_rad(210.0) if cw else deg_to_rad(170.0)
	var n := 10
	var out := []
	for i in n:
		var p0 := c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * rr
		var p1 := c + Vector2.from_angle(lerpf(a0, a1, float(i + 1) / n)) * rr
		out.append([p0, p1])
	return out


## Fresh state for the moving parts (before a pour).
static func reset_movers(g: Dictionary) -> void:
	g.t = 0.0
	g.wind_now = 0.0
	g.wind_last = 0.0
	g.mstate = []
	for m in g.movers:
		if m.has("tipper"):
			g.mstate.append({"tip": -1.0, "opened": -1.0})
		elif m.has("car"):
			g.mstate.append({"go": -1.0, "full": -1.0, "since": 0.0, "n": 0})
		elif m.has("seesaw"):
			var a0 := float(m.get("tilt", -1)) * float(m.get("max", SEESAW_MAX))
			g.mstate.append({"a": a0, "goal": a0})
		else:
			g.mstate.append({})


## Current angle of a tipper or seesaw (radians, + is clockwise).
static func mover_angle(g: Dictionary, k: int) -> float:
	var m: Dictionary = g.movers[k]
	var st: Dictionary = g.mstate[k]
	if m.has("seesaw"):
		return st.a
	if st.tip < 0.0:
		return 0.0
	var e: float = g.t - st.tip
	var u := clampf(e / TIP_TIME, 0.0, 1.0)
	if m.get("refill", false) and e > TIP_TIME + TIP_HOLD:
		# A refilling bucket swings back upright after it has emptied.
		u = 1.0 - clampf((e - TIP_TIME - TIP_HOLD) / TIP_TIME, 0.0, 1.0)
	return float(m.get("dir", 1)) * TIP_ANGLE * u * u * (3.0 - 2.0 * u)


## A tipper bucket's corners (top-left, bottom-left, bottom-right, top-right),
## turned by angle round its hinge: the bottom corner on the side it tips to,
## so it falls over like a knocked glass and gets out of the water's way.
static func tipper_corners(m: Dictionary, angle: float) -> Array:
	var c: Vector2 = m.tipper
	var h := tipper_hinge(m)
	var hw := float(m.w) * 0.5
	var hh := float(m.h) * 0.5
	var out := []
	for v in [Vector2(-hw, -hh), Vector2(-hw, hh), Vector2(hw, hh), Vector2(hw, -hh)]:
		out.append(h + (c + v - h).rotated(angle))
	return out


static func tipper_hinge(m: Dictionary) -> Vector2:
	return m.tipper + Vector2(float(m.w) * 0.5 * signf(float(m.get("dir", 1))), float(m.h) * 0.5)


## Distance from the hinge to the far corner.
static func tipper_reach(m: Dictionary) -> float:
	return Vector2(float(m.w), float(m.h)).length()


static func tipper_rect(m: Dictionary) -> Rect2:
	return Rect2(m.tipper - Vector2(float(m.w), float(m.h)) * 0.5, Vector2(float(m.w), float(m.h)))


static func tipper_need(g: Dictionary, m: Dictionary) -> int:
	return int(ceilf(float(m.get("need", 0.15)) * g.count))


## The wind's push at time g.t (sideways gravity, px per step squared; + is
## to the right). Steady wind blows all the time; gusts come and go; a turning
## wind swings from one side to the other.
static func wind_target(g: Dictionary) -> float:
	var w: Dictionary = g.wind
	var x := float(w.x)
	var period := float(w.get("period", 0.0))
	match w.get("mode", "steady"):
		"gust":
			return x * (0.5 - 0.5 * cos(TAU * g.t / period))
		"swing":
			return x * cos(TAU * g.t / period)
	return x


static func has_motion(g: Dictionary) -> bool:
	return not g.movers.is_empty() or not g.wind.is_empty()


## Moves the parts that react to the water, for `steps` sim steps. A tipper
## tips once it holds enough water; a seesaw leans towards the side with more
## water on it. Returns [["tip" or "flip", index], ...] for sounds.
static func update_movers(g: Dictionary, sim: Node2D, steps: int) -> Array:
	var ev := []
	if steps <= 0 or g.get("frozen", false):
		return ev
	if not g.wind.is_empty():
		# Wind blows while there's water in the start tanks and for a short
		# while after (so the last of the stream is carried too), then dies
		# down, so the water can settle before it's scored.
		if in_tanks(sim, g) > 0:
			g.wind_last = g.t
		var target := wind_target(g) if g.t - float(g.get("wind_last", 0.0)) < WIND_LINGER else 0.0
		g.wind_now = move_toward(g.wind_now, target, WIND_RAMP * steps)
		sim.gravity_px = GRAVITY + Vector2(g.wind_now, 0.0)
	for k in g.movers.size():
		var m: Dictionary = g.movers[k]
		var st: Dictionary = g.mstate[k]
		if m.has("tipper"):
			if st.tip >= 0.0 and m.get("refill", false) and g.t - st.tip >= 2.0 * TIP_TIME + TIP_HOLD:
				st.tip = -1.0 # upright again: ready to fill and tip once more
			if st.tip < 0.0 and sim.count_in_rect(tipper_rect(m)) >= tipper_need(g, m):
				st.tip = g.t
				if st.opened < 0.0:
					st.opened = g.t # its linked door (if any) opens for good
				ev.append(["tip", k])
		elif m.has("car"):
			if st.go >= 0.0 and g.t - st.go >= 2.0 * car_trip(m) + CAR_DUMP:
				st.go = -1.0 # back at the start: ready to fill again
			# Once filled to its line it waits until no more water is arriving
			# (or CAR_WAIT at most), then sets off.
			if st.go < 0.0:
				var n: int = sim.count_in_rect(car_rect(m, m.car))
				if st.full < 0.0 and n >= car_need(g, m):
					st.full = g.t
					st.since = g.t
					st.n = n
				elif st.full >= 0.0 and n > st.n + 3:
					st.since = g.t
					st.n = n
				if st.full >= 0.0 and (g.t - st.since >= CAR_SETTLE or g.t - st.full >= CAR_WAIT):
					st.go = g.t
					st.full = -1.0
					ev.append(["tip", k])
		elif m.has("seesaw"):
			var p: Vector2 = m.seesaw
			var ln := float(m.len)
			var mx := float(m.get("max", SEESAW_MAX))
			var h := 200.0 + ln * sin(mx) + 10.0
			var left: int = sim.count_in_rect(Rect2(p.x - ln, p.y - 200.0, ln, h))
			var right: int = sim.count_in_rect(Rect2(p.x, p.y - 200.0, ln, h))
			var need := maxi(12, int(g.count * 0.01))
			if right - left > need and st.goal < 0.0:
				st.goal = mx
				ev.append(["flip", k])
			elif left - right > need and st.goal > 0.0:
				st.goal = -mx
				ev.append(["flip", k])
			st.a = move_toward(st.a, st.goal, SEESAW_RATE * steps)
	return ev


## True while a cable car is filled and about to leave, or on its way: the
## score must wait for it, even though the water in it looks still.
static func parts_busy(g: Dictionary) -> bool:
	for k in g.movers.size():
		if g.movers[k].has("car"):
			var st: Dictionary = g.mstate[k]
			if st.go >= 0.0 or st.full >= 0.0:
				return true
	return false


## Seconds the water must stay still before the score is taken. A sliding door
## can hold water back for most of its cycle, so with moving parts we wait a
## whole cycle of the slowest one.
static func calm_needed(g: Dictionary) -> float:
	var t := 1.5
	for m in g.movers:
		if m.has("slider"):
			t = maxf(t, float(m.period) + 0.5)
	return t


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


## How full each cup must be (share of the level's water) before it opens.
static func cup_need(g: Dictionary, k: int) -> int:
	return int(ceilf(float(g.cups[k].get("need", 0.15)) * g.count))


## Opens cups that hold enough water. Returns the indices that opened just now.
static func update_cups(g: Dictionary, sim: Node2D) -> Array:
	var opened := []
	for k in g.cups.size():
		if not g.cup_open[k] and sim.count_in_rect(g.cups[k].rect) >= cup_need(g, k):
			g.cup_open[k] = true
			opened.append(k)
	return opened


## Fixed walls, gate, closed doors, pegs and drawn lines, packed for FluidSim.
static func static_segments(g: Dictionary, lines: Array, gate_open: bool) -> Array:
	var pts := PackedVector2Array()
	var radii := PackedFloat32Array()
	for w in g.walls:
		pts.append(w[0]); pts.append(w[1]); radii.append(WALL_R)
	if not gate_open:
		for tk in g.tanks:
			pts.append(tk.gate[0]); pts.append(tk.gate[1]); radii.append(WALL_R)
	for p in g.pegs:
		pts.append(p); pts.append(p); radii.append(PEG_R)
	for k in g.keys.size():
		if not g.door_open[k]:
			var d: Array = g.keys[k].door
			pts.append(d[0]); pts.append(d[1]); radii.append(WALL_R)
	for k in g.cups.size():
		if not g.cup_open[k]:
			var cr: Rect2 = g.cups[k].rect
			pts.append(Vector2(cr.position.x, cr.end.y)); pts.append(cr.end); radii.append(WALL_R)
			if g.cups[k].has("door"):
				var d: Array = g.cups[k].door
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
			if c.size() < 4:
				return true
			# A part circle: [centre, radius, start angle, span], clockwise.
			var a := fposmod((p - c[0]).angle() - float(c[2]), TAU)
			var pad := (LINE_R + WALL_R) / maxf(1.0, p.distance_to(c[0]))
			if a <= float(c[3]) + pad or a >= TAU - pad or p.distance_to(c[0]) < 24.0:
				return true
	for tk in g.tanks:
		if Geometry2D.is_point_in_polygon(p, tk.block):
			return true
	return false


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
