# Plan: procedural seabed that scrolls while the boat "sails"

Status: **implemented (phases 1-3 and the chart widget; see "What was built" at the end).** The plan below was written first;
the decisions you made are in section 8, and the differences between the plan and the result are listed in "What was built".

## 1. What the player should see

* The boat stays near the middle of the cube. The **seabed and everything on it slides past underneath** (rocks, coral,
  kelp, sand ripples), so the boat looks like it is travelling.
* The wake behind the boat is as strong as the boat is fast.
* When the boat **stops** (anchored), the seabed decelerates smoothly and **stands still**; the wake dies out.
* The map is **endless and procedural**: the same seed always gives the same world, and the player really travels
  through it. The same data feeds a mini map in the boat panel's Location card (the boat marker moves, a trail shows the way).
* Fish keep living in the water of the cube (they are not part of the scenery), so fishing is unaffected.

## 2. Key design decisions (and why)

| Decision | Why |
|---|---|
| The **world moves, the boat does not** (the boat only keeps its heading and bobs) | It is what you asked for, and it removes the boat route (a closed ellipse) that kept the boat inside the cube. |
| The world is a **tileable height map** (R-half-float image, 256 x 256, covers a 16 x 16 unit "period") that repeats forever | Endless map with no streaming. One image is read by the GPU (terrain shader) and by the CPU (fish clearance, prop heights, mini map): CPU and GPU can never disagree (same rule as the waves: *one shared configuration*). |
| Terrain = **one static grid mesh** (96 x 96) whose vertices are lifted **in the vertex shader** from the height texture at `(xz + world_offset) / period` | AGENTS rule "generate topology once, animate in shaders". No per-frame mesh rebuild, no readback. |
| Props (rocks, coral, kelp...) = **MultiMesh per kind, instance transforms written on the CPU each frame** (about 40 visible) | The CPU has to know where obstacles are anyway (fish avoidance), so one source of truth: the same transform feeds the draw and the fish. 40 transforms per frame is nothing. |
| Props **grow in / shrink away near the cube walls** (scale 0 -> 1 over 0.35 units) | No popping when a prop enters or leaves the cube (same idea as the fish respawn swim-in). |
| Motion state lives in a **pure `BoatTravel`** class (speed, accel, heading, world position) | AGENTS: behavior pure and testable, nodes only draw. Frame-rate independent (`1 - exp(-k * delta)`). |
| All of it in **ocean-local space**, rotates with `DioramaPivot` | AGENTS rules 1 and 2. The scroll vector is defined in ocean space. |
| Configuration in Resources (`SeabedSettings`, travel values in `BoatSettings`) | AGENTS rule 8. |

## 3. New and changed pieces

### New (pure, testable, no nodes)
* `scripts/world/seabed_settings.gd` (Resource): seed, period, texture size, relief height and noise frequencies,
  prop kinds with density / spacing / size range / biome rules.
* `scripts/world/seabed_map.gd` (`SeabedMap`, RefCounted): builds the height image (seamless `FastNoiseLite`, 3 octaves, plus a
  flattening term so relief stays between y = -1.95 and -1.30), places props by hashing grid cells (stable per seed, minimum
  spacing, sitting on the height at their own x/z). API:
  `height_at(world_xz)` (bilinear, wraps), `get_props_near(offset, half_extent)`, `render_minimap(size, offset)`.
* `scripts/ocean/boat_travel.gd` (`BoatTravel`, RefCounted): `target = SAILING | ANCHORED`, speed with acceleration and braking,
  heading (starts straight, slow wander later), `world_position` (Vector2, wrapped to the period), `scroll_velocity`.

### New (nodes / shaders)
* `scripts/world/seabed.gd` (`Seabed`, Node3D, child of `OceanRoot`, replaces `UnderwaterTestProps` as the environment):
  owns the terrain mesh, the prop MultiMeshes and the three environment queries the fish need
  (`get_terrain_height`, `get_obstacles`, `get_points_of_interest` - AGENTS says Phase 6 must keep them).
  `_process` (priority before the fish) reads `BoatTravel`, writes `world_offset` to the terrain material, updates prop instances.
