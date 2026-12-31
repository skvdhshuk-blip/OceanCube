class_name Seabed
extends SeaEnvironment
## The endless procedural sea floor shown inside the cube (docs/PLAN_PROCEDURAL_SEABED.md).
##
## The boat stays in the middle; this node slides the world past it. Everything is ocean-local:
## [method set_center] takes the boat's position in WORLD space and the floor, rocks, coral and kelp
## are drawn as they would be seen from there. The world repeats every `settings.period` units.
##
## Rendering reads SeabedMap (the data) and never the other way round. The floor is one static grid
## lifted by a shader (the world offset is a uniform), the props are one MultiMesh per kind whose
## transforms are rewritten each frame while the boat moves (a few dozen at most).
## The fish ask this node for the terrain height, the obstacles and the spots of interest
## (SeaEnvironment), so they swim around what is really there.

const TERRAIN_SHADER := preload("res://shaders/world/seabed.gdshader")
const PROP_SHADER := preload("res://shaders/world/seabed_prop.gdshader")
const DEFAULT_SETTINGS := "res://resources/world/default_seabed.tres"
const TERRAIN_CELLS := 96
## Props near a wall grow from nothing over this many times their radius, so they never poke out of the cube.
const FADE_RADII := 1.25
## Props are collected this far beyond the walls so their fade-in starts from the right place.
const COLLECT_MARGIN := 0.6

@export var settings: SeabedSettings

var map: SeabedMap

var _ocean: OceanRoot
var _travel: TravelSystem
var _terrain: MeshInstance3D
var _terrain_material: ShaderMaterial
var _kind_multimeshes: Array[MultiMesh] = []
var _center := Vector2.ZERO
var _moved: bool = false
var _scenery_shift := Vector3.ZERO
var _visible_index := PackedInt32Array()
var _visible_local := PackedVector2Array()
var _kind_heights := PackedFloat32Array()
var _kind_radii := PackedFloat32Array()
var _kind_counts := PackedInt32Array()
var _obstacles: Array[Vector4] = []
var _interest: Array[Vector4] = []
var _obstacle_centers := PackedVector3Array()
var _obstacle_radii := PackedFloat32Array()


## Called by OceanRoot once its materials exist.
func build(ocean: OceanRoot) -> void:
	_ocean = ocean
	if settings == null:
		settings = load(DEFAULT_SETTINGS) as SeabedSettings
	for child: Node in get_children():
		child.queue_free()
	_kind_multimeshes.clear()
	_kind_heights.clear()
	_kind_radii.clear()

	map = SeabedMap.new()
	map.build(settings)

	_build_terrain()
	for kind_index: int in settings.props.size():
		_build_kind(kind_index)
	_kind_counts.resize(settings.props.size())
	process_priority = 12
	_refresh()


## Follows [param travel]: the center is the boat's position, read every frame.
func setup(travel: TravelSystem) -> void:
	_travel = travel
	set_center(travel.get_position())


func _process(_delta: float) -> void:
	if _travel != null:
		set_center(_travel.get_position())


## Puts the viewer (the middle of the cube) at [param world_position] in world space and redraws the scenery.
func set_center(world_position: Vector2) -> void:
	if map == null or world_position == _center:
		return
	var delta := world_position - _center
	_center = world_position
	# The scenery moves the opposite way.
	_scenery_shift += Vector3(-delta.x, 0.0, -delta.y)
	_moved = true
	_refresh()


func get_center() -> Vector2:
	return _center


## Seabed height (ocean-local Y) at an ocean-local XZ point.
func get_terrain_height(point: Vector2) -> float:
	if map == null:
		return -2.0
	return map.height_at(point + _center)


func get_obstacles() -> Array[Vector4]:
	return _obstacles


func get_points_of_interest() -> Array[Vector4]:
	return _interest


func is_scrolling() -> bool:
	return _moved


func get_obstacle_centers() -> PackedVector3Array:
	return _obstacle_centers


func get_obstacle_radii() -> PackedFloat32Array:
	return _obstacle_radii


func consume_scenery_shift() -> Vector3:
	var shift := _scenery_shift
	_scenery_shift = Vector3.ZERO
	_moved = false
	return shift


## Number of prop instances currently drawn (all kinds).
func get_visible_prop_count() -> int:
	var total := 0
	for multimesh: MultiMesh in _kind_multimeshes:
		total += multimesh.visible_instance_count
	return total


func get_terrain_material() -> ShaderMaterial:
	return _terrain_material


func _build_terrain() -> void:
	_terrain = MeshInstance3D.new()
	_terrain.name = "Terrain"
	_terrain.mesh = SeabedMeshBuilder.create_terrain(OceanBounds.SIZE.x * 0.5, TERRAIN_CELLS, OceanBounds.FLOOR_HEIGHT)
	_terrain.custom_aabb = OceanBounds.get_aabb(OceanBounds.PROP_HEADROOM)
	_terrain_material = ShaderMaterial.new()
	_terrain_material.shader = TERRAIN_SHADER
	_terrain_material.set_shader_parameter("wave_margin", OceanBounds.WAVE_MARGIN)
	_terrain_material.set_shader_parameter("height_map", ImageTexture.create_from_image(map.create_height_image()))
	_terrain_material.set_shader_parameter("period", settings.period)
	_terrain_material.set_shader_parameter("ripple_cycles", Vector2(roundf(settings.period * 2.5), roundf(settings.period * 1.0625)))
	_terrain_material.set_shader_parameter("height_low", settings.height_low)
	_terrain_material.set_shader_parameter("height_high", settings.height_high)
	_terrain.material_override = _terrain_material
	add_child(_terrain)
	_ocean.register_ocean_material(_terrain_material, true)


