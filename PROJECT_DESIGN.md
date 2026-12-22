# Ocean Cube — Desktop Ocean Diorama

## Technical Design Document & Development Guide

| Property | Description |
|---|---|
| Project Name | Ocean Cube (Working Title) |
| Document Version | 1.0 |
| Project Status | Pre-production |
| Game Engine | Godot 4.x |
| Primary Platform | Windows 10 / 11 |
| Game Type | Interactive Desktop Companion |
| Art Direction | Stylized Premium 3D Diorama |
| Programming Language | GDScript |
| Shader Language | Godot Shading Language |
| Development Method | Modular, prototype-driven development |
| Distribution | Steam / Standalone Desktop Application |

---

# Table of Contents

1. Project Overview
2. Product Vision
3. Core Design Principles
4. Functional Requirements
5. Technology Stack
6. Engine Configuration
7. Project Architecture
8. Directory Structure
9. Coordinate System
10. Desktop Window System
11. Camera and Rotation System
12. Interaction System
13. Ocean Rendering Architecture
14. Procedural Water Surface
15. Water Volume Rendering
16. Water Boundary Rendering
17. Underwater Shading
18. Caustics Rendering
19. Boat and Buoyancy System
20. Marine Life Simulation
21. Underwater Environment
22. Lighting Architecture
23. Visual Effects
24. Art Production Guidelines
25. Performance Optimization
26. Data and Save System
27. User Interface
28. Audio System
29. Development Roadmap
30. Testing and Validation
31. Technical Risks
32. Future Expansion
33. Development Conventions
34. AI-Assisted Development Guidelines
35. Reference Documentation

---

# 1. Project Overview

Ocean Cube is an interactive 3D desktop companion application featuring
a miniature, self-contained ocean ecosystem.

The application renders a cube-shaped volume of stylized ocean water
directly on the operating system desktop without a conventional
application background.

The ocean contains animated waves, a floating boat, fish, coral,
underwater terrain, bubbles, vegetation, and atmospheric lighting.

The player can freely rotate the entire ocean as a solid diorama,
inspect its contents, customize its appearance, and leave it running
while performing other activities.

The application should feel like a magical living object placed on
the user's desktop rather than a conventional video game window.

## 1.1 Core Experience

- Observe a miniature living ocean.
- Rotate the ocean freely in three dimensions.
- Observe both surface and underwater environments.
- Interact with marine creatures.
- Customize the underwater ecosystem.
- Enjoy relaxing procedural animation.
- Keep the application running alongside other applications.

## 1.2 Concept Diagram

                     Small Boat
                         ⛵
                __________________
               / ~~~  ~~~  ~~~   /|
              /_________________/ |
              |                 | |
              |    Fish         | |
              |          Fish   | |
              |                 | |
              | Coral    Rocks  | /
              |_________________|/

                    Rotate 360°

## 1.3 Target Audience

- Casual game players.
- Aquarium enthusiasts.
- Desktop customization users.
- Cozy game players.
- Users interested in relaxing ambient experiences.
- Artists and creative professionals.
- Idle and collection game players.

---

# 2. Product Vision

## 2.1 Product Identity

Ocean Cube is a combination of:

- Virtual aquarium.
- Desktop companion.
- Interactive diorama.
- Miniature ecosystem.
- Relaxing ambient experience.
- Collectible miniature world.

## 2.2 Visual Direction

The visual direction should resemble a high-quality stylized animated
feature production rather than a photorealistic ocean simulation.

Key characteristics:

- Rich and controlled color palettes.
- Clear silhouettes.
- Soft stylized lighting.
- Smooth rolling ocean waves.
- Exaggerated but believable animation.
- Crystal-clear shallow water.
- Rich blue underwater depth.
- Handcrafted miniature assets.
- Subtle atmospheric effects.
- Magical, clean water boundaries.

## 2.3 Product Success Criteria

The product is successful when:

1. The ocean is visually attractive even when displayed at a small size.
2. The application can run alongside productivity applications.
3. The player can immediately understand how to interact with the ocean.
4. The ocean remains visually convincing from multiple viewing angles.
5. The ecosystem feels alive without continuous player input.
6. Performance and power consumption remain reasonable.
7. The application does not interfere with normal desktop interaction.

---

# 3. Core Design Principles

## 3.1 Simulate Appearance Before Physics

The project prioritizes visually convincing results over physical
accuracy.

Use:

- Procedural wave displacement.
- Mathematical buoyancy.
- Stylized depth absorption.
- Animated caustic textures.
- Procedural fish animation.
- Artist-controlled lighting.

Avoid unless explicitly required:

- Full fluid simulation.
- Computational fluid dynamics.
- Expensive volumetric path tracing.
- Large-scale ocean simulation.
- Unnecessary rigid-body simulation.

## 3.2 Everything Exists Inside the Diorama

All ocean simulation systems must operate in the ocean's local
coordinate space.

This includes:

- Waves.
- Fish movement.
- Boat buoyancy.
- Vegetation.
- Bubbles.
- Caustics.
- Underwater depth.
- Internal lighting direction.

The entire diorama rotates as a single object.

## 3.3 Desktop Friendliness

Low resource consumption is a core product requirement.

The application should:

- Avoid unnecessary rendering.
- Avoid unnecessary GPU readbacks.
- Avoid excessive transparent overdraw.
- Limit background frame rate.
- Support low-power operation.
- Pause or reduce rendering when hidden.
- Keep the desktop usable.

## 3.4 Art Direction Over Realism

All rendering techniques should support a consistent visual identity.

A cheap, art-directed rendering technique is preferred over an
expensive realistic technique when both achieve the desired result.

## 3.5 Modular Development

Every major system should be independently replaceable.

Examples:

- Wave generation.
- Fish behavior.
- Boat animation.
- Water shading.
- Environment generation.
- Desktop window management.
- Performance management.

Avoid building a single controller responsible for every system.

---

# 4. Functional Requirements

## 4.1 Minimum Viable Product

| ID | Feature | Priority |
|---|---|---|
| MVP-001 | Transparent desktop window | Critical |
| MVP-002 | Borderless application | Critical |
| MVP-003 | Always-on-top toggle | Critical |
| MVP-004 | Ocean cube rendering | Critical |
| MVP-005 | Free 3D rotation | Critical |
| MVP-006 | Window repositioning | Critical |
| MVP-007 | Animated water surface | Critical |
| MVP-008 | Visible underwater environment | Critical |
| MVP-009 | Water depth shading | Critical |
| MVP-010 | Floating boat | Critical |
| MVP-011 | Swimming fish | Critical |
| MVP-012 | Underwater terrain | Critical |
| MVP-013 | Mouse passthrough | Critical |
| MVP-014 | Adaptive frame rate | High |
| MVP-015 | Window resizing | High |
| MVP-016 | Reset rotation | High |
| MVP-017 | Save window configuration | High |
| MVP-018 | Basic interaction menu | High |
| MVP-019 | Audio volume control | Medium |
| MVP-020 | Performance settings | High |

## 4.2 Post-MVP Features

- Multiple fish species.
- Fish collection.
- Feeding interactions.
- Additional boat models.
- Weather system.
- Dynamic day and night cycle.
- Seasonal events.
- Multiple ocean biomes.
- Coral growth.
- Procedural decoration.
- Screenshot mode.
- System tray integration.
- Startup with operating system.
- Steam integration.
- Multiple independent ocean cubes.

## 4.3 Out of Scope for Initial Release

- Multiplayer.
- Large open-world ocean.
- Fully simulated water particles.
- Complex ship navigation.
- Destructible environments.
- Physically accurate ecosystem simulation.
- Desktop image refraction.
- Online account infrastructure.

---

# 5. Technology Stack

## 5.1 Core Development Tools

| Technology | Purpose |
|---|---|
| Godot 4.x Stable | Game engine |
| GDScript | Gameplay and application logic |
| Godot Shader Language | Custom rendering |
| C++ GDExtension | Optional native platform integration |
| Blender | 3D modeling and rigging |
| Substance 3D Painter | Texture authoring |
| Substance 3D Designer | Procedural texture production |
| Krita / Photoshop | 2D texture editing |
| Git | Version control |
| Git LFS | Large binary asset management |
| RenderDoc | GPU frame inspection where supported |
| Godot Profiler | CPU and rendering profiling |

## 5.2 Engine Version Policy

Select a stable Godot 4 release at project initialization.

Record the exact version in:

    docs/ENGINE_VERSION.md

All developers and automated exports should use the same engine version.

Do not upgrade the engine during production without:

- Creating a dedicated upgrade branch.
- Testing shader compatibility.
- Testing desktop transparency.
- Testing mouse passthrough.
- Comparing performance.
- Validating exported builds.

## 5.3 Rendering Method

Primary prototype renderer:

    Forward+

Secondary renderer candidate:

    Mobile

Optional fallback:

    Compatibility

The final renderer should be selected through profiling rather than
assumption.

The Mobile renderer should be evaluated because the project has a
small rendering area and limited lighting requirements.

Do not require advanced renderer-specific features until the renderer
decision is validated.

## 5.4 Programming Strategy

Use GDScript for:

- Gameplay.
- Scene management.
- UI.
- Animation controllers.
- Fish behavior.
- Save systems.
- Window management.

Use shaders for:

- Waves.
- Water shading.
- Caustics.
- Fish deformation.
- Vegetation movement.
- Water absorption.
- Stylized lighting.

Use native extensions only when:

- Operating system functionality is unavailable through Godot.
- Profiling identifies a CPU bottleneck.
- A required integration cannot be implemented reliably in GDScript.

---

# 6. Engine Configuration

## 6.1 Initial Project Settings

Configure the following settings in Godot.

| Setting | Recommended initial value |
|---|---|
| Window width | 600 |
| Window height | 600 |
| Borderless | Enabled |
| Window transparency | Enabled |
| Per-pixel transparency allowed | Enabled |
| Transparent viewport background | Enabled |
| Always on top | Enabled |
| Initial maximum FPS | 30 |
| MSAA 3D | 2x or disabled during prototype |
| Screen-space reflections | Disabled |
| Volumetric fog | Disabled |
| Real-time global illumination | Disabled |
| Occlusion culling | Disabled initially |

Relevant Godot project setting paths include:

    display/window/size/viewport_width
    display/window/size/viewport_height
    display/window/size/borderless
    display/window/size/transparent
    display/window/per_pixel_transparency/allowed
    rendering/environment/defaults/default_clear_color

Verify exact setting availability against the selected Godot release.

Enable transparent background on the root viewport independently of
the operating system window transparency setting.

## 6.2 Development Resolution

Recommended development window:

    800 × 800

Recommended default application window:

    500 × 500 or 600 × 600

Recommended minimum supported display size:

    250 × 250

The application window should contain only the ocean and a small
interaction margin.

Do not create a fullscreen transparent window unless an explicit feature
requires it.

## 6.3 Development Debug Options

During development, allow toggling:

- Transparent background.
- Solid gray background.
- Checkerboard background.
- Wireframe display.
- Ocean bounding box.
- Fish simulation bounds.
- Wave displacement visualization.
- Depth visualization.
- Shader debug output.
- Performance statistics.
- Mouse interaction polygon.

