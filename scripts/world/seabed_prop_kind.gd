class_name SeabedPropKind
extends Resource
## One kind of thing that stands on the seabed (rock, coral, kelp...). Pure data: SeabedMap places
## the instances, Seabed draws them.

enum Shape { ROCK, CORAL, KELP }

@export var display_name: String = "Rock"
@export var shape: Shape = Shape.ROCK
@export var color: Color = Color("7c7f8c")
## How many of this kind exist in one world period (the world repeats, so this is the density).
@export_range(0, 400, 1) var count_per_period: int = 40
## Size range of the instances in ocean units: the scale applied to the base mesh (about 0.5 x 0.5 high for a rock).
@export var scale_range := Vector2(0.6, 1.2)
## Smallest distance between two instances of ANY kind (centers, ocean units).
@export_range(0.1, 3.0, 0.05) var spacing: float = 0.8
## Placement band: the terrain height (ocean-local Y) the kind may stand on.
@export var height_band := Vector2(-2.0, -1.0)
## Sink into the ground by this fraction of the instance height.
@export_range(0.0, 0.8, 0.05) var sink: float = 0.15
## Sideways sway of the top (ocean units); 0 = rigid.
@export_range(0.0, 0.3, 0.005) var sway: float = 0.0
## Fish may visit it (rocks and coral).
@export var is_point_of_interest: bool = false
@export_range(0.0, 1.0, 0.01) var color_variation: float = 0.18
