2. 05_WATER_RENDERING.md
Ocean Cube — Water Rendering Technical Specification
Version: 1.0
Primary technology: Godot spatial shaders
Secondary technology: Procedural geometry and mathematical simulation
Priority: P0 — Core visual identity

2.1 Rendering Objective
The visual objective is not to reproduce a conventional ocean rendering system.

Instead, the renderer must create the illusion of a self-contained, floating section of ocean, with a clearly visible surface, underwater environment and finite water volume.


Copy
                         Boat
                          ⛵
                ~~~~~~~~~~~~~~~~~
              / ~~~~~ ~~~~~ ~~~ /│
             /_________________/ │
             │  Sunlight       │ │
             │   ╲  ╲  ╲       │ │
             │    🐠     🐟     │ │
             │                 │ │
             │    🪸    🌿      │ /
             │_____Sand________│/
Required visual characteristics
Clearly readable water surface.
Animated water boundaries.
Transparent-looking underwater environment.
Distance-dependent water absorption.
Depth-dependent color gradients.
Stylized water reflections.
Animated caustics.
Surface highlights.
Soft underwater atmospheric effects.
Consistent appearance during arbitrary rotation.
2.2 Why Conventional Water Rendering Is Insufficient
Most traditional ocean shaders assume the water extends beyond the camera's visible range.


Copy
Traditional ocean:

             Camera
                ●
                │
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
        Continuous ocean
        Continuous ocean
        Continuous ocean
______________________________
Ocean Cube has a fundamentally different problem.


Copy
Ocean Cube:

              Camera
                 ●
                 ╲
                  ╲
             ~~~~~~~~~~~
             │         │
             │  Fish   │
             │         │
             │_________│

           Finite volume
The camera can observe the water through:

The top surface.
The left wall.
The right wall.
The front wall.
The back wall.
Multiple boundaries simultaneously.
The entire ocean can also rotate upside down.

Therefore, standard global underwater fog or a single transparent water plane cannot solve the entire rendering problem.

2.3 Rendering Technique Comparison
Technique	Visual quality	GPU cost	Complexity	Suitability
Transparent blue cube	Low	Low	Very low	Prototype only
Multiple transparent surfaces	Medium	Medium	Medium	Sorting problems
Material-based water absorption	High	Low–medium	Medium	Recommended MVP
Screen-space depth compositing	High	Medium	High	Advanced
Ray-box optical intersection	High	Low–medium	Medium	Recommended
Volumetric ray marching	Very high	High	Very high	Optional showcase
Real fluid simulation	Variable	Extremely high	Very high	Not required
Recommended combination
Use:

Procedural water surface.
Ray-box optical distance.
Per-material underwater absorption.
Opaque far-boundary background shell.
Stylized near-boundary highlights.
Animated caustics.
Limited surface transparency.
Optional screen-space refraction.
This approach creates the impression of a water volume without physically simulating every point in that volume.

2.4 Water Rendering Layer Architecture

Copy
flowchart TD
    A[Ocean Geometry] --> B[Water Surface]
    A --> C[Water Boundary Shell]
    A --> D[Underwater Environment]

    E[Wave Controller] --> B
    E --> C
    E --> F[Boat Buoyancy]

    G[Ocean Space Transform] --> H[Optical Distance]
    H --> I[Water Absorption]

    D --> J[Stylized Lighting]
    K[Caustics] --> J
    J --> I

    I --> L[Opaque Underwater Scene]
    C --> L

    L --> M[Surface Highlights and Refraction]
    B --> M

    M --> N[Particles and Effects]
    N --> O[Desktop Output]
Logical rendering layers
Layer	Content	Rendering approach
0	Desktop exterior	Alpha zero
1	Ocean far boundary	Opaque inward-facing geometry
2	Terrain	Opaque underwater material
3	Coral and rocks	Opaque underwater material
4	Fish	Animated underwater material
5	Boat	Opaque stylized material
6	Water surface	Transparent highlight or composited surface
7	Water-side highlights	Thin transparent or opaque stylized edge geometry
8	Bubbles and particles	Limited transparent effects
9	Interface	CanvasLayer
These are conceptual layers. Godot's depth testing and render queues determine actual draw behavior.

2.5 The Most Important Rendering Decision
The water should look transparent internally without making the entire ocean transparent to the Windows desktop.

This distinction is critical.

Incorrect solution

Copy
Desktop
    ↓
Transparent blue material
    ↓
Underwater objects
    ↓
Desktop visible through ocean
This would make text, browser windows and desktop icons visible through the aquarium, reducing readability.

Recommended solution

Copy
Desktop background
        │
        │  Visible outside silhouette
        ▼

    ┌───────────────────────┐
    │ Surface highlights    │
    │                       │
    │ Water absorption      │
    │                       │
    │ Fish and coral        │
    │                       │
    │ Opaque water backdrop │
    └───────────────────────┘
