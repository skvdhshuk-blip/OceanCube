class_name WaveSampler
extends RefCounted
## CPU evaluation of the same waves the GPU displaces (PROJECT_DESIGN.md 19.2-19.3).
##
## Mirrors evaluate_ocean_surface() in waves.gdshaderinc.
## Inputs are the packed shader arrays from WaveSettings, not the Resource itself,
## so CPU and GPU consume identical data. All positions are ocean-local XZ.


## Fixed-point steps used to undo the sideways Gerstner motion.
const INVERSION_STEPS := 6


## Returns Vector3(height, dh/dx, dh/dz) of the surface ABOVE [param point].
## [param shape] and [param phases] come from WaveSettings.pack_shape() and
## WaveSettings.compute_phases(); [param count] is the number of active layers.
## [param chop] is WaveSettings.pack_chop(); ZERO means plain sine waves.
static func evaluate(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	point: Vector2,
	chop: Vector3 = Vector3.ZERO,
) -> Vector3:
	var rest := point
	if chop.x > 0.0:
		# Gerstner moves points sideways: find the rest point that ends up at [param point].
		for _i: int in INVERSION_STEPS:
			var offset := displacement(shape, phases, count, rest, chop)
			rest = point - Vector2(offset.x, offset.z)

	var height := 0.0
	var slope := Vector2.ZERO
	var shift := Vector2.ZERO
	var stretch := Vector3.ZERO # d(shift.x)/dx, the shared cross term, d(shift.y)/dz
	for i: int in mini(count, shape.size()):
		var wave := shape[i]
		var direction := Vector2(wave.x, wave.y)
		var phase := rest.dot(direction) * wave.w + phases[i]
		height += wave.z * sin(phase)
		slope += direction * (wave.z * wave.w * cos(phase))
		shift += direction * (chop.x * wave.z * cos(phase))
		var squeeze := -chop.x * wave.z * wave.w * sin(phase)
		stretch += Vector3(wave.x * wave.x, wave.x * wave.y, wave.y * wave.y) * squeeze
	if chop.x <= 0.0:
		return Vector3(height, slope.x, slope.y)

	var fade_x := _fade(rest.x, chop)
	var fade_z := _fade(rest.y, chop)
	var tangent_x := Vector3(1.0 + stretch.x * fade_x.x + shift.x * fade_x.y, slope.x, stretch.y * fade_z.x)
	var tangent_z := Vector3(stretch.y * fade_x.x, slope.y, 1.0 + stretch.z * fade_z.x + shift.y * fade_z.y)
	var up := tangent_z.cross(tangent_x)
	return Vector3(height, -up.x / up.y, -up.z / up.y)


## Where the surface point resting at [param rest] has moved to, relative to it.
static func displacement(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	rest: Vector2,
	chop: Vector3,
) -> Vector3:
	var height := 0.0
	var shift := Vector2.ZERO
	for i: int in mini(count, shape.size()):
		var wave := shape[i]
		var phase := (rest.x * wave.x + rest.y * wave.y) * wave.w + phases[i]
		height += wave.z * sin(phase)
		shift += Vector2(wave.x, wave.y) * (chop.x * wave.z * cos(phase))
	return Vector3(shift.x * _fade(rest.x, chop).x, height, shift.y * _fade(rest.y, chop).x)


static func height(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	point: Vector2,
	chop: Vector3 = Vector3.ZERO,
) -> float:
	return evaluate(shape, phases, count, point, chop).x


## Surface normal in ocean-local space: normalize(-dh/dx, 1, -dh/dz).
static func normal(
	shape: PackedVector4Array,
	phases: PackedFloat32Array,
	count: int,
	point: Vector2,
	chop: Vector3 = Vector3.ZERO,
) -> Vector3:
	var sample := evaluate(shape, phases, count, point, chop)
	return Vector3(-sample.y, 1.0, -sample.z).normalized()


## x = how much horizontal motion is left at this coordinate (0 at the wall), y = its derivative.
static func _fade(coordinate: float, chop: Vector3) -> Vector2:
	var width := maxf(chop.y, 0.001)
	var t := clampf((chop.z - absf(coordinate)) / width, 0.0, 1.0)
	return Vector2(t * t * (3.0 - 2.0 * t), -signf(coordinate) * 6.0 * t * (1.0 - t) / width)
