Ocean Cube — Desktop Integration Technical Specification
Version: 1.0
Engine: Godot 4.x
Target OS: Windows 10 / 11
Implementation: GDScript, optional C++ GDExtension
Priority: P0 — Technical feasibility

1.1 Objective
The application must behave like an interactive 3D object sitting directly on the user's desktop, rather than a conventional game running inside a rectangular window.

The operating system desktop, applications, icons and other windows should remain visible and usable around the ocean.

Expected result

Copy
┌────────────────────────────────────────────────────────────┐
│ Desktop                                                    │
│                                                            │
│   📁 Projects       ┌───────────────────────┐              │
│                    │ Browser / Application │              │
│   📁 Documents      │                       │              │
│                    │                       │              │
│                    │                       │      ⛵       │
│                    │                       │   ╱~~~~~~~╲   │
│                    └───────────────────────┘  │ 🐟  🐠 │  │
│                                              │ 🌿 🪸  │  │
│                                               ╲_______╱   │
│                                                            │
├────────────────────────────────────────────────────────────┤
│ Windows Taskbar                                            │
└────────────────────────────────────────────────────────────┘
The player should perceive the ocean as an independent desktop object.

There should be:

No title bar.
No conventional window border.
No opaque rectangular background.
No visible rectangular shadow.
No permanent UI.
No unnecessary interception of desktop input.
1.2 Technical Architecture

Copy
flowchart TD
    A[Windows Desktop] --> B[Godot Native Window]
    B --> C[Transparent Viewport]
    C --> D[3D Diorama Rendering]

    E[DesktopWindowController] --> B
    F[MouseRegionController] --> B
    G[InteractionController] --> H[DioramaPivot]
    H --> D

    I[Camera3D] --> F
    H --> F

    J[SettingsManager] --> E
    K[PerformanceController] --> C
System responsibilities
System	Responsibility
DesktopWindowController	Window creation, positioning, sizing
MouseRegionController	Determine interactive screen region
InteractionController	Route mouse operations
RotationController	Rotate the diorama
WindowDragController	Move native operating system window
SettingsManager	Save and restore preferences
PerformanceController	Control rendering activity
PlatformController	Optional native Windows integration
These systems must remain independent from the ocean simulation.

The desktop application framework should also be reusable for future miniature worlds.

1.3 Window Rendering Strategy
There are three potential approaches.

Approach	Advantages	Disadvantages	Recommendation
Fullscreen transparent window	Easy screen positioning	High rendering cost, input complications	Avoid
Small transparent window	Efficient, simple, native positioning	Requires dynamic input region	Recommended
Native Windows compositor integration	Greater control	Native development complexity	Advanced fallback
Selected approach
Use a small transparent application window that tightly encloses the entire diorama.


Copy
          Actual application window
        ┌────────────────────────────┐
        │                            │
        │          ⛵                │
        │       __________           │
        │      /         /│          │
        │     /_________/ │          │
        │     │         │ │          │
        │     │  🐟 🐠   │ │          │
        │     │         │ /          │
        │     │_________│/           │
        │                            │
        └────────────────────────────┘

        Outside ocean:
            Transparent
            Mouse passthrough

        Inside ocean:
            Rendered
            Interactive
Window sizes
Preset	Resolution	Typical use
Tiny	250 × 250	Small laptop desktop
Small	350 × 350	Background companion
Default	500 × 500	Normal usage
Medium	600 × 600	Interactive usage
Large	800 × 800	Inspection
Showcase	1024 × 1024	Presentation
The maximum supported size must also account for the current monitor's usable area.

1.4 Godot Project Configuration
Configure project.godot using these initial settings.


Copy
config_version=5

[application]

config/name="Ocean Cube"
run/main_scene="res://scenes/main/main.tscn"
run/max_fps=30

[display]

window/size/viewport_width=600
window/size/viewport_height=600
window/size/borderless=true
window/size/transparent=true
window/per_pixel_transparency/allowed=true

[rendering]

renderer/rendering_method="forward_plus"
environment/defaults/default_clear_color=Color(0, 0, 0, 0)
Additionally, configure the root viewport at runtime:


Copy
get_window().transparent_bg = true
The exact settings should be verified against the pinned Godot release.