The ocean maintains an opaque interior, while shading gives the impression that the user is looking through clear water.

Target output alpha
Pixel region	Desired alpha
Outside the ocean	0.0
Ocean interior	1.0
Fish	1.0
Boat	1.0
Ocean silhouette antialiasing	0.0–1.0
External soft effects	Controlled partial alpha
2.6 Ocean Geometry Specification
Dimensions

Copy
const OCEAN_WIDTH := 4.0
const OCEAN_HEIGHT := 4.0
const OCEAN_DEPTH := 4.0

const SURFACE_HEIGHT := 2.0
const FLOOR_HEIGHT := -2.0
Coordinate diagram

Copy
                       +Y
                        ↑
                        │
               (-2,2,-2)─────────(2,2,-2)
                  /│              /│
                 / │             / │
                /  │            /  │
               ────────────────   │
               │   │           │   │
               │   │     O─────│───│──→ +X
               │   │    /      │   │
               │   ────/───────│───
               │  /   /        │  /
               │ /   /         │ /
               │/   ↓          │/
               ────────────────
                   +Z
Mesh components

Copy
OceanRoot
│
├── SurfaceMesh
│   └── Animated horizontal grid
│
├── BackgroundShell
│   ├── FrontWall
│   ├── BackWall
│   ├── LeftWall
│   ├── RightWall
│   ├── Bottom
│   └── AnimatedTopCap
│
├── BoundaryHighlights
│   ├── VerticalEdges
│   └── SurfaceWaterline
│
├── UnderwaterRoot
│   ├── Terrain
│   ├── Fish
│   ├── Rocks
│   ├── Coral
│   └── Vegetation
│
└── WaterEffects
    ├── Foam
    ├── Bubbles
    └── LightShafts
The background shell must be closed so the ocean remains filled visually when inspected from below.

The animated top cap acts as a far boundary when viewed from the underside. Its face orientation must be complementary to the visible surface shader to prevent overlapping opaque surfaces.

2.7 Procedural Water Surface Generation
Use a regularly subdivided grid generated with ArrayMesh.

Quality settings
Quality	Grid cells	Vertices	Triangles
Low	32 × 32	1,089	2,048
Medium	64 × 64	4,225	8,192
High	96 × 96	9,409	18,432
Ultra	128 × 128	16,641	32,768
For a small desktop window, 64 × 64 or 96 × 96 should be evaluated first.

Surface mesh generation
File:


Copy
res://scripts/ocean/ocean_mesh_builder.gd

Copy
class_name OceanMeshBuilder
extends RefCounted


static func create_surface(
    width: float,
    depth: float,
    height: float,
    resolution: int
) -> ArrayMesh:

    assert(resolution > 0)

    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()

    for z in range(resolution + 1):
        for x in range(resolution + 1):

            var u := float(x) / float(resolution)
            var v := float(z) / float(resolution)

            var px := (u - 0.5) * width
            var pz := (v - 0.5) * depth

            vertices.append(
                Vector3(px, height, pz)
            )

            normals.append(Vector3.UP)

            uvs.append(Vector2(u, v))

    var row_size := resolution + 1

    for z in range(resolution):
        for x in range(resolution):

            var a := z * row_size + x
            var b := a + 1
            var c := a + row_size
            var d := c + 1

            indices.append_array(
                PackedInt32Array([
                    a, b, c,
                    b, d, c
                ])
            )

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)

    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = indices

    var mesh := ArrayMesh.new()

    mesh.add_surface_from_arrays(
        Mesh.PRIMITIVE_TRIANGLES,
        arrays
    )

    return mesh
Godot uses clockwise front-face winding. Validate top-face visibility and normals using a simple back-face-culled test material before adding water shaders.

Generate the mesh once during initialization.

All subsequent wave displacement should happen through vertex shaders.

2.8 Water Boundary Topology
The side walls must connect seamlessly to the animated water surface.

Incorrect implementation

Copy
       Animated surface

      ~~~~~~~    ~~~~~~
             ~~~
      ─────────────────
      │               │
      │ Static wall   │
      │               │
      └───────────────┘
This produces visible cracks or overlapping geometry.

Correct implementation

Copy
      ~~~~~~~    ~~~~~~
      │      ~~~~     │
      │               │
      │ Water volume  │
      │               │
      └───────────────┘
Each side wall must share the surface's horizontal subdivisions.

For a surface with 96 subdivisions:


Copy
Top wall row:     97 vertices
Bottom wall row:  97 vertices
Each wall requires at minimum:


Copy
194 vertices
192 triangles
Additional vertical subdivisions can be introduced for artistic deformation, but are unnecessary for the initial straight-sided volume.

Vertex color displacement mask

Copy
R = 1.0   ●────●────●────●────●  Animated top

          │    │    │    │    │

          │    │    │    │    │

R = 0.0   ●────●────●────●────●  Static bottom
Shader implementation:


