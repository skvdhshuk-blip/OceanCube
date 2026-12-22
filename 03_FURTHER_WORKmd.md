I would also establish performance requirements immediately, because this is a desktop companion rather than a traditional game.

3.1 Adaptive performance architecture

Copy
stateDiagram-v2
    [*] --> Ambient

    Ambient --> Interactive: User interaction
    Interactive --> Ambient: 5 seconds inactive

    Ambient --> LowPower: Battery saver
    LowPower --> Ambient: Power restored

    Ambient --> Hidden: Minimized
    Interactive --> Hidden: Minimized

    Hidden --> Ambient: Restored

    Ambient --> Showcase: User selection
    Showcase --> Ambient: User selection
3.2 Quality profiles
Feature	Low Power	Ambient	Interactive	Showcase
Frame rate	15	30	60	60
Internal render scale	65%	85%	100%	125%
Surface subdivisions	32	64	96	128
Geometric waves	2	3	4	6
Detail normal maps	0	1	2	2
Fish count budget	8	15	30	60
Caustic samples	1	2	2	3
Bubbles	5	15	30	50
Dynamic shadows	Off	Low	Medium	High
Refraction	Off	Off	Optional	On
Light shafts	Off	Basic	Standard	Enhanced
MSAA	Off	Off/2x	2x	4x
For temporary interaction boosts, avoid constantly rebuilding geometry or changing creature populations. Prefer changing frame rate and other inexpensive settings immediately, while reserving mesh and population changes for persistent quality selections.

3.3 Resource budgets
Metric	Initial target
RAM	150–300 MB
VRAM	Under 256 MB where practical
Draw calls	Under 100
Ambient triangles	Under 150,000
Ambient frame rate	30 FPS
Interactive frame rate	60 FPS
Ambient CPU utilization	Under 2% on reference machine
Startup time	Under 3 seconds
Installation footprint	Under 200 MB initially
All targets must be validated against actual exported builds.

3.4 Technical restrictions
No continuous CPU mesh regeneration.
No continuous GPU texture readback.
No full-screen transparent window by default.
No physically simulated water volume.
No real-time ray tracing requirement.
No full-scene volumetric fog requirement.
No unnecessary dynamic lights.
No independent shader compilation during normal interaction.
No high-frequency fish AI processing when idle.
No unnecessary rendering when hidden.
4. AGENTS.md — AI Development Instructions
I'd also create this file in the project root so that AI coding tools have consistent architectural instructions when developing new features.


Copy
# Ocean Cube — AI Development Instructions

## Project Identity

Ocean Cube is a lightweight interactive 3D desktop
ocean diorama built using Godot 4.

It is not a conventional fullscreen video game.

The application must coexist with the user's normal
desktop activities.

## Required Reading

Before starting implementation, read:

1. PROJECT_DESIGN.md
2. docs/01_PROJECT_SETUP.md
3. docs/02_DESKTOP_INTEGRATION.md
4. docs/04_OCEAN_GEOMETRY.md
5. docs/05_WATER_RENDERING.md
6. docs/06_SHADER_ARCHITECTURE.md
7. docs/13_PERFORMANCE.md

If a document does not yet exist, identify the missing
specification rather than inventing conflicting requirements.

## Technology Requirements

- Godot 4.x, pinned stable release.
- Typed GDScript.
- Godot Shader Language.
- GLB assets.
- Custom Resources for configuration.
- C++ GDExtension only when required.
- Windows 10 and Windows 11 as initial targets.

## Architecture Rules

1. All ocean simulation operates in ocean-local space.

2. The entire ocean rotates through DioramaPivot.

3. Never rotate each fish independently to simulate
   diorama rotation.

4. Never use global world gravity for ocean-local bubbles,
   vegetation or procedural buoyancy.

5. Keep desktop window logic independent from ocean logic.

6. Keep rendering systems separate from simulation systems.

7. Use a shared simulation clock for GPU and CPU waves.

8. Use shared wave configuration for water surface,
   side boundaries and boat buoyancy.

9. Generate water topology once and animate through shaders.

10. Prefer Resource-based configuration over hard-coded
    production parameters.

## Water Rendering Rules

- Exterior desktop alpha must remain transparent.
- The main ocean interior should remain opaque.
- Simulate underwater transparency using absorption.
- Use an opaque far-boundary shell.
- Prefer ray-box intersection over ray marching.
- Calculate optical distance in ocean-local coordinates.
- Keep vertical depth separate from optical distance.
- Use shared shader libraries.
- Prefer opaque materials for underwater objects.
- Avoid unnecessary transparent geometry.
- Do not introduce screen-space refraction until
  underwater rendering works correctly.
- Ensure animated water boundaries remain connected.

## Performance Rules

- Default ambient rendering target is 30 FPS.
- Interactive rendering target is 60 FPS.
- Low-power mode should support 15 FPS.
- Avoid CPU-to-GPU synchronization stalls.
- Avoid rebuilding meshes every frame.
- Avoid allocating temporary objects unnecessarily.
- Avoid full-resolution GPU readbacks.
- Avoid fullscreen transparent windows.
- Profile before introducing additional render passes.

## Code Style

- PascalCase for classes.
- PascalCase for node names.
- snake_case for filenames.
- snake_case for functions and variables.
- UPPER_SNAKE_CASE for constants.
- Explicit function return types.
- Typed exported properties.
- Document coordinate spaces and units.
- Keep scripts focused on a single responsibility.

## Implementation Workflow

Before modifying the project:

1. Inspect existing directories.
2. Read relevant documentation.
3. Identify dependencies.
4. Identify potential architectural conflicts.
5. Describe the intended change.

During implementation:

1. Create complete functional scripts.
2. Create required scenes and resources.
3. Connect dependencies explicitly.
4. Preserve existing functionality.
5. Avoid unrelated refactoring.
6. Add development visualization where appropriate.

After implementation:

1. List modified files.
2. List newly created files.
3. Explain project setting changes.
4. Provide testing instructions.
5. Report actual test results if executed.
6. Report unverified behavior honestly.
7. Document known limitations.

## Development Milestones

M01 — Transparent desktop application.
M02 — Interactive placeholder cube.
M03 — Dynamic mouse passthrough.
M04 — Procedural ocean geometry.
M05 — Opaque ocean background shell.
M06 — Underwater optical shading.
M07 — Animated wave surface.
M08 — Synchronized water boundaries.
M09 — Caustics and lighting.
M10 — Boat buoyancy.
M11 — Fish simulation.
M12 — Environment art.
M13 — Visual effects.
M14 — Desktop product features.
M15 — Performance optimization.
M16 — Release preparation.

Do not implement multiple unrelated milestones in a
single change unless specifically requested.

## Definition of Done

A feature is complete when:

- It satisfies the requested behavior.
- It follows the existing architecture.
- It has no known compilation errors.
- Its setup is documented.
- Its testing procedure is documented.
- Its performance implications are identified.
- It preserves desktop transparency.
- It preserves ocean-local simulation.
- It works under arbitrary diorama rotation where relevant.

Actual execution and exported-build verification must
be reported separately from implementation.
5. Recommended Technology Stack — Final Selection
To make the project more actionable, I'd narrow down the technology selection rather than leave too many possible alternatives.

Category	Selected technology	Reason
Game engine	Godot 4.x Stable	Lightweight, open-source, desktop support
Primary renderer	Forward+ initially	Flexible rendering development
Performance renderer	Mobile benchmark candidate	Potential lower rendering overhead
Application logic	Typed GDScript	Fast iteration
Water rendering	Custom spatial shaders	Precise visual control
Water geometry	ArrayMesh	Procedural topology
Water simulation	Analytical directional waves	Lightweight and deterministic
Water volume	Ray-box intersection	Efficient optical distance
Absorption	Beer-Lambert approximation	Convincing underwater visibility
Caustics	Animated projected textures	Excellent quality-to-cost ratio
Boat buoyancy	Four-point mathematical sampling	No unnecessary physics
Fish behavior	Steering behaviors / Boids	Organic lightweight movement
Fish animation	Vertex shader deformation	Efficient animation
Fish batching	MultiMeshInstance3D	Reduce draw calls
Particles	GPUParticles3D	Bubbles and atmospheric effects
Desktop window	Godot Window / DisplayServer	Native engine integration
Native platform features	Optional GDExtension + Win32	Additional Windows functionality
Modeling	Blender	Asset creation
Procedural textures	Substance Designer	Caustics, noise, foam
Asset texturing	Substance Painter	Stylized asset production
Asset exchange	GLB	Reliable Godot interoperability
GPU profiling	RenderDoc	Rendering inspection
CPU profiling	Godot Profiler	Simulation optimization
Version control	Git + Git LFS	Code and binary assets
AI development	Codex / Claude Code / Cursor	Implementation assistance
6. Recommended First Technical Prototype
Before creating any production-quality fish, coral, boat or environment assets, I would build the following five prototypes.

Prototype	Visual result	Technology being validated	Estimated effort
P01 — Desktop Cube	Colored cube floating on desktop	Window transparency and interaction	2–4 days
P02 — Water Container	Blue finite volume with colored spheres inside	Background shell and optical depth	2–4 days
P03 — Living Water	Animated waves with connected boundaries	Procedural geometry and shader displacement	2–4 days
P04 — Underwater World	Simple rocks, fish and animated caustics	Underwater shading and lighting	3–5 days
P05 — Floating Boat	Boat following the wave surface	CPU/GPU synchronization	2–3 days
Each estimate is for an experienced developer using placeholder assets.

Prototype progression

Copy
P01                 P02                 P03

    ______              ______             ~~~~~~~
   /     /│            /     /│           /~~~~~~/│
  /_____/ │           /_____/ │          /______/ │
  │     │ │    →      │  ●  │ │    →     │  ●   │ │
  │     │ /           │ ● ● │ /          │ ● ●  │ /
  │_____│/            │_____│/           │______│/

Desktop Cube       Water Volume        Animated Water


P04                                  P05

    ~~~~~~~~                              ⛵
   /~~~~~~~/│                         ~~~~~~~~
  /_______/ │                        /~~~~~~~/│
  │ 🐟    │ │                       /_______/ │
  │   🐠  │ │          →            │ 🐟    │ │
  │ 🪸 🌿 │ /                       │   🐠  │ │
  │_______│/                        │ 🪸 🌿 │ /
                                    │_______│/

Underwater World                    Interactive Diorama
My strongest recommendation is to treat P02 — Water Container as a dedicated rendering R&D milestone. The biggest visual challenge is not generating waves; it is making a finite, freely rotatable volume of water look genuinely transparent, colorful and deep while maintaining a clean desktop silhouette.

Once that rendering foundation is established, the boat, fish, coral, vegetation, lighting and customization systems become much more conventional game-development tasks.

The implementations above are technical reference prototypes, not yet compiled or runtime-tested Godot project files. They provide a concrete specification for building and validating those systems without prematurely committing to expensive rendering techniques.