* `shaders/underwater/seabed.gdshader`: vertex = height from texture (+ normals by 4 extra taps), fragment = sand / rock / weed colors by
  height and slope, then the existing `shade_underwater_object` (light, caustics, absorption). Includes `underwater.gdshaderinc`,
  registered with `OceanRoot.register_ocean_material()` like every in-water material.
  A skirt down to the floor (y = -2) makes the cut sides of the diorama solid sand.

### Changed
* `Boat`: no more elliptical route. It stays at its rest point at the cube center (tiny surge / sway), yaw = `BoatTravel` heading.
  Wake strength = `speed / max_speed`. `get_route_point` goes away; the route tests in `test_phase4` are replaced by "stays inside the
  walls", "wake scales with speed", "buoyancy still follows the waves".
* `FishManager` / `FishSimulation`: `environment` type changes from `UnderwaterTestProps` to the new `Seabed` (same three queries).
  The obstacle array is **fixed size** and updated in place each frame (hidden props get radius 0), so the simulation keeps its array.
  Terrain height is looked up with the *current* offset, so fish keep their clearance as the seabed slides under them.
* `BoatPanel`: speed card shows the live speed (0 knots when anchored); a **"Set sail / Drop anchor"** button; the Location card
  uses `SeabedMap.render_minimap` with the boat marker and a short trail; area name from the biome under the boat.
* Settings: sail/anchor state and the world position are saved, so the boat continues where it was.
* Docs: `AGENTS.md` (Boat rules, new World rules), `README.md`, `docs/TEST_PLAN.md`.

## 4. Phases (each one ends with tests and a visible result)

**Phase 1 - the endless seabed (about a day).**
`SeabedSettings`, `SeabedMap` (height only), `seabed.gdshader`, `Seabed` node with a constant scroll speed and a debug key
to freeze it. Replaces the flat sand slab. Fish already work through `get_terrain_height`.
Result: a hilly seabed sliding under the stationary boat.

**Phase 2 - props (about a day).**
Prop placement by cell hash, MultiMeshes (rock, two coral kinds, kelp, shell), edge scale fade, dynamic obstacles and
points of interest for the fish, kelp sway in the shader.
Result: things pass by; fish still steer around them (0 hard corrections).

**Phase 3 - boat travel (about half a day).**
`BoatTravel` (accel / brake / anchor), boat fixed at the center, wake strength from speed, panel button and live speed, save/restore.
Result: press "Drop anchor": the world eases to a stop, the wake fades; "Set sail" reverses it.

**Phase 4 - map and polish (about a day).**
Mini map in the Location card with boat marker and trail, biome names, heading wander (the boat slowly changes course),
drifting particles ("marine snow") and surface foam streaks that move with the speed, optional parallax haze at the cube floor.

## 5. Tests

Headless (pure logic):
* the height image tiles: `height_at(p) == height_at(p + period)`; same seed -> same image and props; another seed differs;
* relief stays inside the allowed band (so fish `depth_min` / terrain clearance are always valid);
* props: minimum spacing respected, each sits on the terrain height, visible set is inside the cube plus the fade margin;
* fade: scale is 0 at the wall and 1 at 0.35 inside, monotonic;
* `BoatTravel`: acceleration and braking are frame-rate independent (15 / 30 / 60 FPS give the same position after 10 s),
  anchored -> offset constant, scroll direction is opposite to the heading, position wraps without jumps;
* fish: 120 s with scrolling and an anchor in the middle -> zero hard corrections, every fish above the *current* terrain;
* boat: still rides the waves (existing surface-error tests), stays inside the walls, wake strength scales with speed.

Real window (`tests/world/inspect_seabed.tscn`, GPU cannot be tested headless):
* the terrain mesh height at 3 sample points equals `SeabedMap.height_at` (a height debug mode renders the value; the test reads pixels);
* frames at offsets 0 / 3 / 6 units look continuous; anchored -> two frames 2 s apart are identical (no creeping);
* no pixel outside the passthrough polygon at 24 orientations; `inspect_boat` / `inspect_fish` / `inspect_catch` still pass.