Copy
void vertex() {
    float displacement = ocean_wave_height(
        VERTEX.xz,
        simulation_time
    );

    VERTEX.y += displacement * COLOR.r;
}
Mandatory boundary conditions
The surface and wall must use identical:

XZ coordinates.
Wave parameters.
Time values.
Wave functions.
Grid spacing.
Reference water height.
The top cap of the background shell must also receive identical displacement.

2.9 Wave Simulation Mathematics
The recommended first implementation uses layered directional sine waves.

Equation
H
(
x
,
z
,
t
)
=
∑
i
=
1
n
A
i
sin
⁡
(
k
i
(
D
i
⋅
P
)
+
ω
i
t
+
ϕ
i
)

\sin(k_i(D_i\cdot P)+\omega_i t+\phi_i)H(x,z,t)=i=1∑n​Ai​sin(ki​(Di​⋅P)+ωi​t+ϕi​)

Where:

Variable	Meaning
H
H	Final vertical displacement
A
i
Ai​	Wave amplitude
D
i
Di​	Normalized horizontal direction
P
P	Horizontal vertex coordinates
k
i
ki​	Wave number
ω
i
ωi​	Angular speed
t
t	Simulation time
ϕ
i
ϕi​	Phase offset
Wave number:

k
=
2
π
λ
k=λ2π​

Recommended initial wave profile
Layer	Amplitude	Wavelength	Angular speed	Direction
Primary swell	0.070	2.80	1.00	(1.0, 0.3)
Secondary swell	0.040	1.60	1.50	(-0.4, 1.0)
Surface waves	0.020	0.90	1.90	(0.7, -0.8)
Small detail	0.008	0.40	2.80	(0.3, 0.9)
Micro detail	Normal map	—	—	Scrolling UV
Maximum possible combined geometric displacement:

0.070
+
0.040
+
0.020
+
0.008
=
0.138
0.070+0.040+0.020+0.008=0.138

Set mesh culling margins to exceed this value.

For example:


Copy
water_surface.extra_cull_margin = 0.2
Visual layering

Copy
Primary swell:

      ╭────────╮
──────╯        ╰────────

Secondary swell:

   ╭──╮     ╭──╮
───╯  ╰─────╯  ╰────

Small detail:

─╮╭─╮╭─╮╭─╮╭─╮╭─╮╭─

Combined result:

   ╭─╮╭────╮
───╯ ╰╯    ╰─╮╭──────
             ╰╯
The goal is calm, visually pleasing motion rather than stormy ocean simulation.

2.10 Analytical Wave Normals
Recalculating normals with multiple height samples is easy but unnecessarily expensive.

Instead, calculate the derivative of each wave during evaluation.

For a single wave:

h
=
A
sin
⁡
(
θ
)
h=Asin(θ)

θ
=
k
(
D
x
x
+
D
z
z
)
+
ω
t
+
ϕ
θ=k(Dx​x+Dz​z)+ωt+ϕ

The derivatives are:

∂
h
∂
x
=
A
k
D
x
cos
⁡
(
θ
)

=AkD_x\cos(\theta)∂x∂h​=AkDx​cos(θ)

∂
h
∂
z
=
A
k
D
z
cos
⁡
(
θ
)

=AkD_z\cos(\theta)∂z∂h​=AkDz​cos(θ)

The final normal is:

N
=
n
o
r
m
a
l
i
z
e
(
−
H
x
,
1
,
−
H
z
)
N=normalize(−Hx​,1,−Hz​)

Shared wave shader library
File:


Copy
res://shaders/includes/waves.gdshaderinc

Copy
void evaluate_wave(
    vec2 position_xz,
    vec2 direction,
    float amplitude,
    float wavelength,
    float speed,
    float phase_offset,
    float simulation_time,
    inout float height,
    inout vec2 gradient
) {
    vec2 d = normalize(direction);

    float k = 6.28318530718 / max(
        wavelength,
        0.001
    );

    float phase =
        dot(position_xz, d) * k
        + simulation_time * speed
        + phase_offset;

    height += amplitude * sin(phase);

    gradient +=
        amplitude
        * k
        * d
        * cos(phase);
}


void evaluate_ocean(
    vec2 position_xz,
    float simulation_time,
    out float height,
    out vec3 surface_normal
) {
    height = 0.0;

    vec2 gradient = vec2(0.0);

    evaluate_wave(
        position_xz,
        vec2(1.0, 0.3),
        0.070,
        2.8,
        1.0,
        0.0,
        simulation_time,
        height,
        gradient
    );

    evaluate_wave(
        position_xz,
        vec2(-0.4, 1.0),
        0.040,
        1.6,
        1.5,
        1.2,
        simulation_time,
        height,
        gradient
    );

    evaluate_wave(
        position_xz,
        vec2(0.7, -0.8),
        0.020,
        0.9,
        1.9,
        2.1,
        simulation_time,
        height,
        gradient
    );

    surface_normal = normalize(
        vec3(
            -gradient.x,
            1.0,
            -gradient.y
        )
    );
}


