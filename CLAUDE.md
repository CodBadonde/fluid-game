# Drawn to Water: standing rules

These rules apply to anyone (human or Claude) building this game. Read this file before
making changes.

Project hub (plan, decisions, links): https://claude.ai/artifact/ENjP1S2z6p8dcMjrat4Gft

## The game

**Drawn to Water** is a 2D Godot 4 puzzle game. Water waits in a start tank, a gate opens
after a countdown, and the player draws lines to guide the water past markers into a
goal tank. The score is how much of the water reaches the goal. It's aimed at mobile
(Android, iPhone) and Steam.

## Working with Conor

- Conor owns the game and is not a programmer. Claude writes the code, and Conor
  plays, reviews and asks for changes.
- Explain things plainly: say what changed and what Conor will notice when playing.
  Avoid jargon. If a technical term is unavoidable, explain it in a few words.
- Conor mostly tests on a phone. Every playable change should be exported to the web
  build (see below) so it can be opened from a link.
- Don't make Conor repeat feedback. Once something is decided, record it here or in
  the project hub and follow it from then on.

## Performance comes first

"A clean running game beats a game struggling to run."

- Target 60 FPS on cheap Android phones, not just flagships. When a feature and the
  frame rate conflict, the frame rate wins.
- The water simulation is the main cost. Keep everything else light: flat shapes,
  no glow, blur or see-through water effects.
- Measure, don't guess. The in-game stats panel shows FPS, the lowest FPS and
  milliseconds per physics step. `game/tools/bench.gd` measures sim cost headless.
- The sim runs at most one physics step per frame. If a phone can't keep up, the water
  slows down slightly rather than the frame rate collapsing. Keep that behaviour.

## Level rules (every level)

1. **The start tank drains completely.** Tank floors are funnels that slope to the
   gate, so no water is left on ledges.
2. **The countdown before the gate opens is 5 seconds**, so there's time to draw.
3. **The goal tank holds 100% of the water with room to spare**, and its count area
   reaches the floor, so a perfect run reads 100%.
4. **Max 4,000 particles** per level, unless the level is re-tested for frame rate
   and goal capacity at a higher count.

5. **Every level is beatable at 3 stars.** Each level in `game/scripts/levels.gd` carries a
   designer `solution` (lines) that must fit the ink and score 3 stars. With no lines at
   all, a level must not pass.

Check all rules with the test script after changing any level:

```sh
godot --headless --path game -s res://tools/rules_check.gd      # add -- 1-3 for one level
```

It must end with `ALL LEVELS PASS`.

### Level design tools

- Levels are data in `game/scripts/levels.gd`. Start tank height is worked out from the
  amount of water (about three-quarters full), so only set its x, width, floor and gate.
- `tools/solve.gd` nudges a level's solution lines to find a better score:
  `godot --headless --path game -s res://tools/solve.gd -- 1-6 80`
- `tools/sol.gd -- 5-1 5-2` plays the designer solution and the no-lines run for each
  level; `tools/probe.gd -- <id> "x,y x,y"` swaps in up to 8 probe rings (fewer if the
  level has key rings) to see where the water goes, for placing rings.
- `tools/try.gd` scores candidate lines for one level; `tools/robust.gd` replays each
  solution with every point nudged a few pixels and flags levels whose score collapses
  ("FIDDLY"). Players never draw the exact line, so keep every level forgiving.
- `tools/world_shots.gd` screenshots level select for each world.
- `tools/level_shots.gd` and `tools/ui_shots.gd` save screenshots (need a display, e.g.
  `xvfb-run ... --rendering-driver opengl3`).
- Water splashes back up a ramp and runs down the screen edges. Put a ramp's high end
  against a wall or screen edge, and let goal tanks reach the edge they sit beside.

## Worlds and mechanics (built 13-14 Dec 2026, for Conor's review)

- 20 levels per world (`Levels.LEVELS_PER_WORLD`; Conor chose 6 worlds of 20 on 14 Dec 2026). Level ids are `<world>-<n>`. Each
  world swaps only its two background tones and its scene (`Scenery`, by world index:
  meadow, coast, mountains, dunes; World 5 reuses meadow until it has its own) and has its own music.
