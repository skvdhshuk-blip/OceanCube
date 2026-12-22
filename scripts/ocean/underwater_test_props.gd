class_name UnderwaterTestProps
extends SeaEnvironment
## Colored placeholder objects for validating underwater rendering (Phase 3; replaced by
## real fish, plants and rocks in M11/M12). Everything is a child of the ocean, so it is
## positioned in OCEAN-LOCAL space and rotates with the diorama.
##
## Props stay below y = 1.7 so they never poke through the animated surface (top at +-0.13).

const SAND_COLOR := Color("e8d49a")
## Ocean-local Y of the top of the sand slab (the seabed fish must stay above).
const TERRAIN_HEIGHT := -1.68


## Called by OceanRoot once its materials exist.
func build(ocean: OceanRoot) -> void:
	for child: Node in get_children():
		child.queue_free()

	# Seabed slab resting on the floor.
	_add(ocean, _box(Vector3(3.98, 0.3, 3.98)), Vector3(0.0, -1.83, 0.0), SAND_COLOR, "Sand")

	# "Rock" and "coral" on the seabed.
	_add(ocean, _box(Vector3(0.7, 0.55, 0.6)), Vector3(-1.0, -1.45, 0.9), Color("7c7f8c"), "Rock", Vector3(0.0, 0.5, 0.0))
	_add(ocean, _cylinder(0.12, 0.9), Vector3(0.9, -1.2, -0.8), Color("ff6b6b"), "CoralA")
	_add(ocean, _cylinder(0.09, 0.6), Vector3(1.2, -1.35, -0.45), Color("ff9ecb"), "CoralB")

	# Large saturated spheres: the clearest read on absorption and depth.
	_add(ocean, _sphere(0.3), Vector3(1.2, 1.0, 0.9), Color("ff3030"), "RedBall")
	_add(ocean, _sphere(0.3), Vector3(-1.2, 0.2, -1.0), Color("35d46a"), "GreenBall")
	_add(ocean, _sphere(0.3), Vector3(-1.3, -0.9, 0.3), Color("ffffff"), "WhiteBall")

	# Depth ladder: identical white spheres at increasing depth along one wall.
	var ladder_depths: Array[float] = [1.4, 0.7, 0.0, -0.7, -1.4]
	for i: int in ladder_depths.size():
		_add(ocean, _sphere(0.16), Vector3(1.6, ladder_depths[i], 1.6), Color.WHITE, "Ladder%d" % i)


## Seabed height at an ocean-local XZ point. The placeholder seabed is flat; Phase 6 replaces it
## with real terrain behind the same function.
func get_terrain_height(_point: Vector2) -> float:
	return TERRAIN_HEIGHT


## Everything fish must swim around, as bounding spheres Vector4(x, y, z, radius) in ocean space.
## The sand slab is terrain, not an obstacle.
func get_obstacles() -> Array[Vector4]:
	var obstacles: Array[Vector4] = []
	for child: Node in get_children():
		var instance := child as MeshInstance3D
		if instance == null or instance.name == &"Sand":
			continue
		var center := instance.transform * instance.get_aabb().get_center()
		obstacles.append(Vector4(center.x, center.y, center.z, instance.get_aabb().size.length() * 0.5))
	return obstacles


## Spots a curious fish may visit (rocks and coral), same format as get_obstacles().
func get_points_of_interest() -> Array[Vector4]:
	var spots: Array[Vector4] = []
	var all := get_obstacles()
	var index := 0
	for child: Node in get_children():
		var instance := child as MeshInstance3D
		if instance == null or instance.name == &"Sand":
			continue
		if String(instance.name).begins_with("Coral") or instance.name == &"Rock":
			spots.append(all[index])
		index += 1
	return spots


func _add(
	ocean: OceanRoot,
	mesh: Mesh,
	position_in_ocean: Vector3,
	color: Color,
	node_name: String,
	euler: Vector3 = Vector3.ZERO,
) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position_in_ocean
	instance.rotation = euler
	instance.material_override = ocean.make_underwater_material(color)
	add_child(instance)


func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 32
	mesh.rings = 16
	return mesh


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.7
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	return mesh


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	return mesh
