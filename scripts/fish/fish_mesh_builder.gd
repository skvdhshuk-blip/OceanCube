class_name FishMeshBuilder
extends RefCounted
## Generates a low-poly fish once per species (PROJECT_DESIGN.md 20.7).
##
## Local space: nose at -Z, tail at +Z, up = +Y, centered on the body. Sizes come from
## FishSpecies. The tail and dorsal fin are flat quads, so the material must be double sided.
##
## Vertex data used by fish.gdshader:
##   UV.x = tail-wag mask (0 head ... 1 tail), UV.y = position along the body (0 nose ... 1 tail tip)
## No vertex colors: MultiMesh instance data would be multiplied into them.

const RINGS := 14
const SIDES := 10
## Fraction of the length covered by the body; the rest is the tail fin.
const BODY_FRACTION := 0.86


## Resolve once when building a school or deck batch. Keep only the shared mesh.
static func for_species(sp: FishSpecies) -> Mesh:
	if sp.model == null:
		return create(sp.body_length, sp.height_ratio, sp.width_ratio)
	var root := sp.model.instantiate()
	var instance := root as MeshInstance3D
	if instance == null:
		instance = root.find_child("*", true, false) as MeshInstance3D
	var mesh: Mesh = instance.mesh if instance != null else null
	root.free()
	assert(mesh != null, "Expected a fish mesh in " + sp.model.resource_path)
	return mesh


static func create(length: float, height_ratio: float, width_ratio: float) -> ArrayMesh:
	var half_width := length * width_ratio * 0.5
	var half_height := length * height_ratio * 0.5

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	# Body: a lathe with an elliptical cross-section and an egg-shaped profile.
	for ring: int in RINGS + 1:
		var u := float(ring) / float(RINGS)
		var along := u * BODY_FRACTION
		var radius := _profile(u)
		var slope := (_profile(minf(u + 0.01, 1.0)) - _profile(maxf(u - 0.01, 0.0))) / 0.02
		var z := (along - 0.5) * length
		for side: int in SIDES:
			var angle := TAU * float(side) / float(SIDES)
			var point := Vector3(cos(angle) * radius * half_width, sin(angle) * radius * half_height, z)
			vertices.append(point)
			uvs.append(Vector2(_mask(along), along))
			normals.append(_body_normal(angle, radius, slope, half_width, half_height, length))

	for ring: int in RINGS:
		for side: int in SIDES:
			var a := ring * SIDES + side
			var b := ring * SIDES + (side + 1) % SIDES
			var c := (ring + 1) * SIDES + side
			var d := (ring + 1) * SIDES + (side + 1) % SIDES
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))

	# Tail fin: a quad from the body end to the tail tip, with a notch.
	var tail_start := (BODY_FRACTION - 0.5) * length
	var tail_end := 0.5 * length
	var neck := _profile(1.0) * half_height
	_add_flat(vertices, normals, uvs, indices, [
		Vector3(0.0, neck, tail_start), Vector3(0.0, half_height * 1.05, tail_end),
		Vector3(0.0, 0.0, tail_end - length * 0.07), Vector3(0.0, -half_height * 1.05, tail_end),
		Vector3(0.0, -neck, tail_start),
	], [BODY_FRACTION, 1.0, 1.0, 1.0, BODY_FRACTION], Vector3.RIGHT)

	# Dorsal fin: a triangle on the back, between 30% and 62% of the length.
	var fin_a := 0.30
	var fin_b := 0.62
	_add_flat(vertices, normals, uvs, indices, [
		Vector3(0.0, _profile(fin_a / BODY_FRACTION) * half_height * 0.9, (fin_a - 0.5) * length),
		Vector3(0.0, half_height * 1.55, (fin_b - 0.5) * length),
		Vector3(0.0, _profile(fin_b / BODY_FRACTION) * half_height * 0.9, (fin_b - 0.5) * length),
	], [fin_a, fin_b, fin_b], Vector3.RIGHT)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Egg profile: 0 at the nose, widest near 40%, thin peduncle at the tail end (never zero).
static func _profile(u: float) -> float:
	var clamped := clampf(u, 0.0, 1.0)
	var egg := pow(clamped, 0.5) * pow(1.0 - clamped, 0.8) / 0.42
	return egg * 0.86 + 0.14 * clamped


## Tail-wag weight along the body (design doc 20.7: head 0, middle .35, rear .65, tail 1).
static func _mask(along: float) -> float:
	return pow(clampf((along - 0.15) / 0.85, 0.0, 1.0), 1.5)


static func _body_normal(angle: float, radius: float, slope: float, half_width: float, half_height: float, length: float) -> Vector3:
	if radius < 0.001:
		return Vector3(0.0, 0.0, -1.0)
	var tangent_angle := Vector3(-sin(angle) * radius * half_width, cos(angle) * radius * half_height, 0.0)
	var tangent_ring := Vector3(cos(angle) * slope * half_width, sin(angle) * slope * half_height, length * BODY_FRACTION)
	var normal := tangent_angle.cross(tangent_ring)
	if normal.length_squared() < 0.0000001:
		return Vector3(0.0, 0.0, -1.0)
	var radial := Vector3(cos(angle) / maxf(half_width, 0.0001), sin(angle) / maxf(half_height, 0.0001), 0.0)
	if normal.dot(radial) < 0.0:
		normal = -normal
	return normal.normalized()


## Appends a convex polygon (triangle fan) lying in a plane with normal [param normal].
static func _add_flat(
	vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array,
	indices: PackedInt32Array, points: Array, along_values: Array, normal: Vector3,
) -> void:
	var first := vertices.size()
	for i: int in points.size():
		vertices.append(points[i])
		normals.append(normal)
		var along: float = along_values[i]
		uvs.append(Vector2(_mask(along), along))
	for i: int in range(1, points.size() - 1):
		indices.append_array(PackedInt32Array([first, first + i, first + i + 1]))
