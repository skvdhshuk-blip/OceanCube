class_name BoatSettings
extends Resource
## Artist-facing boat parameters (PROJECT_DESIGN.md 19).
## Units: ocean-local units and seconds.

@export_group("Lantern")
@export var lantern_color := Color("ffab49")
@export_range(0.0, 4.0, 0.01) var lantern_energy: float = 0.65
@export_range(0.2, 2.0, 0.05) var lantern_range: float = 0.85

@export_group("Stats")
## Name shown in the boat panel.
@export var display_name: String = "Starter Boat"
## Weight of the empty boat in kilograms; the fish on board are added to it.
@export_range(1.0, 5000.0, 0.5, "suffix:kg") var hull_weight_kg: float = 40.0
## Hull stability rating, 0..100. Display only for now; upgrades will raise it.
@export_range(0.0, 100.0, 1.0) var stability: float = 70.0

@export_group("Boat panel")
## Display-only data for the boat panel until the upgrade system exists.
@export var boat_type: String = "Fishing Boat"
@export_range(1, 99, 1) var level: int = 12
## 0..100 percent.
@export_range(0.0, 100.0, 1.0) var durability: float = 85.0
## How many knots one ocean unit per second is shown as (the real route speed is about 0.1 units/s).
@export_range(1.0, 1000.0, 1.0) var knots_per_unit: float = 140.0
## Speed that fills the speed bar completely.
@export_range(1.0, 100.0, 1.0, "suffix:knots") var max_display_knots: float = 24.0
## What the hold can carry. The panel shows the load against it; nothing is limited yet.
@export_range(1.0, 100000.0, 1.0, "suffix:kg") var storage_capacity_kg: float = 600.0
@export_range(1.0, 100000.0, 1.0, "suffix:L") var fuel_capacity_l: float = 320.0
## Fuel shown in the bar, 0..1 of the capacity (no fuel system yet).
@export_range(0.0, 1.0, 0.01) var fuel_fill: float = 0.62
@export var gear_name: String = "Basic Fishing Gear"
@export_multiline var description: String = "A reliable boat built for hard work and long days at sea."
@export var area_name: String = "Silverstrand Coast"
@export var region_name: String = "North Atlantic"

@export_group("Buoyancy")
## Distance between the front and back sample points (about the hull length).
@export_range(0.1, 2.0, 0.01) var sample_length: float = 0.7
## Distance between the left and right sample points (about the hull width).
@export_range(0.1, 2.0, 0.01) var sample_width: float = 0.36
## Exponential smoothing rate (1/s). Higher = tighter to the surface, lower = softer.
@export_range(1.0, 40.0, 0.1) var response_speed: float = 9.0
## Added to the water height; negative sinks the hull deeper.
@export_range(-0.3, 0.3, 0.005) var height_offset: float = 0.0

@export_group("Movement")
## The boat stays at the center of the cube; the seabed scrolls past it. These numbers drive that
## scrolling (BoatTravel). World units are ocean units, the same scale as the cube (4 wide).
@export_range(0.02, 0.5, 0.005, "suffix:units/s") var max_speed: float = 0.15
@export_range(0.005, 0.5, 0.005, "suffix:units/s2") var acceleration: float = 0.04
@export_range(0.005, 0.5, 0.005, "suffix:units/s2") var brake_deceleration: float = 0.07
## Slow, heavy turns: how fast the bow swings toward the destination.
@export_range(2.0, 90.0, 0.5, "suffix:deg/s") var turn_rate_degrees: float = 14.0
## The boat anchors when it is this close to the destination.
@export_range(0.02, 1.0, 0.01) var arrival_radius: float = 0.12

@export_group("Wake")
@export var wake_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var wake_strength: float = 0.7


## [param speed] (ocean units per second) as the panel shows it, in knots.
func to_display_knots(speed: float) -> float:
	return speed * knots_per_unit