float ocean_wave_height(
    vec2 position_xz,
    float simulation_time
) {
    float height;
    vec3 surface_normal;

    evaluate_ocean(
        position_xz,
        simulation_time,
        height,
        surface_normal
    );

    return height;
}
The optional fourth geometric wave is not enabled in this initial three-wave implementation.

2.11 CPU and GPU Time Synchronization
The CPU handles boat buoyancy and interactions.

The GPU handles water geometry deformation.

These two systems must evaluate the same wave state.

Incorrect architecture

Copy
CPU Boat:
    Time.get_ticks_msec()

GPU Water:
    TIME

Two independently evaluated clocks
This can produce a boat that gradually separates from the visible water surface.

Correct architecture

Copy
flowchart TD
    A[OceanSimulationClock] --> B[Simulation Time]
    B --> C[CPU Wave Sampler]
    B --> D[GPU Water Surface]
    B --> E[GPU Water Walls]
    B --> F[Foam Shader]
    B --> G[Caustics]
    C --> H[Boat Buoyancy]
Controller example

Copy
class_name OceanSimulationClock
extends Node

@export var time_scale := 1.0

var simulation_time := 0.0

var simulation_paused := false


func _process(delta: float) -> void:
    if simulation_paused:
        return

    simulation_time += delta * time_scale

    RenderingServer.global_shader_parameter_set(
        "ocean_time",
        simulation_time
    )
Register ocean_time as a global shader parameter in Godot before using it.

In shaders:


Copy
global uniform float ocean_time;
For long-running desktop sessions, use bounded, individually wrapped wave phases in the production implementation to avoid floating-point precision degradation. A simple arbitrary reset of the shared clock may create visible jumps.

2.12 Water Optical Depth
This is one of the most important techniques for making the water look convincing.

There are two different types of depth.

A. Vertical depth
How far an object is below the water surface.


Copy
~~~~~~~~~~~~~~~~~~~~~~~~
          │
          │ Vertical depth
          │
          🐟
B. Optical depth
How far the camera looks through water before reaching an object.


Copy
Camera
   ●
    ╲
     ╲
      ╲ Water boundary
       ╲│
        ╲
         ╲ Optical distance
          ╲
           🐟
These two values should not be treated as the same thing.

Depth type	Visual purpose
Vertical depth	Sunlight attenuation and ambient darkness
Optical distance	Water color absorption and visibility
Camera distance	Perspective and conventional depth testing
For this project, vertical depth and optical distance should both influence the final shading.

2.13 Ocean-Local Coordinate Conversion
All underwater calculations must behave correctly when the entire ocean rotates.

A fish's object-local vertex coordinates are not ocean-local coordinates.

Transformation chain

Copy
Fish Model Space
        ↓ MODEL_MATRIX
World Space
        ↓ world_to_ocean
Ocean Local Space
CPU side

Copy
func update_ocean_transform(
    ocean_root: Node3D
) -> void:

    var inverse_transform := (
        ocean_root.global_transform.affine_inverse()
    )

    RenderingServer.global_shader_parameter_set(
        "world_to_ocean",
        inverse_transform
    )
The global shader parameter should be configured as a matching transform type.

Shader side

Copy
global uniform mat4 world_to_ocean;

varying vec3 ocean_position;


void vertex() {
    vec3 world_position = (
        MODEL_MATRIX
        * vec4(VERTEX, 1.0)
    ).xyz;

    ocean_position = (
        world_to_ocean
        * vec4(world_position, 1.0)
    ).xyz;
}
Important rule
When transforming a position:


Copy
vec4(position, 1.0)
When transforming a direction:


Copy
vec4(direction, 0.0)
Translation should affect positions but not directions.

Keep the ocean root at unit scale to simplify distance calculations.

2.14 Ray-Box Intersection
Because the ocean is a known finite box, optical thickness can be calculated analytically.

This avoids expensive volumetric ray marching.

Concept

Copy
Camera
   ●
    ╲
     ╲
      A───────────────┐
      │╲              │
      │ ╲             │
      │  ╲            │
      │   B 🐠        │
      │    ╲          │
      │     ╲         │
      └──────C────────┘

A = Water entry point
B = Visible underwater object
C = Water exit point

Required optical distance = AB
For a known underwater fragment, calculate the ray from the fragment toward the camera until it reaches the water boundary.

Shader implementation
File:


Copy
res://shaders/includes/water_optics.gdshaderinc

