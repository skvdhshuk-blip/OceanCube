class_name FftOceanSettings
extends Resource
## Tuning of the FFT sea. Changing cascades needs set_wave_settings() again.

## Must equal MAX_FFT_CASCADES in waves.gdshaderinc.
const MAX_CASCADES := 4

@export var enabled: bool = true
@export var cascades: Array[FftCascade] = []
## Size of the simulated sea: metres per ocean-local unit.
@export var meters_per_unit: float = 10.0
## Extra factor on wave height and sideways motion after the unit conversion.
@export_range(0.0, 3.0, 0.01) var height_scale: float = 1.0
@export_range(0.0, 2.0, 0.01) var choppiness: float = 1.0
@export_range(0.1, 4.0, 0.05) var time_scale: float = 1.0
@export_range(1.0, 60.0) var updates_per_second: float = 30.0
## Used in the LOW_POWER performance mode (which renders at 15 FPS).
@export_range(1.0, 60.0) var low_power_updates_per_second: float = 7.5
