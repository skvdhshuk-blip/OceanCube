class_name FishSpecies
extends Resource
## One kind of fish (PROJECT_DESIGN.md 20.1). Artist-editable; consumed by FishSimulation
## (behavior numbers) and FishManager / fish.gdshader (look).
## Units: ocean-local units and seconds. Y limits are ocean-local (surface = +2, floor = -2).

enum Behavior {
	## Flocks with its own species: separation + alignment + cohesion.
	SCHOOL,
	## Independent wandering with occasional rests.
	ROAM,
	## Swims to rocks / coral, lingers, then picks another.
	EXPLORE,
}

@export var display_name: String = "Fish"
@export var behavior: Behavior = Behavior.ROAM
@export_range(1, 64, 1) var count: int = 4
## Weight of one fish in kilograms; adds to the boat's load when it is caught.
@export_range(0.01, 50.0, 0.01) var weight_kg: float = 0.5
## 0 = common. The boat panel shows the caught species with the highest rarity as the "rarest catch".
@export_range(0, 10, 1) var rarity: int = 0

@export_group("Body")
## Optional single mesh at identity, in ocean units. UV = (wag mask, nose-to-tail).
## Vertex colors replace the procedural palette. Match body_length for simulation.
@export var model: PackedScene
## Nose-to-tail length including the tail fin.
@export_range(0.05, 2.0, 0.01) var body_length: float = 0.2
## Body height and width as fractions of the length.
@export_range(0.1, 0.8, 0.01) var height_ratio: float = 0.32
@export_range(0.05, 0.5, 0.01) var width_ratio: float = 0.16

@export_group("Look")
@export var primary_color := Color("ff8a2b")
## Stripes, fins and tail.
@export var secondary_color := Color("ffffff")
## 0 = no stripes.
@export_range(0, 12, 1) var stripe_count: int = 0
## Per-individual brightness/hue variation (0 = identical fish).
@export_range(0.0, 1.0, 0.01) var color_variation: float = 0.3

@export_group("Movement")
@export_range(0.02, 2.0, 0.01) var cruise_speed: float = 0.4
@export_range(0.02, 3.0, 0.01) var max_speed: float = 0.7
@export_range(0.05, 10.0, 0.05) var max_acceleration: float = 1.2
## How quickly the body turns toward its velocity (1/s).
@export_range(0.5, 20.0, 0.1) var turn_response: float = 5.0
## Wander random-walk rate (rad/s).
@export_range(0.0, 6.0, 0.1) var wander_rate: float = 1.6

@export_group("Space")
@export var depth_min: float = -1.2
@export var depth_max: float = 1.2
## Minimum distance kept above the seabed (added to half the body height).
@export_range(0.0, 0.5, 0.01) var terrain_clearance: float = 0.1
@export_range(0.02, 1.0, 0.01) var separation_radius: float = 0.15
@export_range(0.1, 2.0, 0.01) var neighbor_radius: float = 0.7

@export_group("Animation")
@export var vertical_tail: bool = false
## Peak sideways tail displacement as a fraction of the body length.
@export_range(0.0, 0.5, 0.005) var tail_amplitude: float = 0.12
## Tail beat in radians per second at cruise speed.
@export_range(0.5, 30.0, 0.1) var tail_frequency: float = 9.0


func get_half_height() -> float:
	return body_length * height_ratio * 0.5