Copy
float distance_to_water_boundary(
    vec3 position,
    vec3 direction,
    vec3 box_min,
    vec3 box_max
) {
    float distance_to_exit = 100000.0;

    if (abs(direction.x) > 0.00001) {
        float boundary_x = direction.x > 0.0
            ? box_max.x
            : box_min.x;

        float tx = (
            boundary_x - position.x
        ) / direction.x;

        distance_to_exit = min(
            distance_to_exit,
            tx
        );
    }

    if (abs(direction.y) > 0.00001) {
        float boundary_y = direction.y > 0.0
            ? box_max.y
            : box_min.y;

        float ty = (
            boundary_y - position.y
        ) / direction.y;

        distance_to_exit = min(
            distance_to_exit,
            ty
        );
    }

    if (abs(direction.z) > 0.00001) {
        float boundary_z = direction.z > 0.0
            ? box_max.z
            : box_min.z;

        float tz = (
            boundary_z - position.z
        ) / direction.z;

        distance_to_exit = min(
            distance_to_exit,
            tz
        );
    }

    return max(distance_to_exit, 0.0);
}
This implementation assumes:

The starting fragment is inside the reference ocean box.
The direction is normalized.
The ocean root is not scaled.
The camera is outside the ocean.
The surface is approximated using a flat upper boundary.
The last limitation can be refined later for fragments close to the animated surface.

Camera direction conversion
Inside a spatial fragment shader, VIEW represents the direction from the fragment toward the camera in view space.


Copy
vec3 world_view_direction = (
    INV_VIEW_MATRIX
    * vec4(VIEW, 0.0)
).xyz;

vec3 ocean_view_direction = normalize(
    (
        world_to_ocean
        * vec4(world_view_direction, 0.0)
    ).xyz
);
Using the engine's view vector avoids incorrectly treating an orthographic camera as a perspective camera.

2.15 Beer-Lambert Water Absorption
Water absorbs different wavelengths of light at different rates.

Red light generally attenuates more quickly than blue light in clear ocean water.

For this stylized application, approximate that effect with three independently adjustable absorption coefficients.

Formula
T
=
e
−
σ
d
T=e−σd

Where:

T
T = transmission.
σ
σ = absorption coefficient.
d
d = optical distance.
Example configuration

Copy
vec3 absorption = vec3(
    0.75,
    0.28,
    0.16
);
Example transmission values
Water distance	Red	Green	Blue
0.0	100%	100%	100%
0.5	69%	87%	92%
1.0	47%	76%	85%
2.0	22%	57%	73%
3.0	11%	43%	62%
4.0	5%	33%	53%
These values are artistic starting points for a four-unit water volume, not physically calibrated measurements.

Final underwater color
C
f
i
n
a
l
=
C
o
b
j
e
c
t
T
+
C
w
a
t
e
r
(
1
−
T
)
Cfinal​=Cobject​T+Cwater​(1−T)

Shader function

Copy
vec3 apply_water_absorption(
    vec3 object_color,
    vec3 water_color,
    vec3 absorption,
    float optical_distance
) {
    vec3 transmission = exp(
        -absorption * max(
            optical_distance,
            0.0
        )
    );

    return object_color * transmission
        + water_color * (
            vec3(1.0) - transmission
        );
}
The second term is an artistic approximation of underwater scattering.

2.16 Vertical Depth Color Gradient
Water near the surface should have a lighter turquoise appearance.

Water near the seabed should have deeper blue coloration.

Suggested palette
Depth	Color	Hex
0%	Light cyan	#78EFE1
20%	Turquoise	#38CEE0
50%	Tropical ocean	#168DB7
75%	Deep ocean	#17619A
100%	Abyss blue	#103B66
Depth calculation

Copy
float calculate_vertical_depth(
    float position_y,
    float surface_y,
    float floor_y
) {
    return clamp(
        (surface_y - position_y)
        / max(surface_y - floor_y, 0.001),
        0.0,
        1.0
    );
}
Three-color gradient

Copy
vec3 calculate_water_color(
    float depth,
    vec3 shallow_color,
    vec3 middle_color,
    vec3 deep_color
) {
    vec3 upper_color = mix(
        shallow_color,
        middle_color,
        smoothstep(0.0, 0.55, depth)
    );

    return mix(
        upper_color,
        deep_color,
        smoothstep(0.45, 1.0, depth)
    );
}
For production, this can be replaced with an artist-editable gradient texture using Godot's GradientTexture1D.

That would allow a technical artist to adjust the depth coloration without modifying shader code.

2.17 Underwater Material Prototype
The following shader combines the major underwater techniques into a single test material.

It is intended for validating the rendering model on placeholder fish, rocks and terrain.

File:


Copy
res://shaders/underwater/underwater_test.gdshader

Copy
shader_type spatial;

render_mode unshaded;

#include "res://shaders/includes/water_optics.gdshaderinc"

global uniform mat4 world_to_ocean;

uniform vec3 base_color : source_color =
    vec3(1.0, 0.55, 0.2);

uniform vec3 shallow_color : source_color =
    vec3(0.25, 0.85, 0.85);

uniform vec3 deep_color : source_color =
    vec3(0.05, 0.22, 0.45);