Important distinction
There are three different transparency mechanisms involved:

Layer	Purpose
Operating system transparency	Allow other applications to remain visible behind the window
Viewport transparency	Preserve an alpha channel in the rendered output
Material transparency	Control visual transparency of individual 3D surfaces
Enabling only material transparency will not produce a transparent desktop application.

All relevant layers must be configured correctly.

1.5 Scene Structure

Copy
Main (Node)
│
├── DesktopSystem (Node)
│   ├── DesktopWindowController (Node)
│   ├── MouseRegionController (Node)
│   ├── WindowDragController (Node)
│   └── PlatformController (Node)
│
├── InteractionSystem (Node)
│   ├── InteractionController (Node)
│   ├── RotationController (Node)
│   └── SelectionController (Node)
│
├── PerformanceController (Node)
│
├── World (Node3D)
│   ├── DioramaPivot (Node3D)
│   │   └── OceanRoot (Node3D)
│   │
│   ├── Camera3D
│   └── WorldEnvironment
│
└── Interface (CanvasLayer)
    ├── ContextMenu
    ├── SettingsPanel
    └── DebugOverlay
1.6 Desktop Window Controller
File:


Copy
res://scripts/desktop/desktop_window_controller.gd
Public interface
Function	Description
initialize_window()	Configure the operating system window
set_window_size()	Change desktop footprint
set_always_on_top()	Toggle topmost behavior
move_to_corner()	Align window with monitor corner
begin_drag()	Start native window movement
restore_window()	Restore saved configuration
validate_position()	Prevent offscreen placement
Prototype implementation

Copy
class_name DesktopWindowController
extends Node

@export var initial_size := 600
@export var minimum_size := 250
@export var maximum_size := 1024
@export var desktop_margin := 32
@export var always_on_top := true

var window: Window


func _ready() -> void:
    window = get_window()
    initialize_window()


func initialize_window() -> void:
    window.borderless = true
    window.transparent = true
    window.transparent_bg = true
    window.always_on_top = always_on_top

    window.min_size = Vector2i(
        minimum_size,
        minimum_size
    )

    window.max_size = Vector2i(
        maximum_size,
        maximum_size
    )

    window.size = Vector2i(
        initial_size,
        initial_size
    )

    move_to_corner()


func move_to_corner() -> void:
    var screen_id := DisplayServer.window_get_current_screen()

    var usable_area := DisplayServer.screen_get_usable_rect(
        screen_id
    )

    var margin := Vector2i(
        desktop_margin,
        desktop_margin
    )

    window.position = (
        usable_area.end
        - window.size
        - margin
    )


func set_window_size(requested_size: int) -> void:
    var new_size := clampi(
        requested_size,
        minimum_size,
        maximum_size
    )

    var previous_center := (
        window.position
        + window.size / 2
    )

    window.size = Vector2i(
        new_size,
        new_size
    )

    window.position = (
        previous_center
        - window.size / 2
    )

    validate_position()


func validate_position() -> void:
    var screen_id := DisplayServer.window_get_current_screen()

    var area := DisplayServer.screen_get_usable_rect(
        screen_id
    )

    var maximum_position := area.end - window.size

    var new_position := window.position

    new_position.x = clampi(
        new_position.x,
        area.position.x,
        maxi(area.position.x, maximum_position.x)
    )

    new_position.y = clampi(
        new_position.y,
        area.position.y,
        maxi(area.position.y, maximum_position.y)
    )

    window.position = new_position


func begin_drag() -> void:
    window.start_drag()


func set_always_on_top(enabled: bool) -> void:
    always_on_top = enabled
    window.always_on_top = enabled
This is a prototype for a window that fits within the selected display. Production code should also reduce the maximum permitted size on smaller displays and handle mixed-DPI monitor changes.

1.7 Dynamic Mouse Passthrough
This is one of the most important technical features of the entire project.

A transparent window does not necessarily mean that the transparent regions allow mouse clicks to reach underlying applications.

Without a proper mouse region, the invisible area around the ocean can block desktop interaction.

Incorrect behavior

