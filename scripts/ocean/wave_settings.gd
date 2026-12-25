class_name WaveSettings
extends Resource
## The single description of the ocean's waves, shared by the GPU shaders and
## the CPU sampler (boat buoyancy later).
##
## It is packed into exactly the arrays the shader include reads
## (shaders/includes/waves.gdshaderinc); the CPU sampler evaluates those same
## arrays, so the two cannot drift apart.

## Must equal MAX_WAVES in shaders/includes/waves.gdshaderinc (checked by tests).
const MAX_LAYERS := 6

@export var layers: Array[WaveLayer] = []
## Spectrum-based FFT sea. Used when set, enabled and a GPU device exists; the
## layers above are the Gerstner fallback (headless, or fft disabled).
@export var fft: FftOceanSettings
## Gerstner sharpness: sideways motion as a multiple of each amplitude. 0 = round sine waves;
## higher pinches the crests and makes more foam. Keep choppiness * sum(amplitude * k) below 1.
@export_range(0.0, 3.0, 0.05) var choppiness: float = 0.0
## Distance from a wall (units) over which the sideways motion fades to zero.
@export_range(0.1, 2.0, 0.05) var edge_fade: float = 0.6


## Non-null layers, truncated to [constant MAX_LAYERS].
func get_active_layers() -> Array[WaveLayer]:
	var active: Array[WaveLayer] = []
	for layer: WaveLayer in layers:
		if layer != null:
			active.append(layer)
	if active.size() > MAX_LAYERS:
		push_warning("WaveSettings: %d layers configured, only the first %d are used." % [active.size(), MAX_LAYERS])
		active.resize(MAX_LAYERS)
	return active


func get_layer_count() -> int:
	return get_active_layers().size()


## Upper bound of |height| in units: the sum of all amplitudes.
func get_max_displacement() -> float:
	var total := 0.0
	for layer: WaveLayer in get_active_layers():
		total += layer.amplitude
	return total


## Shader array `wave_shape`: xy = normalized direction, z = amplitude, w = wave number.
## Always MAX_LAYERS entries; unused entries are zero.
func pack_shape() -> PackedVector4Array:
	var packed := PackedVector4Array()
	packed.resize(MAX_LAYERS)
	var active := get_active_layers()
	for i: int in active.size():
		var direction := active[i].get_direction()
		packed[i] = Vector4(direction.x, direction.y, active[i].amplitude, active[i].get_wave_number())
	return packed


## Shader vector `wave_chop`: (choppiness, edge fade width, half size of the ocean).
func pack_chop() -> Vector3:
	return Vector3(choppiness, edge_fade, OceanBounds.SIZE.x * 0.5)


## Shader array `wave_phase`: per-wave phase in radians, wrapped to [0, TAU).
func compute_phases(simulation_time: float) -> PackedFloat32Array:
	var phases := PackedFloat32Array()
	phases.resize(MAX_LAYERS)
	var active := get_active_layers()
	for i: int in active.size():
		phases[i] = active[i].get_phase(simulation_time)
	return phases