func _build_kind(kind_index: int) -> void:
	var kind := settings.props[kind_index]
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = false
	multimesh.mesh = SeabedMeshBuilder.mesh_for_kind(kind)
	_kind_heights.append(multimesh.mesh.get_aabb().size.y)
	# Include the widest rotated vertex and the full sway envelope, even for soft plants.
	var radius := 0.0
	for vertex: Vector3 in multimesh.mesh.get_faces():
		radius = maxf(radius, Vector2(vertex.x, vertex.z).length())
	_kind_radii.append(radius + kind.sway)
	multimesh.instance_count = kind.count_per_period + kind.patches_per_peak * settings.pinnacles.size()
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = OceanBounds.get_aabb(0.5)

	var material := ShaderMaterial.new()
	material.shader = PROP_SHADER
	material.set_shader_parameter("sway", kind.sway)
	material.set_shader_parameter("mesh_height", _kind_heights[kind_index])
	material.set_shader_parameter("absorption_scale", kind.absorption_scale)

	var instance := MultiMeshInstance3D.new()
	instance.name = "Props_%s" % kind.display_name.replace(" ", "")
	instance.multimesh = multimesh
	instance.material_override = material
	add_child(instance)
	_ocean.register_ocean_material(material)
	_kind_multimeshes.append(multimesh)


## Rewrites the floor offset, the prop instances and the fish queries for the current center.
func _refresh() -> void:
	var period := settings.period
	_terrain_material.set_shader_parameter("world_offset", Vector2(fposmod(_center.x, period), fposmod(_center.y, period)))

	var half := OceanBounds.SIZE.x * 0.5
	var visible_total := map.collect_visible(_center, half + COLLECT_MARGIN, _visible_index, _visible_local)
	_kind_counts.fill(0)
	_obstacles.clear()
	_interest.clear()
	_obstacle_centers.clear()
	_obstacle_radii.clear()

	for n: int in visible_total:
		var i := _visible_index[n]
		var local := _visible_local[n]
		var kind_index := map.prop_kind[i]
		var kind := settings.props[kind_index]
		var multimesh := _kind_multimeshes[kind_index]
		var slot := _kind_counts[kind_index]
		if slot >= multimesh.instance_count:
			continue

		var height := _kind_heights[kind_index]
		var radius := _kind_radii[kind_index]
		var obstacle_radius := 0.0 if kind.shape == SeabedPropKind.Shape.KELP else maxf(radius, height * 0.5)
		# Fade in from the wall: a prop is full size once the wall is FADE_RADII of its radius away.
		var orientation := map.prop_basis[i]
		var axis := orientation.y
		var tilt := Vector2(axis.x, axis.z).length()
		var lift := (0.5 - kind.sink) * height
		# Both the tilted mesh and its offset fish obstacle must fit inside the cube.
		var reach := maxf(radius + tilt * height * 0.5, obstacle_radius)
		var footprint := (reach + tilt * absf(lift)) * map.prop_scale[i]
		var wall_distance := half - maxf(absf(local.x), absf(local.y))
		var fade := clampf(wall_distance / (FADE_RADII * footprint), 0.0, 1.0)
		fade = fade * fade * (3.0 - 2.0 * fade)
		if fade <= 0.001:
			continue

		var headroom := OceanBounds.SURFACE_HEIGHT - 2.0 * OceanBounds.WAVE_MARGIN - map.prop_ground[i]
		var top := axis.y * lift + maxf(axis.y * height * 0.5 + tilt * radius, obstacle_radius)
		var size := minf(map.prop_scale[i], headroom / maxf(top, 0.001)) * fade
		if size <= 0.0:
			continue
		var root := Vector3(local.x, map.prop_ground[i], local.y)
		var center := root + axis * lift * size
		var basis := orientation.scaled(Vector3.ONE * size)
		multimesh.set_instance_transform(slot, Transform3D(basis, center))
		var shade := clampf(1.0 + (map.prop_variation[i] - 0.5) * 2.0 * kind.color_variation, 0.0, 1.5)
		var tint := Color.WHITE if kind.model != null else kind.color
		multimesh.set_instance_color(slot, Color(
			minf(tint.r * shade, 1.0), minf(tint.g * shade, 1.0), minf(tint.b * shade, 1.0),
			map.prop_variation[i],
		))
		_kind_counts[kind_index] = slot + 1

		if obstacle_radius > 0.0:
			var sphere := Vector4(center.x, center.y, center.z, obstacle_radius * size)
			_obstacles.append(sphere)
			_obstacle_centers.append(center)
			_obstacle_radii.append(sphere.w)
			if kind.is_point_of_interest:
				_interest.append(sphere)

	for kind_index: int in _kind_multimeshes.size():
		_kind_multimeshes[kind_index].visible_instance_count = _kind_counts[kind_index]