Copy
┌──────────────────────────────┐
│ X X X X X X X X X X X X X X  │
│ X X X X X X X X X X X X X X  │
│ X X X  __________   X X X X  │
│ X X X /          /│ X X X X  │
│ X X  /__________/ │ X X X X  │
│ X X  │          │ │ X X X X  │
│ X X  │  OCEAN   │ │ X X X X  │
│ X X  │__________│/  X X X X  │
│ X X X X X X X X X X X X X X  │
└──────────────────────────────┘

X = Invisible mouse-blocking region
Correct behavior

Copy
┌──────────────────────────────┐
│                              │
│                              │
│        __________            │
│       /##########/│          │
│      /##########/ │          │
│      │##########│ │          │
│      │##OCEAN###│ │          │
│      │##########│/           │
│                              │
└──────────────────────────────┘

# = Interactive region

Blank = Desktop remains usable
Selected technique
Use a dynamically projected convex hull.

Relevant Godot APIs:


Copy
Camera3D.unproject_position()

Geometry2D.convex_hull()

DisplayServer.window_set_mouse_passthrough()
Algorithm

Copy
flowchart TD
    A[Ocean Local Bounding Points] --> B[Transform to World Space]
    B --> C[Project Through Camera]
    C --> D[Generate 2D Points]
    D --> E[Calculate Convex Hull]
    E --> F[Expand Interaction Margin]
    F --> G[Include Menu and Effects Bounds]
    G --> H[Apply Window Input Polygon]
Step 1 — Define ocean bounds
For a four-unit ocean:


Copy
var ocean_minimum := Vector3(
    -2.0,
    -2.0,
    -2.0
)

var ocean_maximum := Vector3(
    2.0,
    2.0,
    2.0
)
The upper bound must be expanded to include maximum wave displacement.


Copy
var wave_margin := 0.15
Additional bounding points must represent:

Boat mast.
Boat hull.
Maximum boat movement.
Surface foam.
Decorative particles.
External highlights.
Step 2 — Project 3D bounds

Copy
func project_bounds(
    bounds: AABB,
    root: Node3D,
    camera: Camera3D
) -> PackedVector2Array:

    var points := PackedVector2Array()

    for i in range(8):
        var local_point := bounds.get_endpoint(i)

        var world_point := root.to_global(
            local_point
        )

        if camera.is_position_behind(world_point):
            continue

        var screen_point := camera.unproject_position(
            world_point
        )

        points.append(screen_point)

    return points
Step 3 — Generate convex hull

Copy
func make_interaction_polygon(
    points: PackedVector2Array
) -> PackedVector2Array:

    if points.size() < 3:
        return PackedVector2Array()

    var hull := Geometry2D.convex_hull(points)

    if (
        hull.size() > 1
        and hull[0].is_equal_approx(hull[-1])
    ):
        hull.remove_at(hull.size() - 1)

    return hull
Step 4 — Add interaction margin
A small margin prevents clipping and makes the ocean easier to select.


Copy
func expand_polygon(
    polygon: PackedVector2Array,
    margin: float
) -> PackedVector2Array:

    var expanded := Geometry2D.offset_polygon(
        polygon,
        margin,
        Geometry2D.JOIN_ROUND
    )

    if expanded.is_empty():
        return polygon

    return expanded[0]
Step 5 — Apply polygon

Copy
func apply_interaction_polygon(
    polygon: PackedVector2Array
) -> void:

    if polygon.size() < 3:
        return

    DisplayServer.window_set_mouse_passthrough(
        polygon,
        get_window().get_window_id()
    )
Step 6 — Update conditions
Do not automatically rebuild the interaction polygon every frame.

Recalculate when:

The ocean rotates.
The camera zoom changes.
The window resizes.
A menu opens.
The visible object's bounds change.
An external visual effect becomes active.
The display scale changes.
During rotation, update once per rendered frame.

During idle operation, use conservative bounds that account for normal wave and boat animation.

Important Windows limitation
On Windows, the passthrough polygon can also affect the visible drawing region of the window.

This means a polygon that is too small may visually clip the ocean.

Therefore:

Always include the complete rendered silhouette.
Include antialiasing margins.
Include menu regions.
Do not use the exact static cube bounds without accounting for animation.
Convert viewport coordinates to native window coordinates when content scaling is active.
The initial prototype should use a one-to-one viewport and window coordinate mapping.

