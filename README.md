# Drawn to Water

A 2D Godot 4 game: water is released from a tank after a countdown and the
player draws lines to guide it into the goal tank.

## Vertical slice

Title screen, level select, settings, 10 levels in World 1, stars, sound and music,
saved progress. See CLAUDE.md for the rules, code map and tools.

## Step 1: physics feasibility test

`game/` is a Godot 4.7 project. The physics test that started it:

- Water: ~500 to 8000 particles, simulated with **double density relaxation**
  (Clavet et al. 2005, a position-based SPH method). It's stable at large time
  steps, cheap, and gives cohesive, splashy water.
- The sim is C++ (`native/src/fluid_sim.cpp`) loaded as a GDExtension, so it
  runs at native speed on desktop/Android/iOS and as WebAssembly on the web.
  Neighbour search uses a uniform grid with particles re-sorted by cell every
  step (cache friendly), and walls/drawn lines use a second coarse grid.
- Rendering: every particle is drawn as a soft blob in one MultiMesh call into
  a half-resolution offscreen image, and `game/water.gdshader` thresholds that
  into smooth "metaball" water with a light rim and foam on fast spray.
- On screen: FPS (and the lowest FPS seen since the gate opened), particle
  count, physics cost per step, and how much water reached the goal.
- Controls: −/+ change the particle count, Reset, Clear lines, draw with a
  finger or mouse (limited ink, shown by the red bar).

### Level rules (apply to every level)

1. Start tanks have a funnel floor, so every drop drains out once the gate opens.
2. The countdown before the gate opens is 5 seconds, so there's time to draw.
3. The goal tank must hold 100% of the water with room to spare, and its
   count area reaches the floor, so a perfect run reads 100%.

`game/tools/rules_check.gd` checks rules 1 and 3 headless:
`godot --headless --path game -s res://tools/rules_check.gd`

### Building

Requires Godot 4.7, Python + SCons, and for the web build Emscripten.

```sh
git submodule update --init
cd native
scons platform=linux target=template_debug          # desktop (also windows / macos)
scons platform=web target=template_release threads=no   # web, single-threaded
```

The libraries land in `game/bin/`. Open `game/` in Godot to run it.

### Web export

Use the "Web" export preset (single-threaded, extensions on, so it needs no
special server headers). `tools/pack_web.py build/web build/site` repackages
the export so it fits the claude.ai artifact host (gzips the 44 MB engine and
unpacks it in the browser).

`game/tools/bench.gd` runs the sim headless and prints timings:
`godot --headless --path game -s res://tools/bench.gd -- 4000 600`
