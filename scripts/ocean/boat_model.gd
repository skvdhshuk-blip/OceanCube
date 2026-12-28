class_name BoatModel
extends RefCounted
## Wooden fishing cutter shared by the ocean and the interactive panel.
##
## Local space: origin on the waterline at the hull center, forward = -Z, up = +Y.
## Hull length 0.9, width 0.4. The tallest point (mast top) is MAST_TOP above the waterline.

const CUTTER := preload("res://assets/models/boats/wooden_cutter.glb")
## Outboard corner of the cabin, hull-local.
const LANTERN := Vector3(0.145, 0.253, 0.132)
const MAST_TOP := 0.78
const HULL_LENGTH := 0.9
const STERN_Z := 0.45

## The fishing rod leans out over the starboard side. Hull-local, like create_hull(); the line hangs from ROD_TIP.
## A replacement hull model must provide its own rod and tip (the fishing rig only reads ROD_TIP).
const ROD_BASE := Vector3(0.17, 0.145, 0.0)
const ROD_TIP := Vector3(0.52, 0.42, 0.0)

## Caught fish lie on the foredeck (see get_cargo_slots()).
const CARGO_SLOT_COUNT := 8
const DECK_TOP := 0.145

const WAKE_ROWS := 16
const WAKE_COLUMNS := 6
const WAKE_START := 0.4  # just inside the stern, so the start is hidden under the hull
const WAKE_LENGTH := 1.9
const WAKE_START_HALF_WIDTH := 0.12
const WAKE_END_HALF_WIDTH := 0.62


## Returns a Node3D holding the visual parts of the boat.
static func create_hull() -> Node3D:
	var root := Node3D.new()
	root.name = "Hull"

	var cutter := CUTTER.instantiate()
	cutter.name = "Cutter"
	root.add_child(cutter)
	var lantern := Node3D.new()
	lantern.name = "Lantern"
	lantern.position = LANTERN
	root.add_child(lantern)
	for part: int in 3:
		var piece := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 8
		cylinder.rings = 1
		cylinder.height = 0.065 if part == 0 else 0.014
		cylinder.bottom_radius = 0.026 if part == 0 else 0.034
		cylinder.top_radius = 0.017 if part == 1 else cylinder.bottom_radius
		piece.mesh = cylinder
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("ffca72") if part == 0 else Color("864b24")
		piece.material_override = material
		piece.name = ["Glass", "Cap", "Base"][part]
		piece.position.y = [0.0, 0.039, -0.039][part]
		lantern.add_child(piece)

	# Keep the rod aligned with the fishing line by using the same endpoints.
	var rod := CylinderMesh.new()
	rod.top_radius = 0.005
	rod.bottom_radius = 0.009
	rod.height = ROD_BASE.distance_to(ROD_TIP)
	rod.radial_segments = 6
	rod.rings = 1
	var rod_instance := MeshInstance3D.new()
	rod_instance.name = "Rod"
	rod_instance.mesh = rod
	var rod_material := StandardMaterial3D.new()
	rod_material.albedo_color = Color("59351c")
	rod_instance.material_override = rod_material
	# The cylinder stands along +Y; turn it to point from the base to the tip.
	var rod_direction := (ROD_TIP - ROD_BASE).normalized()
	rod_instance.transform = Transform3D(Basis(Quaternion(Vector3.UP, rod_direction)), (ROD_BASE + ROD_TIP) * 0.5)
	root.add_child(rod_instance)
	return root


## Where caught fish lie on the deck, in the same space as create_hull(): one Transform3D per slot
## (origin on the deck, basis = a fish lying on its side, nose along -Z before the yaw).
## Fish are drawn at their species size times a display scale, so slots only hold position and turn.
## The foredeck is used: it stays clear of the mast (x = 0, z = -0.1), the raised boom (y = 0.353) and the cabin.
## A replacement hull model must provide its own slots; tests check them against the deck bounds.
static func get_cargo_slots() -> Array[Transform3D]:
	var columns: Array[float] = [-0.08, 0.08]
	var rows: Array[float] = [-0.24, -0.16, -0.08, 0.0]
	var yaws: Array[float] = [0.5, -0.6, 0.9, -0.3, -0.8, 0.4, 0.2, -0.5]
	var slots: Array[Transform3D] = []
	for row: int in rows.size():
		for column: int in columns.size():
			var index := row * columns.size() + column
			# Alternate the side each fish lies on, and lift each slot a hair so overlapping fish never z-fight.
			var side := PI * 0.5 if index % 2 == 0 else -PI * 0.5
			var basis := Basis(Vector3.UP, yaws[index]) * Basis(Vector3(0.0, 0.0, 1.0), side)
			slots.append(Transform3D(basis, Vector3(columns[column], DECK_TOP + 0.014 + 0.003 * float(index), rows[row])))
	return slots


## Flat grid behind the boat, built once. UV.x runs -1..1 across, UV.y 0..1 away from the stern.
## The shader lifts every vertex onto the animated surface, so the mesh itself stays flat.
## Front faces are clockwise seen from above (+Y).
static func create_wake_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for row: int in WAKE_ROWS + 1:
		var v := float(row) / float(WAKE_ROWS)
		var half_width := lerpf(WAKE_START_HALF_WIDTH, WAKE_END_HALF_WIDTH, v)
		for column: int in WAKE_COLUMNS + 1:
			var u := lerpf(-1.0, 1.0, float(column) / float(WAKE_COLUMNS))
			vertices.append(Vector3(u * half_width, 0.0, WAKE_START + v * WAKE_LENGTH))
			normals.append(Vector3.UP)
			uvs.append(Vector2(u, v))

	var row_size := WAKE_COLUMNS + 1
	for row: int in WAKE_ROWS:
		for column: int in WAKE_COLUMNS:
			var a := row * row_size + column
			var b := a + 1
			var c := a + row_size
			var d := c + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