- **World 1 Spring:** lines, walls, gold rings, pegs, no-draw zones.
- **World 2 Coast (free tier with World 1):** *traps* (striped open tanks with a cross
  badge: water that lands in them is lost) from 2-1, and *key rings* from 2-9 (a gold
  ring with a key drawn in it; once 10% of the water has passed through, its door, a
  wall with gold studs and a padlock, slides open). A dotted line links each key to
  its door. Keys don't count towards stars; they just open the way.
- **World 3 Peaks:** *sliders* (bars that glide to a point and back) from 3-1, used as
  doors in a wall, trapdoors in a floor and pushers that sweep a shelf, and *cable cars*
  from 3-9 (`car` mover: a bucket hanging from a cable with a dashed gold fill line;
  once filled to the line and no more water is arriving it travels to the far end,
  opens its floor, then comes back). A cable car runs under a roof wall with a hole
  over its start, so water can only cross by riding it. Water riding in a car counts
  for rings it passes. Sliders run on the water's own clock (steps simulated), so a
  Retry plays out exactly the same and a slow phone sees the same pour, just slower.
  Their whole path is a no-draw area, so a drawn line never crosses a moving part.
  *Wheels* were taken out of World 3 (14 Dec 2026): water can only move so fast per
  step, so a wheel can't lift or throw water and players found them pointless.
- Pacing (Cut the Rope / Happy Glass style), for 20 levels: 1-3 teach piece A with a
  hint, 4-7 practise it, 8 a breather, 9-11 teach piece B, 12-15 practise and combine,
  16 a breather, 17-19 mix everything, 20 a capstone with more water (2-20 High tide).