uniform vec3 absorption =
    vec3(0.75, 0.28, 0.16);

uniform vec3 bounds_min =
    vec3(-2.0, -2.0, -2.0);

uniform vec3 bounds_max =
    vec3(2.0, 2.0, 2.0);

varying vec3 ocean_position;


void vertex() {
    vec3 world_position = (
        MODEL_MATRIX
        * vec4(VERTEX, 1.0)
    ).xyz;

    ocean_position = (
        world_to_ocean
        * vec4(world_position, 1.0)
    ).xyz;
}


void fragment() {
    vec3 world_view_direction = (
        INV_VIEW_MATRIX
        * vec4(VIEW, 0.0)
    ).xyz;

    vec3 ocean_view_direction = normalize(
        (
            world_to_ocean
            * vec4(world_view_direction, 0.0)
        ).xyz
    );

    float optical_distance =
        distance_to_water_boundary(
            ocean_position,
            ocean_view_direction,
            bounds_min,
            bounds_max
        );

    float vertical_depth = clamp(
        (bounds_max.y - ocean_position.y)
        / (bounds_max.y - bounds_min.y),
        0.0,
        1.0
    );

    vec3 water_color = mix(
        shallow_color,
        deep_color,
        smoothstep(
            0.0,
            1.0,
            vertical_depth
        )
    );

    float ambient_brightness = mix(
        1.0,
        0.55,
        vertical_depth
    );

    vec3 lit_object = (
        base_color * ambient_brightness
    );

    vec3 transmission = exp(
        -absorption * optical_distance
    );

    vec3 final_color =
        lit_object * transmission
        + water_color * (
            vec3(1.0) - transmission
        );

    ALBEDO = final_color;
}
Why use unshaded initially?
Because it provides complete control over the output color.

This makes it easier to validate:

Ocean coordinate conversion.
Optical distance.
Water absorption.
Depth gradient.
Camera rotation.
Once these calculations are verified, introduce stylized lighting, shadows, texture sampling and caustics.

Do not try to implement all rendering features simultaneously.

2.18 Water Surface Shading
The water surface requires a different shading model from underwater objects.

Surface shading components

Copy
Water Surface
│
├── Geometric displacement
├── Analytical wave normals
├── Secondary normal maps
├── Fresnel reflection
├── Stylized sky reflection
├── Specular highlights
├── Foam
├── Edge highlights
└── Optional refraction
Fresnel reflection
Water surfaces become more reflective at grazing angles.

Use Schlick's approximation.

F
=
F
0
+
(
1
−
F
0
)
(
1
−
N
⋅
V
)
5
F=F0​+(1−F0​)(1−N⋅V)5

For physically inspired water:

F
0
≈
0.02
F0​≈0.02

For stylized water, a stronger value may improve readability.


Copy
float calculate_fresnel(
    vec3 normal,
    vec3 view_direction,
    float base_reflection
) {
    float facing = clamp(
        dot(
            normalize(normal),
            normalize(view_direction)
        ),
        0.0,
        1.0
    );

    return base_reflection
        + (1.0 - base_reflection)
        * pow(1.0 - facing, 5.0);
}
Prototype surface shader

Copy
shader_type spatial;

render_mode unshaded, cull_back;

#include "res://shaders/includes/waves.gdshaderinc"

global uniform float ocean_time;

uniform vec3 surface_color : source_color =
    vec3(0.18, 0.80, 0.82);

uniform vec3 reflection_color : source_color =
    vec3(0.82, 0.98, 1.0);

uniform float base_reflection :
    hint_range(0.0, 1.0) = 0.06;

uniform float minimum_opacity :
    hint_range(0.0, 1.0) = 0.12;


void vertex() {
    float wave_height;
    vec3 wave_normal;

    evaluate_ocean(
        VERTEX.xz,
        ocean_time,
        wave_height,
        wave_normal
    );

    VERTEX.y += wave_height;

    NORMAL = wave_normal;
}


void fragment() {
    float facing = clamp(
        dot(
            normalize(NORMAL),
            normalize(VIEW)
        ),
        0.0,
        1.0
    );

    float fresnel = base_reflection
        + (1.0 - base_reflection)
        * pow(1.0 - facing, 5.0);

    ALBEDO = mix(
        surface_color,
        reflection_color,
        fresnel
    );

    ALPHA = mix(
        minimum_opacity,
        0.85,
        fresnel
    );
}
The opaque underwater scene and far-boundary shell remain behind this transparent surface.

The surface material adds reflection and coloration rather than being solely responsible for the ocean's opacity.

2.19 Water Refraction
Refraction is optional for the MVP.

It should only be added after the underwater appearance has been validated.

Recommended technique
Use screen-space UV distortion based on water surface normals.


Copy
uniform sampler2D screen_texture :
    hint_screen_texture,
    repeat_disable,
    filter_linear_mipmap;
