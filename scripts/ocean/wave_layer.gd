class_name WaveLayer
extends Resource
## One directional sine wave: h = A * sin(k * dot(D, P) + phase).
##
## Space: ocean-local XZ plane. Units: world units and seconds.
## Artist-editable; packed for the GPU by WaveSettings.

## Horizontal travel direction (XZ). Normalized on use; a zero vector falls back to +X.
@export var direction := Vector2(1.0, 0.0)
## Peak height in units. Contributes to the ocean's maximum displacement.
@export_range(0.0, 0.5, 0.001) var amplitude: float = 0.05
## Crest-to-crest distance in units.
@export_range(0.05, 10.0, 0.01) var wavelength: float = 2.0
## Radians per second.
@export_range(-10.0, 10.0, 0.01) var angular_speed: float = 1.0
@export_range(0.0, 6.2832, 0.01) var phase_offset: float = 0.0


func get_direction() -> Vector2:
	if direction.length_squared() < 0.000001:
		return Vector2.RIGHT
	return direction.normalized()


## k = 2*PI / wavelength
func get_wave_number() -> float:
	return TAU / maxf(wavelength, 0.001)


## Phase at [param simulation_time], wrapped to [0, TAU).
## Wrapping per wave keeps float32 precision in the shader for sessions that
## run for days, and is invisible because sin() is periodic.
func get_phase(simulation_time: float) -> float:
	return fposmod(angular_speed * simulation_time + phase_offset, TAU)
