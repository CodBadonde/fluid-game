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

Check rules 1 and 3 with the test script after changing any level:

```sh
godot --headless --path game -s res://tools/rules_check.gd
```

It must print that the tank empties at every count, and `goal capacity: N of N inside (100.0%)`.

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

```sh
git submodule update --init
cd native
scons platform=linux target=template_debug                 # desktop (or windows / macos)
scons platform=web target=template_release threads=no      # web, single-threaded
```

Output goes to `game/bin/`. Commit the rebuilt libraries along with the source change.

## Phone testing (web build)

- Export with the "Web" preset: single-threaded with extensions on, so it needs no
  special server headers.
- Run `python3 tools/pack_web.py build/web build/site`, then publish `build/site` to the
  test artifact link Conor already has. Republish to the **same** link rather than
  making a new one.
- The packer gzips the 44 MB engine file into a small `.wasm` container, because the
  artifact host only accepts known file types under 32 MB. The page unpacks it in the
  browser.

## Art direction: "Clean pour"

Clean pour is the recommended look, but Conor hasn't made the final pick yet. See
https://claude.ai/artifact/318HhgsQpSxhiCWbruJstv. Until Conor decides otherwise:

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