Distortion calculation:


Copy
vec2 distortion =
    NORMAL.xy * refraction_strength;

vec2 refracted_uv =
    SCREEN_UV + distortion;
Sample the opaque scene:


Copy
vec3 refracted_color = textureLod(
    screen_texture,
    refracted_uv,
    0.0
).rgb;
Important problem
Distorted UV coordinates near the ocean silhouette may sample transparent desktop pixels or unrelated objects such as the boat.

This can create:

Black edges.
Transparent holes.
Background contamination.
Incorrect object distortion.
Required mitigation
Fade distortion near the water boundary.
Reject invalid scene samples.
Use an ocean coverage mask if necessary.
Limit distortion intensity.
Fall back to undistorted scene color.
Recommended values
Quality	Refraction strength
Low Power	Disabled
Ambient	Disabled
Interactive	0.002–0.005
Showcase	0.005–0.012
These values represent normalized screen UV displacement.

Refraction should be subtle enough that it does not reduce fish readability.

2.20 Underwater Caustics
Caustics are one of the highest visual-return effects for this project.

Real-world phenomenon
Sunlight passes through an irregular water surface and concentrates on underwater surfaces.


Copy
      Sunlight
     ↓  ↓  ↓  ↓

    ~~~~╲~~╱~~~~
         ╲╱
         ╱╲
        ╱  ╲

    ═══╧════╧═══
       Seabed
Instead of simulating actual light transport, project an animated texture through ocean-local space.

Texture specification
Property	Requirement
Format	Grayscale
Resolution	512 or 1024
Seamless	Yes
Mipmaps	Yes
Repeat	Yes
Color space	Linear data
Pattern	Soft cellular caustics
Caustic shader library

Copy
float get_caustics(
    sampler2D caustic_map,
    vec3 ocean_position,
    float ocean_time,
    float scale
) {
    vec2 uv = ocean_position.xz * scale;

    vec2 offset_a = vec2(
        ocean_time * 0.035,
        ocean_time * 0.018
    );

    vec2 offset_b = vec2(
        -ocean_time * 0.024,
        ocean_time * 0.030
    );

    float caustic_a = texture(
        caustic_map,
        uv + offset_a
    ).r;

    float caustic_b = texture(
        caustic_map,
        uv * 1.31 + offset_b
    ).r;

    float pattern = caustic_a * caustic_b;

    return smoothstep(
        0.18,
        0.75,
        pattern
    );
}
Apply caustics to objects

Copy
float normal_mask = max(
    dot(
        ocean_normal,
        vec3(0.0, 1.0, 0.0)
    ),
    0.0
);

float depth_mask = exp(
    -vertical_depth * 1.5
);

float caustic_lighting =
    caustics
    * normal_mask
    * depth_mask
    * caustic_intensity;

object_color +=
    caustic_color
    * caustic_lighting;
The caustic contribution should be applied before final water absorption.

Otherwise, distant underwater objects may appear unnaturally bright.

2.21 Ocean Background Shell
The background shell is the geometry that prevents the desktop from showing through the ocean.

Concept

Copy
Camera
   ●
    ╲
     ╲
      ┌────────────────┐
      │                │
      │     Fish       │
      │       🐟       │
      │                │
      └════════════════┘
       Opaque far wall
The near wall should not obstruct the fish.

The far wall provides the final background.

Implementation strategy
Create a closed, outward-wound water volume mesh.

Render only its back faces.


Copy
shader_type spatial;

render_mode unshaded, cull_front;
This allows the camera to see through the nearest boundary and render the opposite boundary.

Background shader concept

Copy
shader_type spatial;

render_mode unshaded, cull_front;

uniform vec3 shallow_color : source_color =
    vec3(0.22, 0.78, 0.85);

uniform vec3 deep_color : source_color =
    vec3(0.04, 0.20, 0.42);

varying float local_height;


void vertex() {
    local_height = VERTEX.y;
}


void fragment() {
    float depth = clamp(
        (2.0 - local_height) / 4.0,
        0.0,
        1.0
    );

    ALBEDO = mix(
        shallow_color,
        deep_color,
        smoothstep(0.0, 1.0, depth)
    );
}
This simple version assumes the mesh is authored directly in ocean-local coordinates. The production version must add the same wave deformation as the surface and walls.

Do not write to ALPHA in this material.

The shell must remain in the opaque render pass.

2.22 Shared Shader Architecture
Avoid implementing the same mathematical functions independently in multiple materials.


