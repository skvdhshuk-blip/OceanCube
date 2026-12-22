class_name WaveSampler
extends RefCounted
## CPU evaluation of the same waves the GPU displaces (PROJECT_DESIGN.md 19.2-19.3).
##
## Inputs are the packed shader arrays from WaveSettings, not the Resource itself,
## so CPU and GPU consume identical data. All positions are ocean-local XZ.


## Returns Vector3(height, dh/dx, dh/dz) at [param point].
## [param shape] and [param phases] come from WaveSettings.pack_shape() and
## WaveSettings.compute_phases(); [param count] is the number of active layers.
static func evaluate(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	point: Vector2,
) -> Vector3:
	var height := 0.0
	var gradient_x := 0.0
	var gradient_z := 0.0
	for i: int in mini(count, shape.size()):
		var wave := shape[i]
		var phase := (point.x * wave.x + point.y * wave.y) * wave.w + phases[i]
		height += wave.z * sin(phase)
		var slope := wave.z * wave.w * cos(phase)
		gradient_x += slope * wave.x
		gradient_z += slope * wave.y
	return Vector3(height, gradient_x, gradient_z)


static func height(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	point: Vector2,
) -> float:
	return evaluate(shape, phases, count, point).x


## Surface normal in ocean-local space: normalize(-dh/dx, 1, -dh/dz).
static func normal(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	point: Vector2,
) -> Vector3:
	var sample := evaluate(shape, phases, count, point)
	return Vector3(-sample.y, 1.0, -sample.z).normalized()