## 6. Performance notes

Terrain: 18k static vertices, 5 texture taps per vertex, no fragment cost beyond the existing underwater shading. Props: at most
~40 visible instances, one MultiMesh per kind, transforms written into preallocated buffers (no per-frame allocation, no readback).
Everything advances with `delta`, so 15 / 30 / 60 FPS modes behave the same; nothing runs while the window is hidden.
The offset is kept as a double-safe value wrapped to the period, so long sessions never lose float precision.

## 7. Risks

* **Fish and rising ground:** the seabed can rise under a fish. Mitigation: relief limited to 0.65 units, top speed about 0.1 units/s
  (so the ground rises at most about 0.03 units/s), fish already steer up from the floor; the fish test above guards it.
* **Shader normals / half-float precision:** normals from finite differences on a 256 px map can look faceted; if so, bake a
  normal map from the same image (CPU, once).
* **Popping at prop wrap:** covered by the scale fade; check visually in the inspect scene.
* **`main.tscn` re-save by an open editor** (known problem): close or reload the editor after the scene is changed.
* **Boat panel layout** (`FishingBoat.html` look) must keep working: the button needs a place in the layout (proposal: the status box).

## 8. Decisions (answered)

1. **Who stops the boat?** The player, through the map: the boat panel has a small live chart; a double click opens the big
   chart as a sub-widget; a **left click on the chart sends the boat there**, it sails, slows down and **anchors on arrival**.
   Right click on the chart (or the *Drop anchor* button) cancels the journey and brakes.
2. **Does fishing depend on moving?** No: fishing works while sailing and at anchor.
3. **Heading:** the boat turns slowly toward the destination from the start (14 deg/s, tunable).
4. **Look of the world:** reef first (sand, rocks, red and pink coral, kelp); other biomes later through more `SeabedSettings` resources.

## What was built

| Piece | File |
|---|---|
| Tileable height map + deterministic prop placement + CPU sampling (same texels as the GPU) | `scripts/world/seabed_map.gd`, `seabed_settings.gd`, `seabed_prop_kind.gd`, `resources/world/default_seabed.tres` |
| The scrolling floor and props (static grid lifted in the shader, MultiMesh per kind) | `scripts/world/seabed.gd`, `seabed_mesh_builder.gd`, `shaders/world/seabed.gdshader`, `seabed_prop.gdshader` |
| What the fish ask for (terrain height, obstacles, spots of interest), static or scrolling | `scripts/world/sea_environment.gd` (base of `Seabed` and `UnderwaterTestProps`) |
| The journey: speed, slow turns, destination, arrival (pure) and its node (saves position) | `scripts/game/boat_travel.gd`, `travel_system.gd` |
| Boat stays in the middle, heading = journey heading, wake = speed | `scripts/ocean/boat.gd` (route removed from `BoatSettings`, replaced by `max_speed`, `acceleration`, `brake_deceleration`, `turn_rate_degrees`, `arrival_radius`) |
| Live chart (small in the boat panel, big in its own popup) | `scripts/ui/sea_chart.gd`, `sea_chart_panel.gd`, `scenes/ui/sea_chart_panel.tscn`, `Interface/ChartPopup` |
| Tests | `tests/world/test_seabed` (headless, 40), `inspect_seabed`, `inspect_chart` (real window) |

Differences from the plan above: the world period is **32 units** with a 256 x 256 map (a 16 unit period would show repeats on
the chart), the noise is my own periodic value noise (Godot's `FastNoiseLite` has no 4D noise for a seamless torus), prop lookups use
a cell grid (about 1000 props), the chart is anchored to the cube **and** the boat panel together, and the old `UnderwaterRoot`
placeholders stay in the scene (hidden) because the older test suites and shader checks use them.

Fish are part of the world too: they are carried by the scenery; fish reaching the downstream wall shrink and leave, and come back at the upstream wall.

Not done (ideas for later): hull
roll in turns, fuel use, destinations that are not reachable (land), other biomes, saving explored areas on the chart, moving the
map generation to a thread (startup builds the map in about 0.9 s).
