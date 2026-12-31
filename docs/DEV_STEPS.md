# Ocean Cube development steps

This guide covers the underwater world, from generating terrain to attaching coral and testing fish movement. For the original design decisions, see the [procedural seabed plan](PLAN_PROCEDURAL_SEABED.md). For broader regression coverage, see the [test plan](TEST_PLAN.md).

## 1. Run the project

Use PowerShell from the repository root. These commands use the Godot 4.8 stable installation verified on this workstation. The [engine notes](ENGINE_VERSION.md) record the earlier custom build.

```powershell
Set-Location D:\Code\OceanCube
$godot = 'D:\Code\godot\bin\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path . --import
& $godot --path .
```

Select **Time of Day / Noon** for a daylight preview. Rotate the cube to a side view. Double-click the boat, then double-click its minimap to open the chart. The saved boat position may differ from the starting position.

| World X, Z | What to inspect |
|---|---|
| 0, 0 | Starting reef with an exposed peak to the northwest |
| -7, 9 | Coral colonies and grass on steep slopes |
| 8, 8 | Open water and the sky seen from below |

The inspection scene in step 6 visits these locations automatically. Click beyond a shallow reef to check automatic routing. The boat keeps the destination flag in safe water and both charts show turns along the dashed route. A click directly on rock moves the flag offshore.

[ReefNavigator](../scripts/game/reef_navigator.gd) caches a padded shallow-water mask for one map period. It checks the straight leg first. For obstructed trips it repeats the mask over the local search area, runs A* and removes redundant waypoints. [BoatTravel](../scripts/game/boat_travel.gd) slows for bends. [TravelSystem](../scripts/game/travel_system.gd) checks hull clearance during movement and replans from the saved destination after a restart. A blocked route with no safe path leaves the boat at anchor. The time estimate uses route length and omits extra turning time.

Run `res://tests/world/test_seabed.tscn` for direct travel, reef crossings at three frame rates, cancellation, saved trips and changing course near rock. Run `res://tests/world/inspect_chart.tscn` in a real window to capture `user://chart_detour.png` and `user://minimap_detour.png`.

## 2. Shape the seabed

Edit [default_seabed.tres](../resources/world/default_seabed.tres) in Godot. Restart the scene after saving. Keep the seed fixed when comparing changes.

- The map repeats every 32 ocean units by default. North is negative Z. The boat stays at the cube center while the scenery scrolls.
- The cube floor is at local Y = -2 and mean sea level is Y = 2. A root at Y = 0.8 sits 1.2 units below the surface.
- **Basin Depth** lowers broad areas below the floor. The default is 1.25. Set it to zero to remove the deep basins.
- **Pinnacles** contains one Vector4 per peak. Its components are world X, world Z, footprint radius and summit Y. The default map has 14 peaks, four above mean sea level. Summit height is capped at 2.85 for desktop clearance.

[SeabedMap](../scripts/world/seabed_map.gd) builds the height field, raises the peaks and then places scenery. Keep CPU height queries and the [terrain shader](../shaders/world/seabed.gdshader) on the same repeating texels. The chart and boat navigation depend on these heights.

## 3. Attach coral and plants to rock

Open a prop resource under **Props / Reef Growth** in the seabed settings. Floor placement runs first. The second pass adds colonies to submerged slopes and ledges. The table gives the current defaults.

| Model | Max patches per peak | Root Y range | Scale range | Slope alignment | Root spacing |
|---|---:|---:|---:|---:|---:|
| Ledge | 2 | -1.10 to 0.42 | 0.45 to 0.74 | 0.38 | 0.65 |
| Sea fan | 5 | -0.95 to 0.80 | 0.52 to 0.86 | 0.78 | 0.49 |
| Lagoon coral | 5 | -1.14 to 1.02 | 0.51 to 0.91 | 0.94 | 0.43 |
| Eelgrass | 4 | -1.08 to 0.85 | 0.42 to 0.76 | 0.32 | 0.33 |

