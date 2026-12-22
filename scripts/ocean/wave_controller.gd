class_name WaveController
extends Node
## Ocean simulation clock + wave data distribution (02_WATER_RENDERING.md 2.11).
##
## One clock drives every consumer: the surface and wall shaders get the same
## per-wave phases this frame, and the CPU sampler (boat buoyancy later)
## evaluates the same packed arrays with the same phases.
##
## Diorama rotation never touches this: waves live in ocean-local XZ.

@export var time_scale: float = 1.0
@export var paused: bool = false

## Seconds of simulated time (double precision on the CPU).
var simulation_time: float = 0.0

var _settings: WaveSettings
var _shape := PackedVector4Array()
var _phases := PackedFloat32Array()
var _count: int = 0
var _materials: Array[ShaderMaterial] = []
var _time_materials: Array[ShaderMaterial] = []

## Caustic scroll time wraps here. Every scroll offset in caustics.gdshaderinc is an integer
## multiple of this period's fraction at the wrap, so the pattern does not jump and float
## precision never degrades during a long session.
const CAUSTIC_TIME_PERIOD := 1000.0


func set_wave_settings(settings: WaveSettings) -> void:
	_settings = settings
	_shape = settings.pack_shape()
	_count = settings.get_layer_count()
	_phases = settings.compute_phases(simulation_time)
	for material: ShaderMaterial in _materials:
		_push_all(material)


## Materials receive the wave shape once and the phases every frame.
func register_material(material: ShaderMaterial) -> void:
	if _materials.has(material):
		return
	_materials.append(material)
	material.set_shader_parameter("ocean_caustic_time", get_caustic_time())
	if _settings != null:
		_push_all(material)


## For materials that only need the simulation clock (underwater props: caustics), not the waves.
func register_time_material(material: ShaderMaterial) -> void:
	if _time_materials.has(material):
		return
	_time_materials.append(material)
	material.set_shader_parameter("ocean_caustic_time", get_caustic_time())


## Simulation time wrapped for the caustic shader.
func get_caustic_time() -> float:
	return fposmod(simulation_time, CAUSTIC_TIME_PERIOD)


func get_settings() -> WaveSettings:
	return _settings


func get_phases() -> PackedFloat32Array:
	return _phases


## Vector3(height, dh/dx, dh/dz) at an ocean-local XZ point, at the current time.
func sample(point: Vector2) -> Vector3:
	return WaveSampler.evaluate(_shape, _phases, _count, point)


func sample_height(point: Vector2) -> float:
	return sample(point).x


func sample_normal(point: Vector2) -> Vector3:
	return WaveSampler.normal(_shape, _phases, _count, point)


## Advances the clock. Called every frame; public so tests can step it.
func advance(delta: float) -> void:
	if paused or _settings == null:
		return
	simulation_time += delta * time_scale
	_phases = _settings.compute_phases(simulation_time)
	var caustic_time := get_caustic_time()
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("wave_phase", _phases)
		material.set_shader_parameter("ocean_caustic_time", caustic_time)
	for material: ShaderMaterial in _time_materials:
		material.set_shader_parameter("ocean_caustic_time", caustic_time)


func _process(delta: float) -> void:
	advance(delta)


func _push_all(material: ShaderMaterial) -> void:
	material.set_shader_parameter("wave_count", _count)
	material.set_shader_parameter("wave_shape", _shape)
	material.set_shader_parameter("wave_phase", _phases)