Copy
shaders/
│
├── includes/
│   ├── ocean_globals.gdshaderinc
│   ├── ocean_space.gdshaderinc
│   ├── waves.gdshaderinc
│   ├── water_optics.gdshaderinc
│   ├── underwater.gdshaderinc
│   ├── caustics.gdshaderinc
│   ├── stylized_light.gdshaderinc
│   └── noise.gdshaderinc
│
├── water/
│   ├── water_surface.gdshader
│   ├── water_background.gdshader
│   ├── water_boundary.gdshader
│   ├── water_foam.gdshader
│   └── water_refraction.gdshader
│
├── underwater/
│   ├── underwater_rock.gdshader
│   ├── underwater_sand.gdshader
│   ├── underwater_fish.gdshader
│   ├── underwater_coral.gdshader
│   └── underwater_vegetation.gdshader
│
└── effects/
    ├── bubble.gdshader
    ├── plankton.gdshader
    ├── light_shaft.gdshader
    └── sparkle.gdshader
Shader dependency graph

Copy
flowchart TD
    A[Ocean Globals] --> B[Ocean Space]
    A --> C[Wave Functions]
    A --> D[Caustics]

    B --> E[Water Optics]
    E --> F[Underwater Shading]
    D --> F

    C --> G[Water Surface]
    C --> H[Water Boundary]
    C --> I[Water Background]

    F --> J[Fish Material]
    F --> K[Coral Material]
    F --> L[Sand Material]
    F --> M[Rock Material]
    F --> N[Vegetation Material]
2.23 Global Shader Parameters
For the single-ocean MVP, register these parameters in Godot's global shader parameter settings.

Parameter	Type	Updated by	Frequency
ocean_time	float	SimulationClock	Every frame
world_to_ocean	mat4	OceanController	Transform changes
ocean_bounds_min	vec3	OceanConfiguration	Configuration changes
ocean_bounds_max	vec3	OceanConfiguration	Configuration changes
ocean_shallow_color	vec3	OceanStyle	Style changes
ocean_deep_color	vec3	OceanStyle	Style changes
ocean_absorption	vec3	OceanStyle	Style changes
ocean_light_direction	vec3	LightingController	Lighting changes
ocean_caustic_strength	float	OceanStyle	Style changes
ocean_ambient_strength	float	LightingController	Lighting changes
If independent ocean instances are introduced later, move ocean-specific global values into per-ocean material configurations.

2.24 Shader Debug Modes
Each complex shader should provide development visualization modes.


Copy
uniform int debug_mode = 0;
Mode	Visualization
0	Final result
1	Ocean-local position
2	Surface normal
3	Vertical depth
4	Optical distance
5	Transmission
6	Caustics
7	Wave height
8	Fresnel
9	Water absorption
10	Boundary mask
Example implementation

Copy
if (debug_mode == 1) {
    ALBEDO =
        (ocean_position - bounds_min)
        / (bounds_max - bounds_min);
}

if (debug_mode == 2) {
    ALBEDO = normalize(NORMAL) * 0.5 + 0.5;
}

if (debug_mode == 3) {
    ALBEDO = vec3(vertical_depth);
}

if (debug_mode == 4) {
    ALBEDO = vec3(
        clamp(optical_distance / 6.93, 0.0, 1.0)
    );
}

if (debug_mode == 5) {
    ALBEDO = transmission;
}
The optical distance debug scale uses the approximate diagonal of a four-unit cube.

These debug outputs allow technical artists to isolate mathematical problems without guessing based on the final rendered image.

2.25 Water Rendering Performance Budget
Initial targets for a 600 × 600 desktop window.

Component	GPU time target
Water surface	< 0.5 ms
Background shell	< 0.3 ms
Underwater shading	< 1.0 ms
Caustics	< 0.5 ms incremental
Fish rendering	< 0.5 ms
Environment	< 1.0 ms
Particles	< 0.5 ms
Optional refraction	< 1.0 ms incremental
Other rendering overhead	< 1.0 ms
These are proposed incremental budgets on reference hardware, not benchmark results. Some effects share the same draw calls and must be measured through feature comparisons.

The ambient renderer should ideally complete rendering substantially faster than the 33.3 ms available at 30 FPS.

The objective is not simply maintaining 30 FPS; it is minimizing GPU work while waiting for the next frame.

2.26 Water Rendering Development Stages
Implement rendering in this exact order.

Stage	Implementation	Validation
W01	Static cube geometry	Correct winding and positioning
W02	Inward-facing background shell	Interior is opaque
W03	Colored underwater test objects	Objects visible through near boundary
W04	Ocean-local conversion	Stable under rotation
W05	Vertical depth	Correct depth gradient
W06	Optical distance	Correct viewing-distance attenuation
W07	Water absorption	Convincing underwater appearance
W08	Surface grid	Correct topology
W09	Wave displacement	Stable animation
W10	Animated side boundaries	No cracks
W11	Surface normals	Correct wave highlights
W12	Fresnel shading	Readable water surface
W13	Caustics	Stable projected lighting
W14	Boat buoyancy	CPU/GPU waves synchronized
W15	Foam	Controlled additional details
W16	Refraction	No silhouette contamination
W17	Performance profiling	Meets selected hardware targets
Do not introduce advanced effects before the underlying geometry and optical calculations have been verified.