class_name FftCascade
extends Resource
## One tile of the spectrum-based sea. Lengths are in METRES of the simulated sea;
## FftOceanSettings.meters_per_unit converts them to ocean-local units.

@export var tile_length: float = 88.0
@export_range(0.0, 2.0, 0.01) var displacement_scale: float = 1.0
@export_range(0.0, 2.0, 0.01) var normal_scale: float = 1.0
@export var wind_speed: float = 10.0
@export_range(-360.0, 360.0) var wind_direction: float = 0.0
## Distance from shore in kilometres.
@export var fetch_length: float = 150.0
@export_range(0.0, 2.0, 0.01) var swell: float = 0.8
@export_range(0.0, 1.0, 0.01) var spread: float = 0.2
@export_range(0.0, 1.0, 0.01) var detail: float = 1.0
## How compressed a wave must be before foam accumulates.
@export_range(0.0, 2.0, 0.01) var whitecap: float = 0.5
@export_range(0.0, 10.0, 0.1) var foam_amount: float = 5.0
@export var spectrum_seed := Vector2i.ZERO