---

# 7. Project Architecture

## 7.1 High-Level Architecture

    Application
    │
    ├── Desktop Integration
    │   ├── Window Management
    │   ├── Mouse Passthrough
    │   ├── Window Position
    │   └── Platform Integration
    │
    ├── Simulation
    │   ├── Wave Simulation
    │   ├── Boat Simulation
    │   ├── Fish Simulation
    │   └── Environment Animation
    │
    ├── Rendering
    │   ├── Water Surface
    │   ├── Water Volume
    │   ├── Underwater Shading
    │   ├── Lighting
    │   └── Visual Effects
    │
    ├── Interaction
    │   ├── Rotation
    │   ├── Selection
    │   ├── Zoom
    │   └── Context Menu
    │
    └── Application Services
        ├── Save System
        ├── Performance Manager
        ├── Settings
        └── Audio Manager

## 7.2 Main Scene Hierarchy

    Main (Node)
    │
    ├── DesktopWindowController (Node)
    ├── InteractionController (Node)
    ├── PerformanceController (Node)
    │
    ├── World (Node3D)
    │   │
    │   ├── DioramaPivot (Node3D)
    │   │   │
    │   │   ├── OceanRoot (Node3D)
    │   │   │   ├── WaterSurface (MeshInstance3D)
    │   │   │   ├── WaterWalls (MeshInstance3D)
    │   │   │   ├── WaterBoundary (MeshInstance3D)
    │   │   │   ├── WaveController (Node)
    │   │   │   └── FoamRoot (Node3D)
    │   │   │
    │   │   ├── BoatRoot (Node3D)
    │   │   │   ├── BoatModel
    │   │   │   ├── BoatController
    │   │   │   └── WakeEffects
    │   │   │
    │   │   ├── MarineLifeRoot (Node3D)
    │   │   │   ├── FishManager
    │   │   │   ├── FishInstances
    │   │   │   └── SpecialCreatures
    │   │   │
    │   │   ├── EnvironmentRoot (Node3D)
    │   │   │   ├── Terrain
    │   │   │   ├── Rocks
    │   │   │   ├── Coral
    │   │   │   └── Vegetation
    │   │   │
    │   │   ├── EffectsRoot (Node3D)
    │   │   │   ├── Bubbles
    │   │   │   ├── Plankton
    │   │   │   ├── Caustics
    │   │   │   └── LightShafts
    │   │   │
    │   │   └── InternalLighting (Node3D)
    │   │
    │   ├── ExternalLighting (Node3D)
    │   ├── Camera3D
    │   └── WorldEnvironment
    │
    └── Interface (CanvasLayer)
        ├── ContextMenu
        ├── SettingsPanel
        ├── InteractionHints
        └── DebugOverlay

## 7.3 Application Services

Recommended autoloads:

| Autoload | Responsibility |
|---|---|
| SettingsManager | Persistent application preferences |
| EventBus | Cross-system events when direct references are unsuitable |
| SaveManager | Save and load project data |
| AudioManager | Audio buses and ambient sound |

Avoid excessive global state.

Simulation controllers should remain scene-local whenever possible.

## 7.4 System Dependencies

    SettingsManager
          │
          ├── DesktopWindowController
          ├── PerformanceController
          └── AudioManager

    WaveController
          │
          ├── WaterSurface
          ├── WaterWalls
          ├── BoatController
          └── WakeEffects

    OceanConfiguration
          │
          ├── FishManager
          ├── EnvironmentRoot
          ├── UnderwaterShaders
          └── OceanRoot

    InteractionController
          │
          ├── DioramaPivot
          ├── DesktopWindowController
          └── ContextMenu

---

# 8. Directory Structure

Recommended Godot project structure:

    ocean-cube/
    │
    ├── project.godot
    ├── README.md
    ├── PROJECT_DESIGN.md
    ├── AGENTS.md
    ├── .gitignore
    ├── .gitattributes
    │
    ├── addons/
    │
    ├── assets/
    │   ├── models/
    │   │   ├── boats/
    │   │   ├── fish/
    │   │   ├── coral/
    │   │   ├── rocks/
    │   │   ├── vegetation/
    │   │   └── terrain/
    │   │
    │   ├── textures/
    │   │   ├── water/
    │   │   ├── normals/
    │   │   ├── noise/
    │   │   ├── caustics/
    │   │   ├── foam/
    │   │   └── environment/
    │   │
    │   ├── materials/
    │   │   ├── ocean/
    │   │   ├── fish/
    │   │   └── environment/
    │   │
    │   ├── audio/
    │   │   ├── ambient/
    │   │   ├── music/
    │   │   └── sfx/
    │   │
    │   └── ui/
    │
    ├── scenes/
    │   ├── main/
    │   ├── ocean/
    │   ├── boat/
    │   ├── fish/
    │   ├── environment/
    │   ├── effects/
    │   ├── interaction/
    │   ├── lighting/
    │   └── ui/
    │
    ├── scripts/
    │   ├── core/
    │   ├── desktop/
    │   ├── ocean/
    │   ├── boat/
    │   ├── fish/
    │   ├── interaction/
    │   ├── performance/
    │   ├── save/
    │   ├── audio/
    │   └── utilities/
    │
    ├── shaders/
    │   ├── includes/
    │   │   ├── waves.gdshaderinc
    │   │   ├── underwater.gdshaderinc
    │   │   ├── caustics.gdshaderinc
    │   │   ├── noise.gdshaderinc
    │   │   ├── ocean_space.gdshaderinc
    │   │   └── stylized_lighting.gdshaderinc
    │   │
    │   ├── water/
    │   │   ├── water_surface.gdshader
    │   │   ├── water_wall.gdshader
    │   │   ├── water_volume.gdshader
    │   │   └── foam.gdshader
    │   │
    │   ├── underwater/
    │   │   ├── fish.gdshader
    │   │   ├── coral.gdshader
    │   │   ├── terrain.gdshader
    │   │   └── vegetation.gdshader
    │   │
    │   └── effects/
    │       ├── bubble.gdshader
    │       ├── light_shaft.gdshader
    │       └── plankton.gdshader
    │
    ├── resources/
    │   ├── ocean/
    │   ├── waves/
    │   ├── fish/
    │   ├── boats/
    │   ├── biomes/
    │   └── quality/
    │
    ├── tests/
    │   ├── desktop/
    │   ├── ocean/
    │   ├── shaders/
    │   ├── simulation/
    │   └── performance/
    │
    └── docs/
        ├── ENGINE_VERSION.md
        ├── ARCHITECTURE.md
        ├── WATER_RENDERING.md
        ├── ART_DIRECTION.md
        ├── PERFORMANCE.md
        ├── ROADMAP.md
        └── TEST_PLAN.md

Keep original large DCC source files outside the imported Godot
resource tree or place them in a directory excluded from import.

---

# 9. Coordinate System

## 9.1 Ocean Local Space

The project uses Godot's Y-up coordinate system.

    +Y = Ocean surface direction
    -Y = Ocean floor direction
    +X = Right
    -X = Left
    -Z = Forward

Recommended initial ocean dimensions:

| Property | Value |
|---|---:|
| Width | 4.0 units |
| Height | 4.0 units |
| Depth | 4.0 units |
| Surface reference height | 2.0 |
| Ocean floor | -2.0 |
| Horizontal minimum | -2.0 |
| Horizontal maximum | 2.0 |
| Interior safety margin | 0.15 |

The diorama pivot is located at:

    Vector3(0.0, 0.0, 0.0)

## 9.2 Coordinate Space Rule

All simulation data must be stored in ocean-local space unless there
is an explicit reason to use another coordinate system.

Correct:

    fish.position += local_velocity * delta

Incorrect for local simulation:

    fish.global_position += world_velocity * delta

The entire diorama should rotate without changing its internal
simulation.

## 9.3 Shader Coordinate Conversion

Object-local shader coordinates are not automatically ocean-local
coordinates.

A fish's model space differs from the ocean's local space.

