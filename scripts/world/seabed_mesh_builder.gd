class_name SeabedMeshBuilder
extends RefCounted
## Builds the static grid the terrain shader lifts into the sea floor, and the unit meshes of the props.
## The grid is flat (y = 0) with a vertex color telling the shader what to do:
##   COLOR.r = 1 : lift this vertex to the seabed height (top surface and the top edge of the skirts)
##   COLOR.b = 1 : part of a skirt (the cut-away side of the seabed block, seen through the walls)
## The mesh is generated once; the world scrolls in the shader.


## [param half_size]: half the edge of the cube; [param cells]: grid cells per side; [param floor_y]: bottom of the block.
static func create_terrain(half_size: float, cells: int, floor_y: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var step := half_size * 2.0 / float(cells)
	var stride := cells + 1
	for z: int in stride:
		for x: int in stride:
			vertices.append(Vector3(-half_size + x * step, 0.0, -half_size + z * step))
			normals.append(Vector3.UP)
			colors.append(Color(1.0, 0.0, 0.0))
	for z: int in cells:
		for x: int in cells:
			var i00 := z * stride + x
			var i10 := i00 + 1
			var i01 := i00 + stride
			var i11 := i01 + 1
			indices.append_array([i00, i10, i01, i10, i11, i01])

	# Skirts: for each side a strip of (top, bottom) vertex pairs facing outward.
	var sides: Array[Array] = [
		[Vector3(-1, 0, 0), Vector3(-half_size, 0.0, 0.0), Vector3(0.0, 0.0, 1.0)],
		[Vector3(1, 0, 0), Vector3(half_size, 0.0, 0.0), Vector3(0.0, 0.0, 1.0)],
		[Vector3(0, 0, -1), Vector3(0.0, 0.0, -half_size), Vector3(1.0, 0.0, 0.0)],
		[Vector3(0, 0, 1), Vector3(0.0, 0.0, half_size), Vector3(1.0, 0.0, 0.0)],
	]
	for side: Array in sides:
		var normal: Vector3 = side[0]
		var origin: Vector3 = side[1]
		var along: Vector3 = side[2]
		var first := vertices.size()
		for k: int in stride:
			var point := origin + along * (-half_size + k * step)
			vertices.append(point)
			normals.append(normal)
			colors.append(Color(1.0, 0.0, 1.0))
			vertices.append(Vector3(point.x, floor_y, point.z))
			normals.append(normal)
			colors.append(Color(0.0, 0.0, 1.0))
		for k: int in cells:
			var top0 := first + k * 2
			var bottom0 := top0 + 1
			var top1 := top0 + 2
			var bottom1 := top0 + 3
			indices.append_array([top0, bottom0, top1, top1, bottom0, bottom1])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Unit mesh of a prop kind, centered on its origin (it spans +-prop_height/2 vertically).
static func create_prop_mesh(shape: SeabedPropKind.Shape) -> Mesh:
	match shape:
		SeabedPropKind.Shape.CORAL:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.05
			cylinder.bottom_radius = 0.1
			cylinder.height = 0.8
			cylinder.radial_segments = 14
			cylinder.rings = 1
			return cylinder
		SeabedPropKind.Shape.KELP:
			var blade := BoxMesh.new()
			blade.size = Vector3(0.05, 1.0, 0.012)
			blade.subdivide_height = 8
			return blade
	var rock := SphereMesh.new()
	rock.radius = 0.3
	rock.height = 0.42
	rock.radial_segments = 20
	rock.rings = 10
	return rock


## Height of the unit mesh (before the instance scale).
static func prop_height(shape: SeabedPropKind.Shape) -> float:
	match shape:
		SeabedPropKind.Shape.CORAL:
			return 0.8
		SeabedPropKind.Shape.KELP:
			return 1.0
	return 0.42


## Radius of the bounding sphere fish steer around, for scale 1. 0 = fish swim through it (kelp).
static func prop_obstacle_radius(shape: SeabedPropKind.Shape) -> float:
	match shape:
		SeabedPropKind.Shape.CORAL:
			return 0.36
		SeabedPropKind.Shape.KELP:
			return 0.0
	return 0.3
