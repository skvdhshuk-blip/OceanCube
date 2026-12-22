class_name OceanMeshBuilder
extends RefCounted
## Generates the static ocean topology once (PROJECT_DESIGN.md 16.3). All motion
## is applied later by vertex shaders; nothing here runs per frame.
##
## Space: ocean-local, Y-up, centered on X/Z. Godot front faces are CLOCKWISE.
##
## Watertightness: the surface boundary, the wall top edges and the bottom
## perimeter all use the same `cells` subdivisions and identical vertex
## positions, so the closed shape has no T-junctions and no cracks.


## Horizontal grid of (cells+1)^2 vertices at [param height]. Normals point up.
## Vertex color R = 1 everywhere (wave displacement mask, same convention as the walls).
static func create_surface(width: float, depth: float, height: float, cells: int) -> ArrayMesh:
	assert(cells > 0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for z: int in cells + 1:
		for x: int in cells + 1:
			var u := float(x) / float(cells)
			var v := float(z) / float(cells)
			vertices.append(Vector3((u - 0.5) * width, height, (v - 0.5) * depth))
			normals.append(Vector3.UP)
			uvs.append(Vector2(u, v))
			colors.append(Color.WHITE) # R = wave displacement mask: the whole surface moves

	var row_size := cells + 1
	for z: int in cells:
		for x: int in cells:
			var a := z * row_size + x
			var b := a + 1
			var c := a + row_size
			var d := c + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Four walls plus the bottom, one surface.
##
## Vertex color R is the wave displacement mask: 1.0 on every wall's top row
## (displaced exactly like the surface), 0.0 on the bottom row and the floor.
## The floor is a triangle fan around the center so its perimeter vertices match
## the wall bottoms one-to-one.
static func create_walls(
	width: float,
	depth: float,
	top_y: float,
	bottom_y: float,
	cells: int,
) -> ArrayMesh:
	assert(cells > 0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var perimeter := PackedVector3Array()

	var half := Vector3(width * 0.5, 0.0, depth * 0.5)
	# Walls in perimeter order, each running left to right as seen from outside.
	var outward_normals: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]

	for normal: Vector3 in outward_normals:
		var along := (-normal).cross(Vector3.UP) # "right" for a viewer outside the wall
		var half_along := absf(along.x) * half.x + absf(along.z) * half.z
		var half_across := absf(normal.x) * half.x + absf(normal.z) * half.z
		var start := normal * half_across - along * half_along
		var length := half_along * 2.0
		var base := vertices.size()

		for s: int in cells + 1:
			var point := start + along * (length * float(s) / float(cells))
			vertices.append(Vector3(point.x, top_y, point.z))
			normals.append(normal)
			colors.append(Color(1.0, 0.0, 0.0, 1.0))
			vertices.append(Vector3(point.x, bottom_y, point.z))
			normals.append(normal)
			colors.append(Color(0.0, 0.0, 0.0, 1.0))
			if s < cells:
				perimeter.append(Vector3(point.x, bottom_y, point.z))

		for s: int in cells:
			var top_left := base + s * 2
			var bottom_left := top_left + 1
			var top_right := top_left + 2
			var bottom_right := top_left + 3
			indices.append_array(PackedInt32Array([
				top_left, top_right, bottom_right,
				top_left, bottom_right, bottom_left,
			]))

	# Floor: the perimeter runs counter-clockwise seen from above, so
	# (center, p[i], p[i+1]) is clockwise seen from below, i.e. front-facing.
	var center_index := vertices.size()
	vertices.append(Vector3(0.0, bottom_y, 0.0))
	normals.append(Vector3.DOWN)
	colors.append(Color(0.0, 0.0, 0.0, 1.0))
	var first_floor := vertices.size()
	for point: Vector3 in perimeter:
		vertices.append(point)
		normals.append(Vector3.DOWN)
		colors.append(Color(0.0, 0.0, 0.0, 1.0))
	for i: int in perimeter.size():
		indices.append_array(PackedInt32Array([
			center_index,
			first_floor + i,
			first_floor + (i + 1) % perimeter.size(),
		]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