For a standard spatial shader:

    vec3 world_position =
        (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

    vec3 ocean_position =
        (world_to_ocean * vec4(world_position, 1.0)).xyz;

The world_to_ocean uniform must contain the inverse global transform
of OceanRoot.

Pass this matrix using:

- Global shader parameters for a single shared ocean.
- Material uniforms for independent ocean instances.
- Per-instance shader parameters where supported.

Update the transform whenever the ocean rotates or moves.

## 9.4 Gravity

Internal gravity is conceptual and follows local negative Y.

Do not rely on global physics gravity for purely procedural effects.

Examples:

- Bubbles rise along local positive Y.
- Fish remain inside local volume bounds.
- Boat buoyancy follows local surface height.
- Underwater particles drift using local vectors.

---

# 10. Desktop Window System

## 10.1 Responsibilities

DesktopWindowController manages:

- Window transparency.
- Borderless mode.
- Always-on-top state.
- Window movement.
- Initial positioning.
- Window size.
- Multi-monitor handling.
- Mouse passthrough.
- Saved window configuration.
- Visibility.

## 10.2 Basic Window Initialization

Example GDScript:

```gdscript
extends Node

const DEFAULT_SIZE := Vector2i(600, 600)
const DEFAULT_MARGIN := Vector2i(32, 32)

func _ready() -> void:
    var window := get_window()

    window.borderless = true
    window.transparent = true
    window.always_on_top = true

    window.transparent_bg = true
    window.size = DEFAULT_SIZE

    Engine.max_fps = 30

    move_to_bottom_right()


func move_to_bottom_right() -> void:
    var window := get_window()

    var screen := DisplayServer.window_get_current_screen()

    var area := DisplayServer.screen_get_usable_rect(screen)

    window.position = (
        area.position
        + area.size
        - window.size
        - DEFAULT_MARGIN
    )
```

Per-pixel transparency must also be enabled in Project Settings.

Test this in a separate game window and exported application, not
only inside the embedded Godot editor viewport.

## 10.3 Window Movement

Recommended interaction:

    Middle Mouse Button + Drag

Use the native window movement API where supported:

```gdscript
func begin_window_drag() -> void:
    get_window().start_drag()
```

Alternative:

- Store the initial pointer position.
- Store the initial window position.
- Apply the pointer movement delta.
- Clamp the final position against available monitor areas.

Do not assume the primary monitor is the only monitor.

## 10.4 Mouse Passthrough

Transparent regions must not block interaction with the desktop.

Use:

    DisplayServer.window_set_mouse_passthrough()

The API accepts a polygon describing the window's active region.

Recommended implementation:

1. Obtain the eight corners of the ocean bounding box.
2. Include additional points for waves and the boat.
3. Transform each point into world space.
4. Project the points to screen coordinates.
5. Calculate the two-dimensional convex hull.
6. Add an interaction margin.
7. Apply the resulting polygon.
8. Update when the rotation, zoom, layout or window size changes.

Relevant Godot APIs:

    Camera3D.unproject_position()
    Geometry2D.convex_hull()
    DisplayServer.window_set_mouse_passthrough()

Do not read the rendered image back from the GPU every frame.

### Platform Restrictions

Mouse passthrough behavior is platform-dependent.

On Windows, parts of the window outside the passthrough polygon may
also be excluded from drawing.

The interaction polygon must therefore include every visible element,
including:

- Boat.
- Wave peaks.
- Particles.
- Menus.
- Tooltips.
- Outer highlight effects.

Use a conservative polygon initially.

## 10.5 Click-Through Interaction Modes

| Mode | Behavior |
|---|---|
| Interactive | Ocean accepts pointer interaction |
| Locked | Ocean does not rotate or move |
| Full passthrough | Mouse input goes to underlying applications |
| Menu | Menu regions accept interaction |

A fully click-through window must provide a recovery mechanism, such
as a system tray menu or a supported global shortcut.

## 10.6 Window Persistence

Save:

- Position.
- Window dimensions.
- Always-on-top state.
- Display identifier where practical.
- Interaction mode.
- Zoom level.
- Rotation.

When restoring, verify that the saved position is still inside a
connected monitor's usable area.

---

# 11. Camera and Rotation System

## 11.1 Camera Type

Default:

    Orthographic Camera3D

Alternative:

    Perspective Camera3D with a narrow field of view

Recommended values:

| Property | Starting value |
|---|---:|
| Projection | Orthographic |
| Camera distance | 10.0 |
| Orthographic size | 7.5 |
| Near clipping plane | 0.05 |
| Far clipping plane | 50.0 |
| Perspective FOV alternative | 25–35 degrees |

Orthographic framing should accommodate the cube's projected diagonal,
maximum wave displacement, boat and additional effects.

## 11.2 Rotation Method

Rotate DioramaPivot, not the internal simulation.

Use quaternion-based rotation.

Requirements:

- Free horizontal rotation.
- Free vertical rotation.
- Smooth inertia.
- No gimbal lock.
- Optional snap to standard viewpoints.
- Smooth return to default orientation.

## 11.3 Prototype Rotation Controller

```gdscript
extends Node3D

@export var sensitivity := 0.006
@export var damping := 6.0

var dragging := false
var pending_motion := Vector2.ZERO
var angular_velocity := Vector2.ZERO

var default_rotation := Quaternion.IDENTITY


func _ready() -> void:
    default_rotation = quaternion


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed

            if dragging:
                angular_velocity = Vector2.ZERO
                pending_motion = Vector2.ZERO

    if event is InputEventMouseMotion and dragging:
        pending_motion += event.relative * sensitivity


func _process(delta: float) -> void:
    if delta <= 0.0:
        return

    var motion := Vector2.ZERO

    if dragging:
        motion = pending_motion
        angular_velocity = motion / delta
        pending_motion = Vector2.ZERO
    else:
        motion = angular_velocity * delta
        angular_velocity *= exp(-damping * delta)

    if motion.length_squared() < 0.0000001:
        return

    var yaw := Quaternion(Vector3.UP, -motion.x)
    var pitch := Quaternion(Vector3.RIGHT, -motion.y)

    quaternion = (yaw * pitch * quaternion).normalized()


func reset_rotation() -> void:
    dragging = false
    pending_motion = Vector2.ZERO
    angular_velocity = Vector2.ZERO
    quaternion = default_rotation
```

This is a prototype controller.

The production controller should use virtual trackball rotation and
support smooth quaternion interpolation when resetting.

## 11.4 Zoom

For an orthographic camera:

    Decrease Camera3D.size to zoom in.
    Increase Camera3D.size to zoom out.

Prefer adjusting camera projection over scaling the ocean object.

Scaling the ocean object can introduce inconsistencies in:

- Water absorption distance.
- Wave size.
- Particle motion.
- Shader calculations.
- Simulation bounds.

## 11.5 Window Resizing vs Camera Zoom

Window resizing and camera zoom are separate operations.

Window resizing:

- Changes desktop footprint.
- Changes render resolution.
- Changes interaction polygon.

Camera zoom:

- Changes the level of visual inspection.
- Does not change application window size.

---

# 12. Interaction System

## 12.1 Default Controls

| Action | Input |
|---|---|
| Rotate ocean | Left mouse drag |
| Select object | Left mouse click |
| Move desktop window | Middle mouse drag |
| Resize application | Mouse wheel |
| Inspect zoom | Ctrl + mouse wheel |
| Reset rotation | Double click |
| Open context menu | Right mouse click |
| Close current menu | Escape |
| Debug information | F3 during development |

## 12.2 Interaction States

    IDLE
      ├── ROTATING
      ├── MOVING_WINDOW
      ├── SELECTING
      ├── INSPECTING
      ├── MENU_OPEN
      └── LOCKED

Only one conflicting interaction should own pointer input at a time.

## 12.3 Click vs Drag

Use a movement threshold.

Initial threshold:

    5 screen pixels

If movement remains below the threshold:

    Treat the action as a click.

If movement exceeds the threshold:

    Treat the action as a drag.

## 12.4 Object Selection

Use camera ray projection:

    Camera3D.project_ray_origin()
    Camera3D.project_ray_normal()

Perform a physics ray query against simplified selection colliders.

Do not use detailed visual meshes as fish collision meshes.

Recommended collision layers:

| Layer | Purpose |
|---|---|
| 1 | Default |
| 2 | Fish selection |
| 3 | Boat interaction |
| 4 | Environment interaction |
| 5 | Special interactive objects |

Exclude the water boundary from object-selection queries unless the
interaction specifically requires selecting the water.

---

# 13. Ocean Rendering Architecture

## 13.1 Rendering Challenge

Traditional ocean systems generally assume:

- An effectively infinite ocean.
- No visible vertical water boundaries.
- A camera above or below the surface.
- Underwater effects applied to the whole screen.

Ocean Cube requires:

- A finite volume.
- Visible side boundaries.
- Simultaneous surface and underwater visibility.
- Arbitrary rotation.
- Transparent operating system window.
- Consistent readability at small resolutions.

A specialized rendering solution is required.

## 13.2 Rendering Strategy

Separate the appearance of the ocean into:

1. Water surface.
2. Water boundary.
3. Underwater objects.
4. Underwater absorption.
5. Underwater background.
6. Caustics.
7. Atmospheric effects.
8. Surface highlights.
9. Foam.

These are logical rendering components and do not necessarily require
independent render passes.

## 13.3 Desktop Alpha Strategy

The ocean must appear internally transparent while maintaining a
mostly opaque final silhouette.

    Desktop background: Alpha 0
    Ocean interior: Alpha 1
    Anti-aliased silhouette: Partial alpha

The application does not need to display the operating system desktop
through the water.

Do not confuse:

- Water material transparency.
- Operating system window transparency.

## 13.4 Recommended MVP Rendering Method

Use:

- Opaque stylized underwater object materials.
- Water absorption calculated inside underwater shaders.
- An inward-facing opaque background shell visible behind objects.
- A separately shaded water surface.
- Thin stylized boundary highlights.
- Transparent effects only where necessary.

The inward-facing shell should render the far side of the water
volume but not block objects near the visible boundary.

A standard implementation can use a closed mesh with front-face
culling, suitable inward-facing colors and opaque depth writing.

The shell should be aligned to the ocean boundary.

Validate the shell from:

- Top.
- Bottom.
- Sides.
- Corners.
- Extreme rotation angles.

## 13.5 Advanced Rendering Method

If the MVP solution does not provide sufficient visual quality,
evaluate:

- Depth-based water compositing.
- Ray-box intersection.
- Dedicated SubViewport rendering.
- Custom compositor effects.
- Separate water entry and exit depth.
- Screen-space distortion.

Do not introduce advanced rendering passes before identifying a
specific visual limitation.

## 13.6 Transparency Limitations

Godot's standard screen-reading spatial shaders capture the opaque
scene before transparent objects are rendered.

Consequences:

- Transparent fish may not appear in screen refraction.
- Transparent particles may not be included in scene color.
- Multiple overlapping transparent materials may sort incorrectly.
- Screen color may not include other transparent water surfaces.

Prefer opaque materials for:

- Fish.
- Coral.
- Rocks.
- Terrain.
- Boat geometry.

Use alpha scissor or opaque geometry for vegetation when appropriate.

---

# 14. Procedural Water Surface

## 14.1 Surface Geometry

Use a subdivided grid mesh.

Initial development parameters:

| Parameter | Value |
|---|---:|
| Width | 4.0 |
| Depth | 4.0 |
| Grid cells X | 96 |
| Grid cells Z | 96 |
| Wave layers | 3 |
| Maximum typical wave amplitude | 0.15 |
| Surface reference height | 2.0 |

A 96 × 96 cell grid contains:

    97 × 97 vertices
    18,432 triangles

Reduce subdivisions for lower quality settings.

## 14.2 Wave Model

Initial wave implementation:

    H(x,z,t) = Σ Aᵢ sin(kᵢ(Dᵢ · P) + ωᵢt + φᵢ)

Where:

    H = Surface displacement
    A = Amplitude
    D = Normalized wave direction
    P = Horizontal position
    k = Wave number
    ω = Angular speed
    t = Simulation time
    φ = Phase offset

Wave number:

    k = 2π / wavelength

## 14.3 Shared Wave Shader Include

File:

    shaders/includes/waves.gdshaderinc

```glsl
float wave_component(
    vec2 position_xz,
    vec2 direction,
    float amplitude,
    float wavelength,
    float angular_speed,
    float phase_offset,
    float simulation_time
) {
    float k = 6.28318530718 / wavelength;

    float phase =
        dot(position_xz, normalize(direction)) * k
        + angular_speed * simulation_time
        + phase_offset;

    return sin(phase) * amplitude;
}

float ocean_wave_height(
    vec2 position_xz,
    float simulation_time
) {
    float height = 0.0;

    height += wave_component(
        position_xz,
        vec2(1.0, 0.3),
        0.070,
        2.8,
        1.0,
        0.0,
        simulation_time
    );

    height += wave_component(
        position_xz,
        vec2(-0.4, 1.0),
        0.040,
        1.6,
        1.5,
        1.2,
        simulation_time
    );

    height += wave_component(
        position_xz,
        vec2(0.7, -0.8),
        0.020,
        0.9,
        1.9,
        2.1,
        simulation_time
    );

    return height;
}
```

## 14.4 Surface Shader Prototype

File:

    shaders/water/water_surface.gdshader

The surface mesh must use ocean-local horizontal coordinates.

```glsl
shader_type spatial;

#include "res://shaders/includes/waves.gdshaderinc"

uniform float simulation_time = 0.0;

uniform vec3 water_color : source_color =
    vec3(0.10, 0.70, 0.76);

uniform float normal_step = 0.015;

void vertex() {
    vec2 p = VERTEX.xz;

    float h = ocean_wave_height(
        p,
        simulation_time
    );

    VERTEX.y += h;

    float hx = ocean_wave_height(
        p + vec2(normal_step, 0.0),
        simulation_time
    );

    float hz = ocean_wave_height(
        p + vec2(0.0, normal_step),
        simulation_time
    );

    NORMAL = normalize(vec3(
        -(hx - h) / normal_step,
        1.0,
        -(hz - h) / normal_step
    ));
}

void fragment() {
    ALBEDO = water_color;
    ROUGHNESS = 0.22;
    SPECULAR = 0.65;
}
```

This shader is a surface animation prototype only.

It intentionally excludes final transparency, foam, refraction,
depth shading and artistic reflection.

## 14.5 Normal Optimization

Finite difference normals require multiple wave evaluations per vertex.

For higher performance, calculate analytical derivatives of the
wave function.

For a single wave:

    ∂H/∂x = A k Dx cos(phase)

    ∂H/∂z = A k Dz cos(phase)

Surface normal:

    N = normalize(-∂H/∂x, 1, -∂H/∂z)

## 14.6 Surface Detail Layers

Add the following in order:

1. Primary wave displacement.
2. Correct displaced normals.
3. Secondary surface color variation.
4. Scrolling normal maps.
5. Stylized Fresnel highlights.
6. Environment reflection.
7. Foam.
8. Boat interaction.
9. Optional refraction.

## 14.7 Wave Model Restrictions

Start with vertical displacement only.

Full Gerstner waves introduce horizontal vertex displacement, which
can complicate:

- Water boundary alignment.
- Boat height sampling.
- Side wall geometry.
- Ocean volume intersection.

If Gerstner waves are introduced, attenuate horizontal displacement
near the cube boundaries or update all connected geometry consistently.

---

# 15. Water Volume Rendering

## 15.1 Visual Objective

Water should appear:

- Clear near the visible boundary.
- Increasingly blue with optical distance.
- Darker with vertical depth.
- Softly illuminated near the surface.
- Richly colored near the seabed.

## 15.2 Light Absorption

Use the Beer-Lambert approximation:

    T = exp(-σd)

Where:

    T = Light transmission
    σ = Absorption coefficient
    d = Distance travelled through water

Final simplified color:

    C = C_object × T + C_water × (1 - T)

Use independent RGB absorption coefficients.

Example:

    Red absorption:   0.75
    Green absorption: 0.28
    Blue absorption:  0.16

These values are artistic starting parameters for the selected
four-unit ocean scale.

## 15.3 Vertical Depth

Flat surface approximation:

    depth = clamp(
        (surface_y - position_y) / ocean_height,
        0,
        1
    )

Advanced surface approximation:

    surface_y = base_height + wave_height(xz, time)

## 15.4 Optical Distance

Optical distance is the distance travelled through the water by the
camera ray before reaching a visible object.

It is not the distance between camera and object.

    Camera
       |
       | Air
       |
    Water boundary
       |
       | Water optical distance
       |
    Underwater object

## 15.5 Ray-Box Intersection

For the initial cube, use an axis-aligned bounding box in ocean space.

Transform the camera ray into ocean-local space before intersection.

Ray definition:

    P(t) = O + tD

Box bounds:

    Bmin = (-2, -2, -2)
    Bmax = ( 2,  2,  2)

For each axis:

    t0 = (Bmin - O) / D
    t1 = (Bmax - O) / D

Then:

    t_near = max(min(t0, t1))
    t_far  = min(max(t0, t1))

An intersection exists when:

    t_far >= max(t_near, 0)

For a visible underwater object:

    water_distance =
        max(0, min(t_object, t_far) - max(t_near, 0))

Handle components of D that are close to zero.

For orthographic cameras, every pixel has its own ray origin and
the rays share a direction.

For perspective cameras, the camera position is shared and the ray
direction changes per pixel.

## 15.6 Efficient Object Shader Alternative

For an underwater fragment already known to be inside the volume:

1. Start a ray at the fragment position.
2. Point the ray toward the camera.
3. Transform the direction into ocean-local space.
4. Calculate the first positive intersection with the ocean boundary.
5. Use the resulting distance as optical thickness.

For an orthographic camera, use its parallel view direction rather
than subtracting the fragment position from the camera position.

## 15.7 Animated Surface Approximation

Ray-box intersection assumes a flat upper boundary.

Initial implementation:

- Use the reference water surface height.
- Clamp negative distances.
- Keep wave amplitudes small.

Advanced implementation:

- Refine the ray intersection against the procedural wave function.
- Refine only near the upper surface.
- Use a limited number of iterations.
- Profile the additional fragment cost.

Full volumetric ray marching is not required for the MVP.

---

# 16. Water Boundary Rendering

## 16.1 Boundary Components

The ocean contains:

- One animated top surface.
- Four vertical side boundaries.
- One bottom boundary or seabed.
- Optional edge highlights.

## 16.2 Surface and Wall Continuity

The upper wall vertices must use the same displacement function as
the top surface.

Incorrect:

    ~~~~~~~~~~~~~
    -------------
    |           |
    |   Water   |
    |___________|

Correct:

    ~~~~~~~~~~~~~
    |           |
    |   Water   |
    |___________|

Store a displacement weight for side wall vertices:

    Top edge: Weight = 1
    Bottom edge: Weight = 0

Shader calculation:

```glsl
VERTEX.y += wave_height * COLOR.r;
```

The top surface and wall meshes must share:

- Horizontal coordinates.
- Wave parameters.
- Simulation time.
- Edge subdivision count.
- Boundary placement.

## 16.3 Geometry Generation

Recommended tools:

    ArrayMesh
    SurfaceTool
    PackedVector3Array
    PackedVector2Array
    PackedColorArray
    PackedInt32Array

Generate mesh topology once during initialization.

Do not regenerate the complete water mesh on the CPU every frame.

Wave animation should be performed through vertex shaders.

## 16.4 Seam Prevention

- Use identical vertex coordinates along shared edges.
- Use matching edge tessellation.
- Use one shared wave include.
- Avoid independent time sources.
- Verify normals and winding.
- Expand shader-displaced mesh culling bounds where necessary.

## 16.5 Boundary Appearance

The water should resemble a cutaway section of ocean rather than
a glass aquarium.

Recommended visual features:

- Subtle bright edge highlights.
- Soft depth gradient.
- Thin upper waterline.
- Selective foam.
- Slight artistic rim lighting.

Avoid:

- Thick glass borders.
- Strong glass reflections.
- Excessive refraction.
- Visible container framing.

---

# 17. Underwater Shading

## 17.1 Shared Shader Include

File:

    shaders/includes/underwater.gdshaderinc

```glsl
vec3 apply_underwater_color(
    vec3 base_color,
    float vertical_depth,
    float optical_distance,
    vec3 shallow_color,
    vec3 deep_color,
    vec3 absorption
) {
    float depth_factor = smoothstep(
        0.0,
        1.0,
        clamp(vertical_depth, 0.0, 1.0)
    );

    vec3 water_color = mix(
        shallow_color,
        deep_color,
        depth_factor
    );

    vec3 transmission = exp(
        -absorption * max(optical_distance, 0.0)
    );

    return base_color * transmission
        + water_color * (vec3(1.0) - transmission);
}
```

## 17.2 Material Inputs

Shared underwater materials should support:

| Parameter | Type |
|---|---|
| world_to_ocean | mat4 |
| ocean_minimum | vec3 |
| ocean_maximum | vec3 |
| surface_height | float |
| shallow_color | vec3 |
| deep_color | vec3 |
| absorption | vec3 |
| caustics_intensity | float |
| simulation_time | float |
| underwater_ambient | float |

## 17.3 Underwater Lighting Order

Recommended conceptual order:

1. Calculate base material color.
2. Calculate stylized direct and ambient lighting.
3. Apply caustics.
4. Apply vertical depth attenuation.
5. Apply optical absorption and scattering approximation.
6. Apply optional rim lighting.

When implementing this in Godot, distinguish between material albedo
and final illuminated color.

Applying absorption to ALBEDO alone will not affect lighting added
later by the engine in exactly the same way as final-color compositing.

Use a custom stylized lighting approach or a dedicated compositing
pass when final-color control is required.

## 17.4 Underwater Color Controls

Art-direct the following separately:

- Shallow water color.
- Deep water color.
- Ambient brightness.
- Distance fog.
- Depth darkness.
- Caustic brightness.
- Color saturation.
- Shadow hue.
- Surface light penetration.

Expose these controls through a custom OceanStyle resource.

---

# 18. Caustics Rendering

## 18.1 Objective

Create animated sunlight patterns on:

- Sand.
- Rocks.
- Coral.
- Fish.
- Underwater decorations.

## 18.2 Recommended Technique

Use two animated tileable caustic textures sampled using
ocean-local coordinates.

Advantages:

- Low implementation complexity.
- Stable appearance during rotation.
- Low rendering cost.
- Easy artistic control.
- No physical caustic simulation required.

## 18.3 Caustic Shader Example

```glsl
float sample_caustics(
    sampler2D caustic_texture,
    vec3 ocean_position,
    float simulation_time
) {
    vec2 uv = ocean_position.xz * 0.65;

    vec2 uv_a = uv + vec2(
        simulation_time * 0.035,
        simulation_time * 0.018
    );

    vec2 uv_b = uv * 1.35 + vec2(
        -simulation_time * 0.024,
        simulation_time * 0.030
    );

    float a = texture(
        caustic_texture,
        uv_a
    ).r;

    float b = texture(
        caustic_texture,
        uv_b
    ).r;

    return smoothstep(
        0.25,
        0.8,
        a * b
    );
}
```

The texture must support seamless repetition.

## 18.4 Caustic Attenuation

Reduce caustic intensity based on:

- Vertical depth.
- Surface normal.
- Underwater shadow region.
- Artistic material response.

Example:

    caustic_intensity =
        texture_pattern
        × surface_facing
        × depth_attenuation
        × artist_intensity

Use ocean-local normals for comparison against ocean-local sunlight.

## 18.5 Texture Production

Recommended texture properties:

| Property | Value |
|---|---|
| Resolution | 512 × 512 or 1024 × 1024 |
| Channels | Grayscale |
| Seamless | Required |
| Mipmaps | Enabled |
| Repeat | Enabled |
| Animation | Shader UV distortion |

---

# 19. Boat and Buoyancy System

## 19.1 Design

The boat uses procedural buoyancy rather than full rigid-body physics.

The boat should:

- Follow the animated surface.
- Pitch gently.
- Roll gently.
- Move slowly with the ocean.
- Produce subtle wake effects.
- Avoid jitter.

## 19.2 Shared Wave Evaluation

The CPU and GPU must use equivalent wave functions.

Wave generation on the CPU determines boat position.

Wave generation on the GPU determines surface displacement.

Both systems must share:

- Wave direction.
- Amplitude.
- Wavelength.
- Angular speed.
- Phase offset.
- Simulation time.

## 19.3 CPU Wave Sampler

```gdscript
class_name WaveSampler
extends RefCounted


static func wave_component(
    point: Vector2,
    direction: Vector2,
    amplitude: float,
    wavelength: float,
    angular_speed: float,
    phase_offset: float,
    simulation_time: float
) -> float:

    var k := TAU / wavelength

    var phase := (
        point.dot(direction.normalized()) * k
        + angular_speed * simulation_time
        + phase_offset
    )

    return sin(phase) * amplitude


static func sample_height(
    point: Vector2,
    simulation_time: float
) -> float:

    var height := 0.0

    height += wave_component(
        point,
        Vector2(1.0, 0.3),
        0.070,
        2.8,
        1.0,
        0.0,
        simulation_time
    )

    height += wave_component(
        point,
        Vector2(-0.4, 1.0),
        0.040,
        1.6,
        1.5,
        1.2,
        simulation_time
    )

    height += wave_component(
        point,
        Vector2(0.7, -0.8),
        0.020,
        0.9,
        1.9,
        2.1,
        simulation_time
    )

    return height
```

For production, replace duplicated hard-coded wave parameters with
shared Resource-driven configuration.

## 19.4 Buoyancy Sampling

Use four sample positions:

                Front
                  ●

    Left ●      Boat      ● Right

                  ●
                 Back

Sample water height at each point.

Calculate:

    Boat height = Average sample height

    Pitch = atan2(front - back, sample_length)

    Roll = atan2(left - right, sample_width)

Adjust sign conventions according to boat model orientation.

Sample positions must account for the boat's local heading.

## 19.5 Motion Smoothing

Use exponential smoothing:

```gdscript
var weight := 1.0 - exp(-response_speed * delta)

position.y = lerp(
    position.y,
    target_height,
    weight
)
```

Use quaternion interpolation for smooth orientation changes.

Avoid using fixed interpolation weights that produce frame-rate
dependent motion.

## 19.6 Boat Visual Effects

Optional effects:

- Small bow foam.
- Animated wake.
- Sail movement.
- Flag animation.
- Rope sway.
- Lantern movement.
- Small birds resting on the boat.

---

# 20. Marine Life Simulation

## 20.1 Initial Species

| Species | Behavior | MVP |
|---|---|---|
| Small tropical fish | Schooling | Yes |
| Medium reef fish | Independent swimming | Yes |
| Small striped fish | Coral exploration | Yes |
| Jellyfish | Vertical drifting | Later |
| Sea turtle | Slow roaming | Later |
| Ray | Seabed movement | Later |
| Crab | Terrain walking | Later |

## 20.2 Simulation Model

Use lightweight steering behavior.

Each fish stores:

- Local position.
- Local velocity.
- Desired direction.
- Swimming speed.
- Species identifier.
- Animation phase.
- Current behavior.
- Target position.

## 20.3 Behavior States

    IDLE
    ROAM
    SCHOOL
    INVESTIGATE
    FEED
    FLEE
    REST
    AVOID_BOUNDARY

## 20.4 Steering Components

Use weighted steering:

    steering =
        separation
        + alignment
        + cohesion
        + wander
        + boundary_avoidance
        + obstacle_avoidance
        + target_attraction

Initial behavioral priorities:

1. Boundary avoidance.
2. Obstacle avoidance.
3. Separation.
4. Target attraction.
5. Alignment.
6. Cohesion.
7. Wander.

## 20.5 Fish Bounds

Initial simulation bounds:

    X: -1.80 to 1.80
    Y: -1.60 to 1.65
    Z: -1.80 to 1.80

Update vertical bounds based on:

- Terrain height.
- Wave height.
- Species requirements.
- Fish body length.

Use smooth boundary steering before hard position clamping.

## 20.6 Rendering Strategy

For initial prototype:

    Individual Node3D fish instances.

For larger schools:

    MultiMeshInstance3D.

Use per-instance custom data for:

- Animation phase.
- Swim speed.
- Color variation.
- Body deformation strength.

Avoid individual animation skeletons for every small background fish
unless profiling demonstrates that they are affordable.

## 20.7 Fish Vertex Animation

Use a simple sinusoidal deformation along the body.

Example:

```glsl
float body_mask = COLOR.r;

float movement = sin(
    simulation_time * swim_speed
    + VERTEX.z * body_frequency
    + animation_phase
);

VERTEX.x += movement
    * tail_amplitude
    * body_mask;
```

Use vertex colors to control deformation.

Suggested vertex mask:

| Area | Weight |
|---|---:|
| Head | 0.0 |
| Front body | 0.1 |
| Middle body | 0.35 |
| Rear body | 0.65 |
| Tail | 1.0 |

## 20.8 Simulation Frequency

Fish decision logic does not need to run every render frame.

Suggested initial rates:

| System | Frequency |
|---|---:|
| Fish target decision | 2–5 Hz |
| Steering calculation | 10–20 Hz |
| Transform interpolation | Render frame rate |
| Vertex animation | Render frame rate |

For larger populations, evaluate spatial hashing to reduce the
number of neighbor comparisons.

---

# 21. Underwater Environment

## 21.1 Environment Layers

    Underwater Environment
    │
    ├── Sand Terrain
    ├── Rock Formations
    ├── Coral Groups
    ├── Seaweed
    ├── Decorative Assets
    ├── Marine Life
    └── Atmospheric Effects

## 21.2 Terrain

Initial terrain requirements:

- Slightly uneven sand surface.
- Stylized sculpted forms.
- Smooth transitions.
- Clear silhouettes.
- Space for fish movement.
- Visible cutaway side profiles.

Use a procedural height function or handcrafted mesh.

Expose terrain height sampling for:

- Fish avoidance.
- Decoration placement.
- Coral placement.
- Seabed creatures.

## 21.3 Rocks

Use a small modular collection:

- 3 large rocks.
- 5 medium rocks.
- 6 small stones.

Create variation through:

- Rotation.
- Scale.
- Material color.
- Vertex deformation.
- Group composition.

## 21.4 Coral

Prefer:

- Rounded shapes.
- Graphic silhouettes.
- Warm complementary colors.
- Cluster-based composition.
- Simple material variation.

Avoid excessive geometric complexity that becomes unreadable at
desktop display sizes.

## 21.5 Vegetation

Use vertex animation driven by:

- Ocean-local position.
- Simulation time.
- Vertex height mask.
- Per-instance phase.
- Species-specific movement amplitude.

Keep vegetation roots stationary.

## 21.6 Bottom Surface

Because the ocean can rotate freely, the underside must have an
intentional visual design.

Possible solutions:

- Solid sand and rock geological cross-section.
- Rounded stone foundation.
- Stylized layered sediment.
- Magical blue ocean floor.
- Decorative miniature base.

Do not leave the underside open or dependent on a downward-only
camera assumption.

---

# 22. Lighting Architecture

## 22.1 Hybrid Lighting Model

Use two conceptual lighting systems.

Internal lighting:

- Rotates with the ocean.
- Controls underwater sunlight.
- Controls depth-based illumination.
- Controls caustics.
- Controls internal atmospheric effects.

External lighting:

- Remains relative to the camera or world.
- Adds rim lighting.
- Adds material highlights.
- Improves the physical object appearance.

## 22.2 Lighting Components

| Component | Coordinate space |
|---|---|
| Underwater sunlight | Ocean-local |
| Caustics | Ocean-local |
| Light shafts | Ocean-local |
| Depth gradient | Ocean-local |
| Surface reflection | View/world |
| Rim lighting | View |
| Boat key light | Ocean-local |
| External object highlight | World/view |

## 22.3 Initial Lighting Setup

Use:

- One primary DirectionalLight3D.
- Controlled ambient lighting.
- Optional low-intensity fill.
- Artistic shader-based rim lighting.
- Baked or procedural contact shadows.

Avoid:

- Excessive dynamic lights.
- Multiple shadow-casting lights.
- Expensive global illumination.
- Full-scene volumetric fog.

## 22.4 Stylized Rim Lighting

Example:

```glsl
float rim = 1.0 - max(
    dot(normalize(NORMAL), normalize(VIEW)),
    0.0
);

rim = pow(rim, 3.0);
```

Use subtle intensity.

The rim should improve silhouette readability without making every
object look metallic or plastic.

## 22.5 Day and Night Cycle

Future feature.

Possible states:

- Sunrise.
- Morning.
- Noon.
- Sunset.
- Night.
- Moonlight.
- Bioluminescent night.

Store lighting profiles in custom Resources.

---

# 23. Visual Effects

## 23.1 Effect List

| Effect | Technique | Priority |
|---|---|---|
| Surface foam | Procedural shader mask | High |
| Caustics | Animated textures | Critical |
| Air bubbles | GPUParticles3D | High |
| Plankton | GPU particles | Medium |
| Boat wake | Procedural mesh | Medium |
| Water sparkles | Shader highlights | High |
| Light shafts | Soft transparent meshes | Medium |
| Fish movement trails | Optional particles | Low |
| Rain | GPU particles | Future |
| Bioluminescence | Emission shader | Future |

## 23.2 Particle Rules

Particles must simulate in local coordinates.

For GPUParticles3D:

    local_coords = true

Validate that:

- Bubbles rise toward the ocean surface.
- Particles rotate with the ocean.
- Particle bounds include all displaced positions.
- Particles do not escape the water volume.
- Effects do not significantly expand the window silhouette.

## 23.3 Bubbles

Recommended parameters:

| Property | Initial range |
|---|---|
| Active count | 10–30 |
| Radius | 0.005–0.025 |
| Rise speed | 0.08–0.25 units/s |
| Horizontal drift | Low |
| Lifetime | Matched to spawn depth |

Use a simple stylized bubble texture or small billboard mesh.

## 23.4 Light Shafts

Use inexpensive simulated light shafts:

- Transparent tapered meshes.
- Soft gradient textures.
- Animated noise.
- Depth-based fading.
- Limited overlap.

Do not use full volumetric ray marching for the initial implementation.

## 23.5 Foam

Foam can be generated using:

- Wave height.
- Wave slope.
- Boundary distance.
- Noise textures.
- Boat proximity.
- Animated distortion.

Keep foam controlled and readable.

Excessive white foam can dominate a small desktop display.

---

# 24. Art Production Guidelines

## 24.1 Color Palette

| Name | Hex | Usage |
|---|---|---|
| Seafoam | #A8F5E5 | Surface highlights |
| Tropical Cyan | #42D9D0 | Shallow water |
| Ocean Turquoise | #159FAE | Mid-depth water |
| Ocean Blue | #176CA1 | Deep water |
| Abyss Blue | #103B66 | Underwater shadows |
| Warm Sand | #F4D6A0 | Ocean floor |
| Coral Orange | #FF8766 | Coral and fish |
| Coral Pink | #FA6085 | Accent colors |
| Foam White | #F0FFFF | Foam and bubbles |

These are initial art-direction swatches.

Use source_color hints for color uniforms and verify linear versus
sRGB handling when implementing custom shader calculations.

## 24.2 Modeling Guidelines

- Use stylized simplified geometry.
- Prioritize recognizable silhouettes.
- Avoid extremely thin geometry.
- Slightly exaggerate important features.
- Use soft bevels where visually beneficial.
- Avoid unnecessary hidden geometry.
- Preserve strong readability at 300-pixel presentation size.

## 24.3 Initial Geometry Budgets

| Asset | Suggested triangle range |
|---|---:|
| Hero boat | 3,000–10,000 |
| Small fish | 300–1,000 |
| Medium fish | 1,000–3,000 |
| Hero marine creature | 3,000–8,000 |
| Coral cluster | 500–3,000 |
| Individual rock | 100–800 |
| Seaweed cluster | 100–500 |
| Terrain | 2,000–8,000 |
| Water surface | 8,000–20,000 |

These are starting budgets, not platform limits.

Profile the complete scene rather than optimizing individual triangle
counts in isolation.

## 24.4 Texture Guidelines

| Asset category | Initial resolution |
|---|---|
| Boat | 1024 |
| Small fish | 256–512 |
| Fish atlas | 1024 |
| Coral atlas | 1024 |
| Rocks | 512–1024 |
| Water normals | 512–1024 |
| Caustics | 512–1024 |
| Noise | 256–512 |
| Foam | 512 |

Use texture atlases where appropriate.

Avoid unnecessary 4K textures.

## 24.5 Blender Export Pipeline

Preferred format:

    glTF 2.0 / GLB

Export requirements:

- Correct object origins.
- Applied transforms where appropriate.
- Consistent scale.
- Clean normals.
- Verified material names.
- Exported vertex colors.
- Correct animation clips.
- No unnecessary cameras or lights.

Verify every exported asset in Godot.

## 24.6 Vertex Color Conventions

Suggested conventions:

### Fish

    R = Body deformation weight
    G = Secondary animation mask
    B = Color variation
    A = Optional mask

### Vegetation

    R = Wind/current influence
    G = Phase variation
    B = Color variation

### Water Boundary

    R = Wave displacement weight
    G = Edge highlight mask
    B = Foam influence

Document any deviations inside the asset's material definition.

---

# 25. Performance Optimization

## 25.1 Performance Philosophy

Ocean Cube is expected to run for long periods.

It should not consume resources like a continuously active fullscreen
3D game.

Performance work must include:

- CPU time.
- GPU time.
- Memory usage.
- Frame pacing.
- Power consumption.
- Background behavior.
- Dedicated GPU activation on laptops.
- Startup time.

## 25.2 Performance Modes

| Setting | Low Power | Ambient | Interactive | Showcase |
|---|---:|---:|---:|---:|
| Target FPS | 12–15 | 24–30 | 60 | 60 |
| Render scale | 0.65 | 0.85 | 1.0 | 1.0–1.25 |
| Wave layers | 2 | 3 | 5 | 5–8 |
| Fish count | 8 | 15 | 30 | 60 |
| Bubbles | 5 | 15 | 30 | 50 |
| Dynamic shadows | Off | Low | Medium | High |
| Refraction | Off | Off | Optional | Optional |
| Caustics | Basic | Standard | Enhanced | Enhanced |

These are initial targets and must be adjusted through testing.

## 25.3 Performance State Machine

    HIDDEN
      ↓
    LOW_POWER
      ↓
    AMBIENT
      ↓
    INTERACTIVE
      ↓
    SHOWCASE

State transitions should depend on:

- Application visibility.
- Recent user interaction.
- User-selected performance mode.
- Battery-saving preference.
- Operating system power status where available.
- Time since interaction.

Do not depend only on keyboard focus because a desktop companion
may intentionally remain visible while unfocused.

## 25.4 Frame Rate Controller

```gdscript
extends Node

enum PerformanceMode {
    LOW_POWER,
    AMBIENT,
    INTERACTIVE,
    SHOWCASE
}

var current_mode := PerformanceMode.AMBIENT


func apply_mode(mode: PerformanceMode) -> void:
    current_mode = mode

    match mode:
        PerformanceMode.LOW_POWER:
            Engine.max_fps = 15

        PerformanceMode.AMBIENT:
            Engine.max_fps = 30

        PerformanceMode.INTERACTIVE:
            Engine.max_fps = 60

        PerformanceMode.SHOWCASE:
            Engine.max_fps = 60
```

A separate hidden-state handler should disable unnecessary rendering
and simulation while preserving the ability to restore the window.

Do not set Engine.max_fps to zero to pause rendering.

A value of zero means an unlimited frame rate.

## 25.5 Initial Performance Targets

| Metric | Development target |
|---|---|
| RAM | Under 300 MB if practical |
| Ambient CPU usage | Under 2% on reference hardware |
| Ambient GPU utilization | Low single digits on reference GPU |
| Startup | Under 3 seconds on reference hardware |
| Download size | Under 200 MB initially |
| Hidden state | Minimal rendering workload |
| Ambient frame budget | 33.3 ms at 30 FPS |
| Interactive frame budget | 16.7 ms at 60 FPS |

These are aspirational targets, not verified performance claims.

## 25.6 Optimization Priorities

1. Keep the application window small.
2. Reduce transparent overdraw.
3. Avoid unnecessary render passes.
4. Reduce expensive fragment calculations.
5. Reduce dynamic lighting.
6. Batch repeated geometry.
7. Use MultiMesh where beneficial.
8. Reduce simulation frequency.
9. Reuse materials.
10. Avoid per-frame memory allocations.
11. Avoid GPU-to-CPU synchronization.
12. Avoid rebuilding meshes every frame.

## 25.7 Profiling Checklist

- [ ] Profile CPU frame time.
- [ ] Profile GPU frame time.
- [ ] Measure draw calls.
- [ ] Measure primitive count.
- [ ] Measure overdraw.
- [ ] Measure shader complexity.
- [ ] Measure VRAM consumption.
- [ ] Measure RAM consumption.
- [ ] Measure frame pacing.
- [ ] Measure idle power consumption.
- [ ] Compare Forward+ and Mobile.
- [ ] Test integrated graphics.
- [ ] Test dedicated graphics.
- [ ] Test hidden window behavior.
- [ ] Test after extended runtime.

---

# 26. Data and Save System

## 26.1 Configuration Data

Use ConfigFile for application preferences.

Recommended paths:

    user://settings.cfg
    user://savegame.json

Store:

- Window dimensions.
- Window position.
- Rotation.
- Selected performance mode.
- Audio settings.
- Interaction preferences.
- Selected ocean biome.
- Selected boat.
- Fish collection.
- Decorations.

## 26.2 Example Settings Structure

```ini
[window]

width=600
height=600
always_on_top=true
locked=false

[graphics]

quality="ambient"
max_fps=30
caustics=true
shadows=true

[audio]

master_volume=0.5
ambient_volume=0.3
music_volume=0.0

[interaction]

rotation_sensitivity=0.006
rotation_damping=6.0
```

## 26.3 Save Data Versioning

Example:

```json
{
  "save_version": 1,
  "biome": "tropical_reef",
  "boat": "small_sailboat",
  "fish": [],
  "decorations": [],
  "playtime_seconds": 0
}
```

Every save file should include a version number.

Provide migration logic when the save format changes.

## 26.4 Custom Resources

Use custom Godot Resources for reusable design configuration.

Recommended Resource classes:

- OceanConfiguration
- OceanStyle
- WaveSettings
- FishSpecies
- BoatDefinition
- BiomeDefinition
- LightingProfile
- PerformanceProfile

Example:

```gdscript
class_name OceanConfiguration
extends Resource

@export var ocean_size := Vector3(4.0, 4.0, 4.0)

@export var surface_height := 2.0

@export var shallow_color := Color("#42D9D0")

@export var deep_color := Color("#103B66")

@export var absorption := Vector3(
    0.75,
    0.28,
    0.16
)

@export_range(0.0, 2.0)
var caustics_intensity := 0.6
```

Keep configuration separate from runtime simulation state.

---

# 27. User Interface

## 27.1 UI Philosophy

The user interface should be hidden by default.

The ocean is the primary visual element.

Avoid:

- Permanent HUD elements.
- Large floating panels.
- Excessive notifications.
- Distracting animated buttons.
- Unnecessary status indicators.

## 27.2 Context Menu

Recommended menu:

    Ocean Cube
    ├── Inspect Ocean
    ├── Feed Fish
    ├── Customize
    ├── Reset Rotation
    ├── Window Size
    ├── Performance
    │   ├── Low Power
    │   ├── Ambient
    │   ├── Interactive
    │   └── Showcase
    ├── Always On Top
    ├── Lock Ocean
    ├── Audio
    ├── Settings
    └── Exit

## 27.3 Settings Categories

### General

- Launch on startup.
- Always on top.
- Remember window position.
- Interaction mode.
- Language.

### Graphics

- Quality preset.
- Frame rate.
- Resolution scale.
- Shadows.
- Caustics.
- Particle density.
- Anti-aliasing.

### Audio

- Master volume.
- Ocean ambience.
- Music.
- Interaction sounds.

### Accessibility

- Reduced motion.
- Disable rotation inertia.
- Disable flashing highlights.
- Larger interface.
- Adjustable sensitivity.
- Muted ambient audio.

---

# 28. Audio System

## 28.1 Audio Direction

Audio should support a relaxing atmosphere without becoming intrusive.

Potential audio layers:

- Gentle ocean waves.
- Boat creaking.
- Small water splashes.
- Distant birds.
- Underwater bubbles.
- Soft ambient music.
- Weather ambience.

## 28.2 Audio Buses

    Master
    ├── Music
    ├── OceanAmbience
    ├── Underwater
    ├── Interaction
    └── UI

## 28.3 Desktop Audio Behavior

Recommended:

- Quiet default volume.
- Independent ambience controls.
- Optional mute when unfocused.
- Optional automatic mute while another application plays audio,
  if reliable platform integration is available.
- No loud startup sound.
- No repetitive short audio loops.

Use longer ambient loops with carefully controlled crossfades.

---

# 29. Development Roadmap

Estimates assume one experienced developer with technical-art
experience and access to suitable placeholder assets.

They are planning estimates, not delivery commitments.

## Phase 0 — Project Initialization

Estimated duration: 1–2 days.

- [ ] Install and pin Godot version.
- [ ] Create repository.
- [ ] Configure Git LFS.
- [ ] Create folder structure.
- [ ] Create project settings.
- [ ] Create main scene.
- [ ] Configure export presets.
- [ ] Create development debug overlay.
- [ ] Establish coding conventions.

Deliverable:

    A clean, runnable project foundation.

---

## Phase 1 — Desktop Integration Prototype

Estimated duration: 3–5 days.

- [ ] Create transparent window.
- [ ] Enable borderless mode.
- [ ] Implement always-on-top toggle.
- [ ] Implement window movement.
- [ ] Create test cube.
- [ ] Implement basic rotation.
- [ ] Implement window resizing.
- [ ] Implement mouse passthrough polygon.
- [ ] Implement reset rotation.
- [ ] Save window configuration.
- [ ] Test multiple monitors.
- [ ] Test exported application.

Acceptance criteria:

- No visible application background.
- Other applications remain clickable.
- The cube rotates smoothly.
- Window position can be changed.
- Window position persists after restart.
- Desktop interaction is not blocked unexpectedly.

---

## Phase 2 — Ocean Geometry Prototype

Estimated duration: 4–7 days.

- [ ] Create OceanConfiguration Resource.
- [ ] Generate surface grid.
- [ ] Generate four side walls.
- [ ] Generate bottom boundary.
- [ ] Implement shared wave shader.
- [ ] Implement animated surface.
- [ ] Implement surface normal calculation.
- [ ] Connect side wall displacement.
- [ ] Validate mesh continuity.
- [ ] Validate arbitrary rotation.
- [ ] Add culling bounds for displacement.

Acceptance criteria:

- No significant cracks between surfaces.
- Waves remain synchronized.
- Cube rotation does not change wave behavior.
- Animation remains smooth.
- No missing geometry from normal viewing angles.

---

## Phase 3 — Underwater Rendering Prototype

Estimated duration: 1–2 weeks.

- [ ] Create underwater shader include.
- [ ] Implement ocean-space conversion.
- [ ] Implement vertical depth shading.
- [ ] Implement optical absorption.
- [ ] Implement ray-box intersection.
- [ ] Create opaque underwater background shell.
- [ ] Add colored test objects.
- [ ] Implement basic caustics.
- [ ] Implement surface highlights.
- [ ] Validate desktop transparency.
- [ ] Test all cube orientations.

Acceptance criteria:

- Fish placeholders remain visible through the water.
- Water has convincing visual depth.
- Desktop background does not contaminate underwater colors.
- Water does not resemble a solid plastic cube.
- Extreme rotation angles remain visually acceptable.

---

## Phase 4 — Boat System

Estimated duration: 3–5 days.

- [ ] Import placeholder boat.
- [ ] Implement CPU wave sampler.
- [ ] Synchronize CPU and GPU time.
- [ ] Implement surface height sampling.
- [ ] Implement four-point buoyancy.
- [ ] Implement pitch.
- [ ] Implement roll.
- [ ] Implement smooth movement.
- [ ] Add basic wake.
- [ ] Validate rotation behavior.

Acceptance criteria:

- Boat follows the visible surface.
- Boat movement is smooth.
- Boat does not visibly float above or sink below the surface.
- Boat remains attached to the diorama during rotation.

---

## Phase 5 — Marine Life

Estimated duration: 1–2 weeks.

- [ ] Create fish species resources.
- [ ] Implement FishManager.
- [ ] Implement wandering.
- [ ] Implement smooth steering.
- [ ] Implement boundary avoidance.
- [ ] Implement terrain avoidance.
- [ ] Implement schooling.
- [ ] Implement fish vertex animation.
- [ ] Add individual color variation.
- [ ] Add selection.
- [ ] Add three fish species.

Acceptance criteria:

- Fish never intentionally leave the water.
- Fish movement feels organic.
- Fish remain readable against the environment.
- Fish simulation does not produce significant CPU spikes.

---

## Phase 6 — Environment Art

Estimated duration: 1–3 weeks.

- [ ] Create terrain.
- [ ] Create sand materials.
- [ ] Create rock collection.
- [ ] Create coral collection.
- [ ] Create seaweed.
- [ ] Implement vegetation movement.
- [ ] Create underwater composition.
- [ ] Create geological underside.
- [ ] Improve caustics.
- [ ] Improve lighting.

Acceptance criteria:

- The environment reads clearly at small display sizes.
- Composition works from multiple directions.
- The underside is intentionally designed.
- Fish have sufficient movement space.

---

## Phase 7 — Visual Polish

Estimated duration: 1–2 weeks.

- [ ] Add surface normal maps.
- [ ] Improve Fresnel.
- [ ] Add foam.
- [ ] Add water sparkles.
- [ ] Add bubble effects.
- [ ] Add floating plankton.
- [ ] Add simulated light shafts.
- [ ] Add boat wake.
- [ ] Add contact shadows.
- [ ] Improve color grading.
- [ ] Improve rotation inertia.
- [ ] Add ambient sound.

Acceptance criteria:

- The ocean feels alive without player interaction.
- Effects remain subtle.
- Rendering stays consistent under rotation.
- Visual improvements do not introduce major performance regressions.

---

## Phase 8 — Desktop Product Features

Estimated duration: 1–2 weeks.

- [ ] Create context menu.
- [ ] Implement settings.
- [ ] Implement save system.
- [ ] Implement quality presets.
- [ ] Implement adaptive frame rate.
- [ ] Implement interaction lock.
- [ ] Implement audio controls.
- [ ] Implement window recovery.
- [ ] Add optional system tray integration.
- [ ] Add optional startup support.

---

## Phase 9 — Optimization and Release Preparation

Estimated duration: 1–2 weeks.

- [ ] Profile CPU.
- [ ] Profile GPU.
- [ ] Profile memory.
- [ ] Profile laptop power consumption.
- [ ] Compare renderers.
- [ ] Optimize water shaders.
- [ ] Optimize transparency.
- [ ] Optimize fish rendering.
- [ ] Test multiple graphics drivers.
- [ ] Test multiple monitor configurations.
- [ ] Test extended runtime.
- [ ] Test application upgrades.
- [ ] Create release build.
- [ ] Finalize licensing and attribution.
- [ ] Prepare distribution package.

---

## Overall Planning Estimate

| Milestone | Estimated duration |
|---|---|
| Technical proof of concept | 2–4 weeks |
| Interactive vertical slice | 4–8 weeks |
| Feature-complete MVP | 9–16 weeks |
| Polished commercial release | 4–8+ months |

Actual development time depends heavily on asset quality, platform
integration, shader complexity and developer experience.

---

# 30. Testing and Validation

## 30.1 Rendering Test Matrix

Test ocean appearance from:

- Front.
- Back.
- Left.
- Right.
- Top.
- Bottom.
- All diagonal corners.
- Upside down.
- Extreme zoom.
- Minimum window size.
- Maximum supported window size.

## 30.2 Desktop Background Tests

Test against:

- White background.
- Black background.
- Bright wallpaper.
- Dark wallpaper.
- High-contrast text document.
- Animated wallpaper.
- Web browser.
- Video playback.
- Another 3D application.

Validate:

- No unintended transparency.
- No black borders.
- No white edge halos.
- No stale frame contents.
- No incorrectly clipped particles.
- No invisible input blockers.

## 30.3 Window Interaction Tests

- [ ] Drag outside the cube.
- [ ] Click through transparent space.
- [ ] Resize repeatedly.
- [ ] Rotate while window is near a monitor edge.
- [ ] Move between monitors.
- [ ] Change monitor DPI.
- [ ] Disconnect secondary display.
- [ ] Restore saved position.
- [ ] Toggle always-on-top.
- [ ] Enter and exit locked mode.
- [ ] Minimize and restore.
- [ ] Restart the application.

## 30.4 Simulation Tests

- [ ] Fish remain inside bounds.
- [ ] Fish avoid terrain.
- [ ] Boat wave sampling matches GPU waves.
- [ ] Rotation does not alter simulation.
- [ ] Bubbles rise along local positive Y.
- [ ] Wave time remains synchronized.
- [ ] Low FPS does not destabilize movement.
- [ ] Pausing and resuming does not produce simulation jumps.

## 30.5 Automated Wave Validation

Create tests for:

- Matching CPU and shader wave parameters.
- Maximum expected wave height.
- Known sample positions.
- Deterministic time inputs.
- Wave direction normalization.
- Surface edge matching.

For CPU/GPU comparison, use a dedicated development test scene or
controlled GPU readback outside the normal game render loop.

## 30.6 Extended Runtime Tests

Test durations:

- 30 minutes.
- 2 hours.
- 8 hours.
- Overnight.

Monitor:

- Memory growth.
- GPU memory growth.
- CPU utilization.
- GPU utilization.
- Shader time precision.
- Animation drift.
- Window responsiveness.
- Audio looping.
- Battery consumption.

## 30.7 Hardware Matrix

Minimum practical testing categories:

- Intel integrated graphics.
- AMD integrated graphics.
- Entry-level dedicated GPU.
- Mid-range dedicated GPU.
- High-DPI laptop display.
- 1080p desktop monitor.
- 1440p desktop monitor.
- 4K desktop monitor.
- Dual-monitor configuration.
- Mixed-DPI monitor configuration.

---

# 31. Technical Risks

## 31.1 Risk Register

| Risk | Severity | Mitigation |
|---|---|---|
| Transparency sorting | High | Prefer opaque underwater shading |
| Desktop alpha artifacts | High | Early exported-window prototype |
| Window input blocking | High | Dynamic passthrough polygon |
| Water surface cracks | High | Shared displacement function |
| Boat wave mismatch | High | Shared simulation parameters |
| High GPU consumption | High | Adaptive FPS and reduced passes |
| Fish escaping volume | Medium | Predictive boundary steering |
| Shader coordinate mismatch | High | Explicit ocean-local transforms |
| Orthographic ray errors | High | Parallel ray handling |
| Incorrect upside-down lighting | Medium | Hybrid lighting |
| Multi-monitor window loss | High | Validate saved screen bounds |
| GPU driver differences | Medium | Hardware testing |
| Particle clipping | Medium | Conservative visibility bounds |
| Excessive visual distraction | Medium | Reduced motion mode |
| GDExtension maintenance | Medium | Minimize native dependencies |

## 31.2 Early Technical Validation Gates

Do not begin full asset production until these gates are passed.

### Gate A — Desktop Feasibility

- Transparent window works.
- Exported application works.
- Mouse passthrough works.
- Multi-monitor handling is acceptable.

### Gate B — Ocean Feasibility

- Water looks convincing.
- Water boundary remains connected.
- Underwater content is visible.
- Arbitrary rotation works.

### Gate C — Performance Feasibility

- Ambient frame rate is stable.
- GPU cost is acceptable.
- Memory usage stabilizes.
- Laptop power behavior is acceptable.

### Gate D — Artistic Feasibility

- The ocean is readable at small sizes.
- Art direction is consistent.
- Motion feels relaxing.
- Desktop background does not reduce visual quality.

---

# 32. Future Expansion

## 32.1 Ocean Biomes

Possible additional ocean environments:

- Tropical coral reef.
- Deep ocean.
- Arctic ocean.
- Mangrove lagoon.
- Mediterranean coast.
- Volcanic ocean.
- Kelp forest.
- Bioluminescent ocean.
- Fantasy crystal ocean.
- Sunken civilization.

## 32.2 Boat Collection

- Small sailboat.
- Fishing boat.
- Tugboat.
- Research vessel.
- Wooden raft.
- Miniature submarine.
- Fantasy ship.

## 32.3 Ecosystem Gameplay

Potential systems:

- Fish collection.
- Fish feeding.
- Marine creature discovery.
- Coral growth.
- Decoration placement.
- Ocean restoration.
- Boat upgrades.
- Underwater treasure.
- Creature encyclopedia.
- Daily ecosystem changes.

## 32.4 Dynamic Weather

- Clear sky.
- Cloudy.
- Rain.
- Storm.
- Mist.
- Sunset.
- Night.
- Snow.

Weather can control:

- Wave amplitude.
- Surface color.
- Lighting.
- Foam.
- Boat movement.
- Ambient audio.
- Creature behavior.

## 32.5 Alternative Diorama Products

The same architecture could support:

- Forest cube.
- Desert cube.
- Miniature city cube.
- Space habitat cube.
- Pond cube.
- Fantasy island cube.
- Dinosaur ecosystem cube.
- Miniature garden cube.

Keep the application and desktop integration systems independent
from ocean-specific logic.

---

# 33. Development Conventions

## 33.1 Naming

| Element | Convention | Example |
|---|---|---|
| Classes | PascalCase | WaveController |
| Scripts | snake_case | wave_controller.gd |
| Scenes | snake_case | ocean_root.tscn |
| Variables | snake_case | wave_height |
| Functions | snake_case | sample_height() |
| Constants | UPPER_SNAKE_CASE | MAX_FISH_COUNT |
| Signals | snake_case | fish_selected |
| Nodes | PascalCase | MarineLifeRoot |
| Resources | snake_case | tropical_reef.tres |
| Shaders | snake_case | water_surface.gdshader |

## 33.2 GDScript Guidelines

- Prefer typed GDScript.
- Use explicit function return types.
- Prefer composition over large inheritance chains.
- Keep systems loosely coupled.
- Use signals for meaningful events.
- Avoid unnecessary global state.
- Avoid repeated get_node calls inside frame loops.
- Cache frequently accessed references.
- Avoid rebuilding arrays unnecessarily.
- Avoid per-frame Resource duplication.
- Document coordinate spaces.
- Document units.
- Use Resource files for artist-editable parameters.

## 33.3 Shader Guidelines

- Use shared shader includes.
- Avoid duplicate wave implementations across GPU materials.
- Keep shader parameters consistently named.
- Document whether coordinates are object, ocean, world or view space.
- Minimize expensive per-fragment calculations.
- Avoid excessive texture sampling.
- Avoid unnecessary transparent blending.
- Avoid GPU readbacks during normal operation.
- Provide debug shader outputs for complex calculations.
- Expose art-direction parameters through uniforms.

## 33.4 Git Guidelines

Recommended branches:

    main
    develop
    feature/desktop-window
    feature/ocean-rendering
    feature/wave-system
    feature/boat-buoyancy
    feature/fish-simulation
    feature/environment-art
    feature/performance

Example commit messages:

    feat: implement transparent desktop window
    feat: add ocean-local wave displacement
    fix: synchronize boat and GPU wave sampling
    perf: reduce underwater material overdraw
    art: add stylized coral collection
    docs: document optical distance calculation

## 33.5 Suggested .gitignore

```gitignore
.godot/
builds/
exports/
export_credentials.cfg
*.tmp
*.log
.DS_Store
Thumbs.db
```

Commit Godot scene files, resource files, scripts and required UID
metadata.

Do not commit imported cache files.

## 33.6 Suggested Git LFS Configuration

```gitattributes
*.blend filter=lfs diff=lfs merge=lfs -text
*.psd filter=lfs diff=lfs merge=lfs -text
*.spp filter=lfs diff=lfs merge=lfs -text
*.sbs filter=lfs diff=lfs merge=lfs -text
*.glb filter=lfs diff=lfs merge=lfs -text
*.wav filter=lfs diff=lfs merge=lfs -text
```

Apply Git LFS selectively according to asset size and repository
hosting limits.

---

# 34. AI-Assisted Development Guidelines

This project may use AI coding assistants to support implementation.

All AI-generated code must follow the existing project architecture.

## 34.1 Mandatory Development Rules

1. Use the project's pinned Godot 4 version.
2. Do not use Godot 3 APIs.
3. Prefer typed GDScript.
4. Preserve ocean-local simulation coordinates.
5. Do not replace the entire project architecture without approval.
6. Do not introduce third-party dependencies without explaining them.
7. Do not introduce full fluid simulation.
8. Do not introduce advanced rendering passes without justification.
9. Keep water surface and wall displacement synchronized.
10. Keep CPU and GPU wave calculations mathematically equivalent.
11. Preserve desktop transparency.
12. Preserve mouse passthrough behavior.
13. Maintain performance targets.
14. Avoid changing unrelated systems during a feature implementation.
15. Document new exported properties.
16. Do not claim code has been tested unless it has actually been run.
17. Identify platform-specific limitations.
18. Provide verification steps for each implemented feature.

## 34.2 Feature Development Workflow

For every requested implementation:

1. Read PROJECT_DESIGN.md.
2. Inspect the current project structure.
3. Identify existing relevant scripts and scenes.
4. Explain the proposed implementation briefly.
5. Implement the smallest functional solution.
6. Preserve existing behavior.
7. Check compilation and runtime errors where tools permit.
8. Provide testing instructions.
9. Document known limitations.
10. Update relevant documentation.

## 34.3 Implementation Priority

Always prioritize:

    Correctness
        ↓
    Desktop compatibility
        ↓
    Rendering stability
        ↓
    Art direction
        ↓
    Performance
        ↓
    Additional features

## 34.4 Prohibited Architectural Shortcuts

Do not:

- Rotate individual fish manually to imitate diorama rotation.
- Use world gravity for internally rotating ocean effects.
- Generate water meshes every frame.
- Sample the GPU screen texture on the CPU every frame.
- Use a fullscreen transparent window by default.
- Use overlapping transparent materials without testing sorting.
- Make every fish a complex rigid-body simulation.
- Hard-code asset paths throughout unrelated systems.
- Store application preferences inside source files.
- Use shader TIME as the sole time source when CPU synchronization
  is required.

## 34.5 First AI Development Task

Implement Phase 0 and Phase 1 only.

Expected deliverables:

    project.godot
    scenes/main/main.tscn
    scenes/ocean/ocean_placeholder.tscn
    scripts/desktop/desktop_window_controller.gd
    scripts/interaction/rotation_controller.gd
    scripts/performance/performance_controller.gd
    scripts/core/settings_manager.gd

Requirements:

- Transparent desktop window.
- Borderless mode.
- Default 600 × 600 window.
- Placeholder 3D cube.
- Orthographic camera.
- Basic lighting.
- Quaternion rotation.
- Smooth inertia.
- Window dragging.
- Mouse passthrough prototype.
- Always-on-top toggle.
- Frame rate limit.
- Clear testing instructions.

Do not implement production water rendering during Phase 1.

The desktop integration prototype must be validated first.

---

# 35. Reference Documentation

## Godot Engine

Official documentation:

https://docs.godotengine.org/en/stable/

## Window Management

https://docs.godotengine.org/en/stable/classes/class_window.html

https://docs.godotengine.org/en/stable/classes/class_displayserver.html

## Camera

https://docs.godotengine.org/en/stable/classes/class_camera3d.html

## Shader Language

https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html

## Spatial Shaders

https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html

## Screen-Reading Shaders

https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html

## Procedural Geometry

https://docs.godotengine.org/en/stable/classes/class_arraymesh.html

https://docs.godotengine.org/en/stable/classes/class_surfacetool.html

## Geometry Utilities

https://docs.godotengine.org/en/stable/classes/class_geometry2d.html

## MultiMesh

https://docs.godotengine.org/en/stable/classes/class_multimesh.html

https://docs.godotengine.org/en/stable/classes/class_multimeshinstance3d.html

## GPU Particles

https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html

## Configuration Files

https://docs.godotengine.org/en/stable/classes/class_configfile.html

## Resources

https://docs.godotengine.org/en/stable/classes/class_resource.html

## Native Extensions

https://docs.godotengine.org/en/stable/tutorials/scripting/gdextension/

## Blender

https://www.blender.org/

## RenderDoc

https://renderdoc.org/

## Git LFS

https://git-lfs.com/

---

# Appendix A — Initial Ocean Configuration

| Parameter | Starting value |
|---|---:|
| Ocean width | 4.0 |
| Ocean height | 4.0 |
| Ocean depth | 4.0 |
| Surface height | 2.0 |
| Seabed height | -2.0 |
| Surface grid cells | 96 × 96 |
| Wave count | 3 |
| Maximum combined wave amplitude | 0.13 |
| Initial fish count | 15 |
| Boat length | 0.8 |
| Boat width | 0.3 |
| Window resolution | 600 × 600 |
| Default frame rate | 30 FPS |
| Interactive frame rate | 60 FPS |
| Camera projection | Orthographic |
| Camera size | 7.5 |
| Rotation damping | 6.0 |
| Rotation sensitivity | 0.006 |

---

# Appendix B — Development Priority Matrix

| Feature | Visual impact | Technical complexity | Priority |
|---|---|---|---|
| Transparent desktop | Critical | Medium | P0 |
| Mouse passthrough | Critical | Medium | P0 |
| Cube rotation | Critical | Low | P0 |
| Wave displacement | Very high | Low | P0 |
| Water boundary | Very high | Medium | P0 |
| Water absorption | Very high | Medium | P0 |
| Caustics | Very high | Low | P0 |
| Boat buoyancy | High | Low | P1 |
| Fish simulation | High | Medium | P1 |
| Fish animation | High | Medium | P1 |
| Terrain | High | Low | P1 |
| Coral | High | Low | P1 |
| Foam | Medium | Medium | P2 |
| Refraction | Medium | High | P2 |
| Light shafts | Medium | Low | P2 |
| Boat wake | Medium | Medium | P2 |
| Weather | Medium | Medium | P3 |
| Dynamic reflections | Medium | High | P3 |
| Full fluid simulation | Low | Very high | Out of scope |

Priority definitions:

    P0 = Technical feasibility
    P1 = MVP requirement
    P2 = Visual polish
    P3 = Future expansion

---

# Appendix C — Definition of Done

A feature is complete only when:

- [ ] It meets the documented functional requirement.
- [ ] It runs without script errors.
- [ ] It runs without shader compilation errors.
- [ ] It works in an exported application.
- [ ] It supports the required ocean rotation.
- [ ] It respects ocean-local coordinates.
- [ ] It does not break desktop transparency.
- [ ] It does not block unrelated desktop interaction.
- [ ] It has been tested at minimum and default window sizes.
- [ ] Its performance impact has been evaluated.
- [ ] Its configuration is documented.
- [ ] Known limitations are recorded.

---

# Appendix D — Core Technical Decisions

| Decision | Selected approach |
|---|---|
| Engine | Godot 4 |
| Rendering | Forward+ prototype, benchmark Mobile |
| Ocean simulation | Procedural mathematical waves |
| Water appearance | Stylized absorption and shading |
| Water geometry | Procedural subdivided mesh |
| Cube rotation | Quaternion-based pivot rotation |
| Simulation coordinates | Ocean-local |
| Boat physics | Mathematical buoyancy |
| Fish behavior | Lightweight steering |
| Fish rendering | MeshInstance3D / MultiMesh |
| Desktop integration | Native Godot window APIs |
| Operating system alpha | Transparent exterior |
| Internal water transparency | Art-directed shading |
| Caustics | Animated projected textures |
| Lighting | Hybrid local and external lighting |
| Persistent settings | ConfigFile |
| Game data | Versioned JSON |
| Performance | Adaptive quality and frame rate |
| Primary asset format | GLB |
| Initial platform | Windows 10 / 11 |

---

# End of Document

Ocean Cube should feel like a miniature living world that is beautiful
enough to observe, relaxing enough to leave running, and lightweight
enough to become a permanent part of the user's desktop.