- **Every piece must matter (Conor's playtest, 14 Dec 2026: "I just drew around them").**
  A piece must sit where the obvious ramp can't avoid it, or the goal must be locked
  until it's used. Keys sit off the natural path. Check with
  `tools/skip_check.gd -- <ids>`, which must print ALL NEED THEIR PIECES (trap-only
  levels are left out: a trap is meant to be avoided). `tools/clip.gd -- <ids>` pulls
  solution ends back out of no-draw areas (a tipper's swing is bigger than it looks).
- **Edge seal makes cups:** a line that slopes down towards a side edge and ends within
  140 px of it gets carried to the edge, which makes a cup that holds water. Lay out
  levels so the natural line doesn't run downhill into a side edge.
- **World 4 Dunes:** *cups* from 4-1 (an open cup with a dashed gold fill line;
  fill it to the line and its floor slides open, along with its linked door if it
  has one) and *two start tanks* from 4-9 (they open together and split the water
  evenly, so one tank alone can reach 50%: lay out two-tank levels so each tank's
  water needs its own line). Every cup level locks something with the cup (the
  goal, another cup's lid) and keeps the cup off the natural path. A cup beside a
  side edge must touch it, or water runs down the gap.
- **World 5 Woods:** *tippers* from 5-1 (a bucket with a dashed gold fill line; fill it
  to the line and it falls over on its hinge, the gold pin at the bottom corner, throwing
  its water to that side and getting out of the way of the stream) and *seesaws* from
  5-9 (a plank on a fixed stand that leans towards the side with more water over it,
  so it tips towards wherever the water lands). Their swing is a no-draw area (a part
  circle for tippers, a hatched box for seesaws). Their state lives in `g.mstate` and
  is moved by `Levels.update_movers`, called once per sim step in both the game and
  the tests, so a Retry plays out the same. Seesaws swing slowly (`SEESAW_RATE`) so
  they never fling water. Water landing far from a seesaw flies over it: drop water
  onto the plank from close above.
  To make them matter (14 Dec 2026), both can carry a `door`: a tipper's door
  (a goal lid, another bucket's lid, a hole in a shelf) opens for good once it tips; a
  seesaw's door is open only while the plank leans to its `side`. A dashed line links
  each to its door. Lessons: a tipping bucket throws its water about 300 px, so make the
  goal wide on that side; put a bucket against a side edge, or water racing down a line
  flies over it; give a goal lid a short wall on any side where a trap waits, or water
  resting on the lid spreads off into the trap; shelves must slope towards their hole.
- **World 6 Storm:** *wind* from 6-1 (sideways gravity, `wind` in the level data). It blows
  while there's water in the start tank and for `WIND_LINGER` (2.5 s) after, so the end of
  the stream is carried too, then dies down so the water can settle before scoring.
  Steady from 6-1, *gusts* that come and go from 6-9, *turning wind* that swings side to
  side from 6-13. Faint streaks with arrow heads drift the way it blows, showing the
  coming wind before the pour. Wind changes `sim.gravity_px`; reset it to
  `Levels.GRAVITY` on Retry. Wind is a tool (carrying water over a no-draw gap to a goal,
  bucket or key) or a hazard (blowing the obvious stream into a trap); `skip_check`
  tests both. Water launched off a line end flies about 200 px by itself, so a gap the
  wind must cross needs to be wider than that. Wind stronger than about half of gravity
  (0.12) pushes water back up a line shallower than about 26 degrees.
- Lines just under a gate that block the stream make it fountain up high. Let the
  stream fall onto a line at a shallow angle, or further down.
- With sliding doors in a level, the score waits for the water to stay still for a
  whole cycle of the slowest slider (`Levels.calm_needed`), because a closed door
  can hold water back.
- Level select shows one world at a time with arrows beside the world name (the
  grid-or-map choice is still open with Conor).
- Code: mechanics data and physics are in `levels.gd` (`static_segments`,
  `add_movers`, `update_doors`, `sim_markers`); drawing is in `scripts/mechanics.gd`.
- Water is chaotic: a line moved by 1 px can change a score a lot. `solve.gd` rounds
  its points so the printed solution is exactly what scored, and `rules_check.gd` also
  checks the solution never crosses a no-draw area.

## How the physics works

- The water is particles simulated in C++ (`native/src/fluid_sim.cpp`), loaded into
  Godot as a GDExtension called `FluidSim`. GDScript is far too slow for this. Keep the
  hot loops in C++.
- The method is double density relaxation (Clavet et al. 2005), a position-based SPH
  method. Neighbour search uses a uniform grid, with particles re-sorted by cell every
  step. Walls and drawn lines are capsule segments in a second, coarser grid.
- Resting water is calmed by pairwise XSPH viscosity and extra damping for nearly-still
  particles. Conor didn't want water that "jiggles" or looks alive at rest. Keep it
  calm, but let it keep flowing and keep its momentum.
- A particle can move at most half its radius per step, so water can't pass through
  thin lines.
- Rendering: one MultiMesh draw of soft blobs into a half-resolution offscreen image.
  `game/water.gdshader` then turns that into one smooth body of water. It must never
  look like dots or sand.

### Building the extension

The web library must be built with Emscripten 4.0.11 (the version Godot 4.7's web
templates use). Android uses NDK 28.1.13356709 (godot-cpp's default) and the Android SDK
from dl.google.com, which the cloud environment can now reach.

```sh
git submodule update --init
cd native
scons platform=linux target=template_debug                 # desktop (or windows / macos)
scons platform=web target=template_release threads=no      # web, single-threaded
ANDROID_HOME=/opt/android-sdk scons platform=android arch=arm64 target=template_debug    # and template_release
```

Output goes to `game/bin/`. Commit the rebuilt libraries along with the source change.

## Code map

- `game/app.tscn` / `scripts/app.gd`: switches screens. A brand-new player goes straight
  into level 1-1; after that the game opens on the title screen.
- `scripts/game.gd`: one level (look, draw, countdown, pour, result, pause).
- `scripts/title.gd`, `scripts/level_select.gd`, `scripts/screen.gd`: menus.
- `scripts/levels.gd`: level data and geometry. `scripts/pal.gd`: the palette and font.
- `scripts/save_data.gd`: stars, best scores and settings in `user://save.json`.
- `scripts/sfx.gd`: sound. All audio is generated by `tools/make_audio.py` (no recorded
  or downloaded sounds); re-run it after changing a sound. Each sound style has its own
  folder, `game/audio/<style>/`, with the same file names. Music is per world in
  `game/audio/music/<world>.ogg`.
- Font: Fredoka (`game/fonts`, SIL Open Font License).

## Game decisions (vertical slice)

- Stars: 1 star = at least 50% in the goal and every ring hit; 2 = 80%; 3 = 95%.
  A ring counts once 10% of the water has passed through it.
- The countdown starts on the first touch or the Start button; "Go now" opens the gate
  early. Drawing stops when the gate opens.
- Retry keeps your lines (Undo and Clear remove them). Restart in the pause menu clears them.
- You can't draw inside the start tank (or on its walls) or in striped no-draw zones, but
  you can draw anywhere around them. Drawing follows the finger's whole path and lays
  line only where drawing is allowed: a stroke that starts inside a blocked area begins
  where the finger leaves it, and a stroke that crosses one stops at its edge and starts
  again on the far side. No ink is used inside blocked areas (Conor, 13 Dec 2026).
- Personal bests (13 Dec 2026, after Conor's playtest): scores show one decimal, the
  result card says "New best!" or your best, and level tiles show your best. At 100% the
  chase becomes using the least ink (stored per level). Level select counts "Perfect
  pours".
- Online leaderboards per level come at launch; Versus (PvP) moves later (Conor chose
  this on 13 Dec 2026).
- Fair scoring (13 Dec 2026, after Conor's "robbed at 99%" report): the score is taken
  only once the start tank is empty, the water is still, AND no more water has reached
  the goal for 1.5 seconds. The water then freezes, so the picture shows exactly what
  was counted. Stray drops outside the goal are drawn as dots and the result says
  "N drops splashed out". A pour is cut off after 30 seconds. Once the gate opens the ink bar
  becomes a blue pour-timer bar (with a stopwatch icon) that drains while the water
  flows, and "Time left" shows for the last 10 seconds. The result screen shows the world and level ("Spring 1-3").
  Level 1-2's hint tells players the score counts once the water stops.
- Slippier water (13 Dec 2026, Conor: "small droplets have too much drag"): wall and
  line friction is 0.02 (was 0.05), set in `Levels.make_sim()`. A line end near a side
  edge seals to the edge (see Phone screen rules), and a goal beside an edge gets a short lip, because
  single drops were slipping through those gaps. Every level's designer solution now
  scores 100%; keep it that way (100% must be reachable on every level).

- Polish pass (13 Dec 2026, "release quality" review): the title screen pour uses the real
  water simulation, with the cup's walls in the simulation and drawn in front of the water,
  so water can never show through or over the cup (tap the scene to pour again). Screens
  change with a quick water wipe (under half a second; tools set `app.instant`). Three
  small stars beside the ink/timer bar light up live as the score passes 1, 2 and 3 stars
  (only once every ring is hit). Tutorial levels (with a `guide`) show a fingertip tracing
  the guide until the player draws. Level tiles pop in; locked tiles show their number.
- Title loop (Conor's idea, 13 Dec 2026): the word "Water" is built from real water
  particles (`FluidSim.set_positions`, points made by `tools/make_title_word.py`) and
  held still for about 2 seconds so it can be read. A wobbly hand-drawn coral line
  sketches itself in, the word lets go and drops as water down the line into a bucket,
  the bucket's plug slides open onto a second hand-drawn line that carries the water
  off the right edge of the screen, then the word fades back in and the loop repeats.
  The simulation is paused whenever the water is still.
- Polish round 2 (13 Dec 2026): buttons carry icons drawn in code (`UI.draw_icon`), Settings
  uses on/off switches (`UI.toggle_row`), Pause is Resume / Restart / Levels plus one row of
  music, sound and vibration icons (a slash means off). 3 stars sets off a gold burst
  (`_celebrate`). Unfilled rings pulse before the pour. "Calm motion" turns off shake,
  wipes and tile pops.

- Level select (Conor chose "Grid now, map later", 14 Dec 2026): keep the level grid with
  world arrows for launch. A world map can come in a later update.

### Phone screen rules (Conor's S25 Ultra playtest, 13 Dec 2026)

- **Camera holes and rounded corners:** every screen places text and buttons inside
  `safe_top` / `safe_bottom` (from `Pal.safe_insets`); only backgrounds fill the whole
  screen. Test with `Pal.test_insets` in screenshot tools.
- **No gaps for water to squeeze through:** a line end within 60 px (`EDGE_SNAP`) of a side
  edge seals to it, a stroke heading for a side edge that stops within 140 px is carried on
  to the edge (phones swallow the last bit of a drag there), and a line end within 26 px
  (`GAP_SEAL`) of a wall or another line joins it. Joins are drawn in the line colour.
- **Edges are always visible:** wherever the screen shows more than the play area (below
  the floor, or beside it on wide screens), that space is hatched and the edge is drawn
  as an ink wall. Water must never stop against something the player can't see.


### Every screen size (Conor's standing rule, 14 Dec 2026)

"Everything optimised for all screen sizes." Learned from the title bug where the
water stopped at a hard line on screens wider than a phone.

- Never assume the screen is 720 wide or 1440 tall. Anything that fills, scrolls or
  runs off the screen (backgrounds, water layers, lines, wipes) must reach
  `left_x` / `right_x` / `top_y` / `bottom_y`, not fixed numbers. Off-screen
  viewports and SubViewports must be sized from the visible area too.
- Text and buttons stay inside the safe area. On wide screens (tablets, PC) HUD bars
  and result labels stay in a centre column (`col_l` / `col_r` in game.gd) next to
  the play area, rather than stretching to the far edges.
- Lists and grids fit their content: the level grid goes from 3 columns to 4 columns
  by 5 rows and shrinks tiles only as needed (up to 20 levels per world).
- Before publishing a screen change, take screenshots at four sizes:
  short phone 720x1280, tall phone 720x1560 with `Pal.test_insets`, tablet 1080x1440,
  and landscape PC 1600x900 (`ui_shots.gd` with `--resolution`). Check that nothing is
  cut off, nothing stops at a hard edge, and nothing is lost in a corner.
- New or changed levels: `tools/screens.sh <out> <ids>` renders them at 720x1280,
  720x1560, 720x1600 and a 900x1200 tablet shape. Look at every shot before publishing.
- Known gap: on a landscape PC the game shows the phone layout in the middle, with
  the background filling the sides. A proper landscape layout for Steam is planned
  for later.

## Phone testing (Android APK)

- Export with the "Android" preset (arm64 only, no Gradle build, package
  `com.drawntowater.game`). Needs Godot 4.7's export templates and, in the editor
  settings, the Android SDK path and a debug keystore.
  `godot --headless --path game --export-debug "Android" ../build/android/DrawnToWater.apk`
- Sign with the debug keystore kept in the project files (`builds/debug.keystore`, user
  `androiddebugkey`, password `android`) so each new APK installs over the last one.
  v0.2 used a different key, so v0.3 needs the old app uninstalled once.
- Put the APK in the project files under `builds/` and give Conor phone install steps.
  Bump `version/code` in the preset each time so it installs over the old one.
- The app icon is `game/icon.png`, drawn in code by `tools/make_icon.py` in the Clean pour palette.

## Phone testing (web build)

- The test link is https://claude.ai/artifact/PVhmtewe2yEaMnxks4hxUd (it held the physics
  test before; it now holds the game).
- Export with the "Web" preset: single-threaded with extensions on, so it needs no
  special server headers.
- Run `python3 tools/pack_web.py build/web build/site`, then publish `build/site` to the
  test artifact link Conor already has. Republish to the **same** link rather than
  making a new one.
- The packer gzips the 44 MB engine file into a small `.wasm` container, because the
  artifact host only accepts known file types under 32 MB. The page unpacks it in the
  browser.

## Art direction: "Clean pour"

Clean pour is the locked art style. Conor chose it on 13 December 2026. Full guide:
https://claude.ai/artifact/318HhgsQpSxhiCWbruJstv

- Flat, rounded shapes on a calm light background. Everything is drawn in code, with
  no hand-painted or AI-generated art in the game.
- Six colours, each with one fixed job:

  | Job | Colour |
  |---|---|
  | Background | `#f3efe6` |
  | Second background tone | `#e9e2d3` / `#e4dccb` |
  | Ink (walls, tanks, text) | `#1f2d3d` |
  | Water | `#1f8bff`, rim `#9fdcff`, deep `#156ad6` |
  | Player's line | `#ff6a3d` |
  | Markers and stars | `#f5b400` |

- Each world swaps only the two background colours. Water, line and gold stay the
  same everywhere.
- Nothing may hide the water. Markers, labels and other level art are drawn behind it
  (Conor, 13 Dec 2026), so players can always see where the water is and spot any drop
  left behind. Only the player's lines, walls and the goal rim sit in front.
- Never use colour as the only clue. Hazards are striped, markers are rings with a
  tick, and no-draw zones are hatched. Check new screens in a colour-blind preview.
- One rounded, friendly font (Fredoka style) and big, thumb-sized buttons.

### Celebration and feedback ("juice") list

- **Countdown:** number bubbles pop and pulse, with a soft tick each second and a
  higher pitch on the last.
- **Gate opens:** a clunk, and the first water bursts out with a splash.
- **Drawing:** a soft pencil sound, and the ink bar shakes slightly when nearly empty.
- **Water lands:** small splash droplets (capped in number) and a watery sound that
  gets fuller as the tank fills.
- **Marker passed:** the ring fills gold, a tick appears, and there's a chime and a
  light phone buzz. Each marker sounds a note higher than the last.
- **Result:** the score counts up, and stars pop in one by one with rising notes, then
  fly into the star counter. A 100% pour gets a bigger splash and fanfare.
- **So close:** at 85 to 99%, show how little was missing, with an "Almost!" banner
  and a one-tap Retry.
- **Failure:** no harsh buzzer. The water drains calmly and Retry is under your thumb.
- **Never wait:** Retry and Next work while the celebration is still playing. From
  finishing one level to playing the next takes one tap and under 3 seconds.
- **Shareable result:** a tidy result card showing the drawn line, made for
  screenshots.
- **Music:** calm and watery, and it can be turned off with one tap.

### Sound rules (13 Dec 2026, sound plan approved by Conor)

- Every sound is made in code by `tools/make_audio.py`, so we own all of it and
  nothing can be pulled from the stores over rights. Don't add downloaded sounds unless
  their licence is CC0 or a paid licence that clearly covers commercial games, and
  record the source and licence here.
- Three sound styles to choose from in Settings and the pause menu: **Glass** (bell
  chimes and soft keys), **Wood** (warm marimba and wood blocks) and **Bubble** (playful
  bubble pops and plucks). Conor likes all three (13 Dec 2026): **Glass is free and the
  default; Wood and Bubble come with the paid full game.** Locked styles still play a
  short preview and show "(full game)". Only the chosen style's sounds are loaded, so
  the extra styles cost nothing while playing (they add about 0.5 MB to the download).
  Until store purchases exist, the test build has a "Full game (test)" switch in
  Settings (`SaveData.full_game`); replace it with the real purchase check.
- Phone-first: phone speakers play almost nothing below about 300 Hz, so low sounds
  carry higher harmonics, and effects are high-passed. Keep files small (music is mono,
  low bit rate).
- Music belongs to each world and is the same for every player (Conor, 13 Dec 2026).
  Sound styles change only the effects. Spring uses the gentle keys track, Coast the
  marimba track, Peaks the bubbly track, Dunes a slow keys track, Woods a brighter marimba track and Storm a slow pluck track (`MUSIC` in `make_audio.py`; remake only
  some worlds with `python3 tools/make_audio.py music coast peaks dunes`). The paid
  upgrade screen (when built) lists the sound styles under "What's in the full game",
  and the Settings preview tap stays.
- Music loops are about 1.5 to 2 minutes, in two sections, because short loops that
  repeat are the most common complaint about puzzle music. Music dips during ring
  chimes and the result, so key sounds come through.
- Silent mode: on iPhone the game uses the "Ambient" audio type, so the silent switch
  mutes it and the player's own music or podcast keeps playing. All sound stops while
  the game is in the background (a call, another app, a hidden browser tab).
- Many mobile players play muted, so every key moment must also read with no sound
  (visuals and vibration carry the meaning; sound is a bonus).