To add more fans higher on the reef, raise the upper end of **Reef Band** first. Then increase **Patches Per Peak** by one and compare the same side view. The count is a maximum. Placement rejects roots outside the band or too close to another colony. Set the count to zero to keep only floor placement for that kind.

**Slope Alignment** blends upright growth at 0 with growth perpendicular to the rock at 1. **Follow Contour** turns broad fans along the cliff face. **Sink** embeds the root along the growth axis. **Sway** moves the tips while the base stays anchored.

When changing the algorithm, follow this order.

1. In `SeabedMap._grow_reef()`, sample around the peak and near existing colonies. Wrap coordinates before checking the root height and 3D spacing.
2. In `growth_axis()`, sample the slope on both axes. Store the orientation once with the root, scale and color variation.
3. In [Seabed._refresh()](../scripts/world/seabed.gd), offset the mesh center along its growth axis. Include tilt and sway in wall clearance. Keep the root fixed when the model shrinks near the wall.
4. Use that same center for solid obstacles and fish interest points. Grass remains permeable. Keep one MultiMesh per kind and avoid rebuilding geometry while sailing.

## 4. Update the models if needed

The four GLBs in [assets/models/reef](../assets/models/reef/) are ready to use. The following optional command regenerates and **overwrites all four** from the [Blender script](../art/reef/build_reef.py). Preserve any manual edits first.

```powershell
& 'D:\Blender\blender.exe' -b --factory-startup --python-exit-code 1 -P art/reef/build_reef.py
& $godot --headless --path . --import
```

Use one vertex-colored mesh surface per kind, baked transforms, a vertically centered pivot and vertex alpha of 1. The [prop shader](../shaders/world/seabed_prop.gdshader) uses instance alpha for the sway phase. Check the root from both sides of a steep cliff after changing a model.

## 5. Check fish and underwater lighting

[FishSimulation](../scripts/fish/fish_simulation.gd) handles steering and searches for reachable resting spots around colonies. Keep targets in open water within each species' swimming band. If an explorer cannot reach a colony, let it roam and retry. The scene has 34 catchable fish across nine species and three occasional visitor species.

For a bottom-up check, use open water at (8, 8). Press **F6** to adjust the Snell window depth and water refractive index. The [sky shader](../shaders/includes/snell_window.gdshaderinc) uses a virtual submerged viewpoint and procedural reflections. Solid rock can obscure the sky.

## 6. Verify the change

Close the running preview. Run the scenes sequentially because some share a test settings file.

```powershell
& $godot --headless --path . --import
& $godot --headless --path . res://tests/desktop/test_phase1.tscn
& $godot --headless --path . res://tests/ocean/test_phase2.tscn
& $godot --headless --path . res://tests/fish/test_phase5.tscn
& $godot --headless --path . res://tests/world/test_seabed.tscn
& $godot --headless --path . res://tests/game/test_fishing.tscn
```

Use a real window for rendering checks. Headless runs cannot verify shader output.

```powershell
& $godot --path . res://tests/world/inspect_seabed.tscn
& $godot --path . res://tests/fish/inspect_fish.tscn
& $godot --path . res://tests/ocean/inspect_water_optics.tscn
```

Inspect `user://seabed_views.png` for floating roots, buried fans, clipping at the walls and obstruction of open water. The inspection scene uses noon and resets the test journey. Check `user://fish_views.png` for fish rendering and `user://snell_window.png` for the sky.

## Last reef placement verification

The default seed produced 177 additional reef patches. All 385 headless checks passed across the five suites above. The fish and sailing simulations reported zero hard corrections over 120 seconds. The rendered reef inspection passed all 15 views. The wave suite emitted its existing warning about nine configured layers and a six-layer limit.

The chart window can overlap the boat panel on the tested display. Exported-build behavior and GPU performance after the placement change remain unverified.
