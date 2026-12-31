class_name SeabedPropKind
extends Resource
## One kind of thing that stands on the seabed (rock, coral, kelp...). Pure data: SeabedMap places
## the instances, Seabed draws them.

enum Shape { ROCK, CORAL, KELP }

@export var display_name: String = "Rock"
@export var shape: Shape = Shape.ROCK
## Optional centered, single-surface GLB with vertex colors. Color below serves as its chart key.
@export var model: PackedScene
@export_range(0.0, 1.0, 0.05) var absorption_scale: float = 1.0
@export var color: Color = Color("7c7f8c")
## How many of this kind exist in one world period (the world repeats, so this is the density).
@export_range(0, 400, 1) var count_per_period: int = 40
## Size range of the instances in ocean units: the scale applied to the base mesh (about 0.5 x 0.5 high for a rock).
@export var scale_range := Vector2(0.6, 1.2)
## Smallest distance between two instances of ANY kind (centers, ocean units).
@export_range(0.1, 3.0, 0.05) var spacing: float = 0.8
## Placement band: the terrain height (ocean-local Y) the kind may stand on.
@export var height_band := Vector2(-2.0, -1.0)
@export_group("Reef growth")
## Additional patches per pinnacle. Anchors are sampled from the finished height map.
@export_range(0, 20, 1) var patches_per_peak: int = 0
@export var reef_band := Vector2(-1.1, 0.85)
@export var reef_scale := Vector2(0.45, 0.8)
## 1 grows perpendicular to the rock, 0 grows vertically.
@export_range(0.0, 1.0, 0.05) var slope_alignment: float = 0.8
## Keep wide sea fans parallel to the contour, with a small random turn.
@export var follow_contour: bool = false
## Minimum separation of attachment points in three dimensions, in ocean units.
@export_range(0.1, 1.0, 0.01) var reef_spacing: float = 0.43
@export_group("")
## Sink into the ground by this fraction of the instance height.
@export_range(0.0, 0.8, 0.05) var sink: float = 0.15
## Sideways sway of the top (ocean units); 0 = rigid.
@export_range(0.0, 0.3, 0.005) var sway: float = 0.0
## Fish may visit it (rocks and coral).
@export var is_point_of_interest: bool = false
@export_range(0.0, 1.0, 0.01) var color_variation: float = 0.18
