class_name FftHeightField
extends RefCounted
## CPU copy of the FFT displacement maps, sampled the way the shader samples them.
## Mirrors the FFT branch of evaluate_ocean_surface(). Positions are ocean-local XZ.
## Holds the last map read back from the GPU, so it trails the picture by a few frames.

const INVERSION_STEPS := 4

var map_size: int = 0
## Per layer: RGBA16F texels of the displacement map (metres). Empty until first readback.
var layers: Array[PackedByteArray] = []
## Per layer: tiles per unit.
var uv_scales := PackedFloat32Array()
## Per layer: metres -> units, including the cascade's displacement scale.
var height_scales := PackedFloat32Array()
var choppiness: float = 1.0
## Heights are soft-limited to this so the water stays inside the passthrough headroom.
var height_limit: float = OceanBounds.WAVE_MARGIN
var edge_fade: float = 0.6
var half_size: float = OceanBounds.SIZE.x * 0.5


func displacement(rest: Vector2) -> Vector3:
	var total := Vector3.ZERO
	for i: int in layers.size():
		if height_scales[i] > 0.0 and not layers[i].is_empty():
			total += _texel_bilinear(layers[i], rest * uv_scales[i]) * height_scales[i]
	var height := height_limit * tanh(total.y / height_limit)
	return Vector3(
		total.x * choppiness * _fade(rest.x), height, total.z * choppiness * _fade(rest.y),
	)


## Height of the surface ABOVE [param point] (undoes the sideways motion).
func height_at(point: Vector2) -> float:
	var rest := point
	for _i: int in INVERSION_STEPS:
		var offset := displacement(rest)
		rest = point - Vector2(offset.x, offset.z)
	return displacement(rest).y


func _fade(coordinate: float) -> float:
	var t := clampf((half_size - absf(coordinate)) / maxf(edge_fade, 0.001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _texel_bilinear(data: PackedByteArray, uv: Vector2) -> Vector3:
	var position := uv * float(map_size) - Vector2(0.5, 0.5)
	var base := position.floor()
	var weight := position - base
	var x0 := posmod(int(base.x), map_size)
	var z0 := posmod(int(base.y), map_size)
	var x1 := (x0 + 1) % map_size
	var z1 := (z0 + 1) % map_size
	var top := _texel(data, x0, z0).lerp(_texel(data, x1, z0), weight.x)
	var bottom := _texel(data, x0, z1).lerp(_texel(data, x1, z1), weight.x)
	return top.lerp(bottom, weight.y)


func _texel(data: PackedByteArray, x: int, z: int) -> Vector3:
	var offset := (z * map_size + x) * 8
	return Vector3(data.decode_half(offset), data.decode_half(offset + 2), data.decode_half(offset + 4))
