class_name BoatCargoDisplay
extends Node
## Shows the last few fish the boat caught lying on its deck (visuals only).
##
## The fish are children of the boat's hull node, so they pitch, roll and sail with the boat in
## ocean-local space. At most BoatModel.CARGO_SLOT_COUNT fish are shown: a new catch takes the next
## slot and replaces the oldest fish, so nothing shifts around. The real hold count is on the
## boat panel; this is only the picture of it.
##
## One MultiMesh per species with a visible-instance count (no per-fish nodes). A fish that just
## landed pops in and flops for a moment, then lies still.

const POP_GROW_SECONDS := 0.25
const POP_SECONDS := 0.9
## Deck fish are drawn smaller than swimming fish so a pile fits the little foredeck.
const DECK_FISH_SCALE := 0.55

var _slots: Array[Transform3D] = []
var _slot_species := PackedInt32Array()
## Seconds since the fish in a slot landed; POP_SECONDS or more means it lies still.
var _slot_age := PackedFloat32Array()
var _species_count: int = 0
var _multimeshes: Array[MultiMesh] = []
var _next_slot: int = 0
var _cargo_root: Node3D


func setup(ocean: OceanRoot, boat: Boat, fishing: FishingSystem) -> void:
	_slots = BoatModel.get_cargo_slots()
	_slot_species.resize(_slots.size())
	_slot_species.fill(-1)
	_slot_age.resize(_slots.size())
	_slot_age.fill(POP_SECONDS)

	# Under the hull node, not the boat's heading frame: the deck tilts with the waves.
	_cargo_root = Node3D.new()
	_cargo_root.name = "Cargo"
	boat.get_hull().add_child(_cargo_root)

	var hold := fishing.get_hold()
	_species_count = hold.get_species_count()
	for i: int in _species_count:
		_build_species_instance(ocean, hold.get_species(i))
	_restore_from_hold(hold)
	fishing.fish_caught.connect(_on_fish_caught)
	set_process(false)
	_refresh()


## Number of fish currently drawn on the deck.
func get_visible_count() -> int:
	var total := 0
	for species_index: int in _slot_species:
		if species_index >= 0:
			total += 1
	return total


## Species index of the fish in [param slot], or -1 when the slot is empty.
func get_slot_species(slot: int) -> int:
	return _slot_species[slot]


func get_cargo_root() -> Node3D:
	return _cargo_root


func get_multimesh(species_index: int) -> MultiMesh:
	return _multimeshes[species_index]


func _process(delta: float) -> void:
	var popping := false
	for slot: int in _slots.size():
		if _slot_species[slot] >= 0 and _slot_age[slot] < POP_SECONDS:
			_slot_age[slot] += delta
			popping = true
	_refresh()
	if not popping:
		set_process(false)


func _on_fish_caught(species_index: int) -> void:
	var slot := _next_slot
	_next_slot = (_next_slot + 1) % _slots.size()
	_slot_species[slot] = species_index
	_slot_age[slot] = 0.0
	set_process(true)
	_refresh()


func _build_species_instance(ocean: OceanRoot, sp: FishSpecies) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = false
	multimesh.use_custom_data = true
	multimesh.mesh = FishMeshBuilder.create(sp.body_length, sp.height_ratio, sp.width_ratio)
	multimesh.instance_count = _slots.size()
	multimesh.visible_instance_count = 0
	# Hull-local box around the foredeck, so the instances are never culled by stale bounds.
	multimesh.custom_aabb = AABB(Vector3(-0.3, 0.0, -0.45), Vector3(0.6, 0.4, 0.9))

	var material := FishManager.create_material(sp, ocean)
	material.set_shader_parameter("above_water", 1.0)

	var instance := MultiMeshInstance3D.new()
	instance.name = "Deck_%s" % sp.display_name.replace(" ", "")
	instance.multimesh = multimesh
	instance.material_override = material
	_cargo_root.add_child(instance)
	_multimeshes.append(multimesh)


## After a restart, fills the deck from the saved hold: one fish per species in turn, so the
## pile mixes species instead of showing only the most common one. None of them pops.
func _restore_from_hold(hold: BoatHold) -> void:
	var remaining := PackedInt32Array()
	for i: int in _species_count:
		remaining.append(hold.get_count(i))
	var placed := 0
	var progress := true
	while placed < _slots.size() and progress:
		progress = false
		for species_index: int in _species_count:
			if remaining[species_index] > 0 and placed < _slots.size():
				_slot_species[placed] = species_index
				remaining[species_index] -= 1
				placed += 1
				progress = true
	_next_slot = placed % _slots.size()


## Rewrites the instance transforms and visible counts from the slot state.
func _refresh() -> void:
	var used := PackedInt32Array()
	used.resize(_species_count)
	for slot: int in _slots.size():
		var species_index := _slot_species[slot]
		if species_index < 0:
			continue
		var age := _slot_age[slot]
		var size_factor := DECK_FISH_SCALE * _ease_out_back(clampf(age / POP_GROW_SECONDS, 0.0, 1.0))
		var slot_transform := _slots[slot]
		var instance_index := used[species_index]
		used[species_index] += 1
		var multimesh := _multimeshes[species_index]
		multimesh.set_instance_transform(instance_index, Transform3D(slot_transform.basis.scaled(Vector3.ONE * size_factor), slot_transform.origin))
		# Custom data: swim phase, variation, tail intensity (the flop fades out), selected flag (unused).
		multimesh.set_instance_custom_data(instance_index, Color(
			age * 24.0,
			fposmod(float(slot) * 0.618, 1.0),
			clampf(1.0 - age / POP_SECONDS, 0.0, 1.0),
			0.0,
		))
	for species_index: int in _species_count:
		_multimeshes[species_index].visible_instance_count = used[species_index]


## Overshooting ease: 0 -> 1 with a small bounce past 1 (x in 0..1).
func _ease_out_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	var shifted := x - 1.0
	return 1.0 + c3 * shifted * shifted * shifted + c1 * shifted * shifted
