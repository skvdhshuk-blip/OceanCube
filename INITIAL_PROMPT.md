Read PROJECT_DESIGN.md completely and treat it as the master
technical specification for this project.

We are building Ocean Cube, a Godot 4 interactive 3D desktop
ocean diorama application for Windows.

Implement Phase 0 and Phase 1 only.

Create a complete runnable Godot project with:

1. Transparent borderless desktop window.
2. Always-on-top support.
3. Orthographic Camera3D.
4. A simple placeholder 3D cube with different colored faces.
5. Quaternion-based free 360-degree cube rotation.
6. Smooth rotation inertia.
7. Middle mouse button window dragging.
8. Mouse wheel window resizing.
9. Double-click rotation reset.
10. Dynamic mouse passthrough polygon.
11. Adaptive frame rate.
12. Persistent window settings.
13. Basic debug performance information.

Follow the directory structure and coding conventions defined
in PROJECT_DESIGN.md.

Generate actual Godot project files, scenes and scripts rather
than only providing implementation explanations.

Use typed GDScript and compatible Godot 4 APIs.

Do not implement the ocean rendering system yet.

The first milestone is to validate that the desktop application
architecture works reliably before introducing complex water
shaders and production art assets.

Provide a file manifest, setup instructions, testing procedures
and a list of known limitations.

Do not claim successful execution unless the project has
actually been executed and verified.


future file:
Yeah, absolutely. I think we should take the previous PROJECT_DESIGN.md one level deeper, from a general technical design document to an implementation-level technical specification.

Especially for this project, there are several areas where a general description isn't sufficient for a developer or an AI coding agent to implement the intended result correctly.

I'd separate the documentation into these modules:

Document	Technical coverage	Priority
01_PROJECT_SETUP.md	Engine settings, dependencies, build environment	P0
02_DESKTOP_INTEGRATION.md	Transparent window, mouse passthrough, desktop interaction	P0
03_CAMERA_AND_INTERACTION.md	Trackball rotation, inertia, zoom, object selection	P0
04_OCEAN_GEOMETRY.md	Procedural mesh generation, water boundaries, topology	P0
05_WATER_RENDERING.md	Water volume, absorption, refraction, optical depth	P0
06_SHADER_ARCHITECTURE.md	Shader libraries, coordinate conversion, uniform management	P0
07_WAVE_SIMULATION.md	Mathematical waves, normals, CPU/GPU synchronization	P0
08_UNDERWATER_RENDERING.md	Caustics, underwater lighting, scattering, depth	P0
09_BOAT_SIMULATION.md	Buoyancy, surface sampling, wake generation	P1
10_MARINE_LIFE.md	Fish AI, steering, procedural animation, optimization	P1
11_ENVIRONMENT_ART.md	Asset production, terrain, coral, vegetation	P1
12_VFX_SYSTEM.md	Foam, bubbles, light shafts, particles	P2
13_PERFORMANCE.md	Rendering budgets, adaptive quality, power consumption	P0
14_BUILD_AND_RELEASE.md	Windows export, packaging, distribution, QA	P1
AGENTS.md	AI development instructions and architectural constraints	P0
For now, I'd specifically expand the two most technically challenging parts: desktop integration and ocean rendering. These are the foundations that determine whether the entire product can work as intended.

The following are Markdown-ready specifications that can be saved separately in your project's docs/ directory.