1.8 Interaction State Machine
Mouse interaction should be handled by a centralized state machine.


Copy
stateDiagram-v2
    [*] --> Idle

    Idle --> PendingClick: Left Press
    PendingClick --> Rotating: Drag Threshold
    PendingClick --> Selecting: Release

    Selecting --> Idle

    Rotating --> Inertia: Release
    Inertia --> Idle: Velocity Near Zero

    Idle --> MovingWindow: Middle Press
    MovingWindow --> Idle: Drag Finished

    Idle --> MenuOpen: Right Press
    MenuOpen --> Idle: Close Menu

    Idle --> Locked: Lock Enabled
    Locked --> Idle: Unlock
Input priority
Settings interface.
Context menu.
Native window movement.
Diorama rotation.
Object selection.
Ambient interaction.
Only one system should consume a conflicting mouse action.

Default input configuration
Action	Input	Behavior
Rotate	Left drag	Rotate entire ocean
Select	Left click	Select fish or boat
Reset	Double-click	Return to default orientation
Move window	Middle drag	Reposition desktop object
Resize window	Mouse wheel	Change desktop footprint
Zoom	Ctrl + wheel	Inspect ocean
Menu	Right click	Open settings
Close menu	Escape	Restore interaction
Lock	Context menu	Prevent accidental interaction
1.9 Desktop Operating Modes
The application should support different user preferences.

Mode	Input behavior	Rendering
Interactive	Fully interactive	60 FPS target
Ambient	Interactive when clicked	24–30 FPS
Locked	Rotation and movement disabled	15–30 FPS
Click-through	Ignore mouse input	15–30 FPS
Low Power	Minimal animation	12–15 FPS
Hidden	No visible rendering	Minimal processing
Full click-through mode
Where supported:


Copy
get_window().mouse_passthrough = true
However, full click-through must not be enabled without a recovery mechanism.

Recovery options:

System tray menu.
Registered global shortcut.
Separate settings window.
Startup reset preference.
A normal Godot keyboard input action is not a reliable global shortcut when the application is unfocused.

1.10 Native Windows Integration
Godot's native APIs should be sufficient for the first prototype, but additional Windows features may require native integration depending on the pinned engine version.

Feature	Preferred implementation	Fallback
Transparent window	Godot Window	Native window configuration
Always on top	Godot Window	Win32 SetWindowPos
Window movement	Window.start_drag()	Native drag handling
Mouse region	DisplayServer	Native window region
System tray	Godot StatusIndicator where available	Shell_NotifyIconW
Global shortcut	Native extension	Win32 RegisterHotKey
Battery status	Engine power APIs	GetSystemPowerStatus
Startup behavior	User-controlled startup settings	Windows startup integration
Optional native extension structure

Copy
native/
├── ocean_desktop/
│   ├── src/
│   │   ├── desktop_platform.cpp
│   │   ├── desktop_platform.h
│   │   ├── windows_tray.cpp
│   │   ├── windows_tray.h
│   │   ├── windows_hotkey.cpp
│   │   └── register_types.cpp
│   │
│   ├── SConstruct
│   └── ocean_desktop.gdextension
│
└── godot-cpp/
Related technologies
Godot GDExtension.
C++17 or the standard required by the selected toolchain.
Godot-cpp.
Windows SDK.
Visual Studio Build Tools.
SCons.
Win32 API.
Do not introduce a native extension until a platform-specific requirement has been demonstrated.

1.11 Desktop Integration Acceptance Criteria
ID	Test	Expected result
DESK-001	Launch application	No rectangular background
DESK-002	Click transparent corner	Underlying application receives input
DESK-003	Rotate cube 360°	Input region follows silhouette
DESK-004	Drag window	Smooth native movement
DESK-005	Resize window	Ocean remains centered
DESK-006	Open context menu	Entire menu remains visible
DESK-007	Disable always-on-top	Standard window ordering
DESK-008	Restart application	Previous settings restored
DESK-009	Disconnect monitor	Window recovers onscreen
DESK-010	Mixed-DPI monitor movement	Input remains aligned
DESK-011	Enable click-through	Desktop remains fully usable
DESK-012	Extended idle	No unexpected resource growth
Phase 1 is not complete until these behaviors have been validated in an exported Windows application.